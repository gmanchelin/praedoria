class_name Match
extends RefCounted
## Le moteur d'un match. C'est l'API unique par laquelle agissent le joueur (via l'UI) et l'IA
## (CLAUDE.md, règle 2) : chaque action renvoie un ActionResult, et chaque changement d'état est
## annoncé par un événement de `events`.
##
## Déroulement d'un tour (GDD) : pioche → phase principale → phase de combat → fin de tour.
## La pioche et la fin de tour se déroulent d'elles-mêmes ; le joueur actif clôt sa phase principale
## et sa phase de combat avec end_phase().
##
## Le moteur attend toujours une décision d'un joueur précis : awaited_decision() dit laquelle, et
## awaited_player() de qui. Hors du jeu libre du joueur actif, il s'agit de jouer un sort rapide (en
## réponse à un sort ou à une attaque, après une autre action adverse, pendant la pioche ou la fin de
## tour), ou de choisir la nouvelle cible d'une attaque. Un joueur qui n'a aucun sort rapide jouable
## passe d'office : le moteur ne l'attend pas. C'est à l'UI et à l'IA de ne pas le trahir (l'IA prend
## le même temps après chaque action, qu'elle ait un sort rapide ou non).
##
## Le terrain donne ses bonus aux créatures de sa race, et peut proposer un jeton au début de chaque
## phase principale (le Têtard du Marécage). Chaque joueur poursuit l'objectif que lui donne le
## scénario : le match se termine dès qu'un compteur atteint son seuil. Ses deux commandants, hors du
## plateau, produisent l'effet de leur ligne pendant sa phase principale, et peuvent échanger leur
## position pendant sa phase de combat. Un joueur peut ne pas en avoir, même face à un joueur qui en a
## (les bandits d'une escarmouche).

var state: MatchState = MatchState.new()
var events: MatchEvents = MatchEvents.new()
var _rng: MatchRng
## Les jetons que les effets peuvent créer, par id.
var _tokens: Dictionary[String, CardData] = {}
## Les races, par nom exact, avec les traits qu'elles donnent à leurs créatures.
var _races: Dictionary[String, RaceData] = {}
## Le terrain du match, ou null ; son bonus, permanent, pour les créatures de sa race.
var _terrain: TerrainData = null
var _terrain_bonus: StatModifier = null
## L'objectif de chaque joueur, par index ; vide pour un match sans objectif.
var _objectives: Array[Objective] = []
## Le terrain propose son jeton au joueur actif, qui ne l'a pas encore invoqué ni refusé.
var _terrain_token_offered: bool = false
## Le maximum de ressources de chaque joueur à son premier tour (le scénario le fixe).
var _starting_resources: int = RulesConfig.DEFAULT_STARTING_RESOURCES
## Les créatures qu'un effet vient d'empêcher de se dégager, le temps du début du tour (jusqu'à la phase
## de pioche) : will_steal ne les annonce pas voleuses pendant que les autres se dégagent.
var _kept_tapped_at_turn_start: Array[CardInstance] = []

## Le sort lancé qui attend la réponse éventuelle de l'adversaire avant de se résoudre.
var _pending_spell: PendingSpell = null
## L'attaque déclarée qui attend la réponse éventuelle du défenseur, ou sa nouvelle cible (replay).
var _pending_attack: PendingAttack = null
## L'adversaire du joueur actif quand il peut jouer un sort rapide : en réponse au sort ou à
## l'attaque en attente, ou, s'il n'y en a pas, juste après une action du joueur actif. Sinon null.
var _responder: PlayerState = null
## Replay : l'attaquant doit choisir une nouvelle cible.
var _awaiting_new_target: bool = false
## Fenêtre de phase (pioche, fin de tour) : chaque joueur peut y jouer des sorts rapides. Elle se
## ferme quand les deux joueurs ont passé l'un après l'autre.
var _phase_window_open: bool = false
var _window_priority: int = -1
var _window_passes: int = 0
## Le choix qu'attend l'effet en cours (la carte à défausser, l'ordre des cartes regardées), ou null.
var _pending_choice: PendingChoice = null
## Une capacité « Engager : » ou l'effet d'un commandant se résout : seuls ces effets peuvent demander un
## choix au joueur (voir _end_activation_unless_choice_pending).
var _activation_in_progress: bool = false


## Un sort dans la zone de résolution.
class PendingSpell:
	var caster: PlayerState
	var card: CardInstance
	var targets: EffectTargets

	func _init(spell_caster: PlayerState, spell_card: CardInstance, spell_targets: EffectTargets) -> void:
		caster = spell_caster
		card = spell_card
		targets = spell_targets


## Un choix que l'effet en cours demande au joueur : il ne se termine qu'une fois le choix fait.
class PendingChoice:
	var player: PlayerState
	var decision: MatchState.Decision
	## EFFECT_DISCARD : les cartes qui restent à défausser.
	var count: int = 0
	## DECK_ORDER : les cartes regardées, celle du dessus du deck d'abord.
	var cards: Array[CardInstance] = []
	## DECK_ORDER : la carte regardée peut aussi aller sous le deck (le lettré).
	var may_put_under: bool = false
	## DECK_ORDER : une seule des cartes regardées revient sur le dessus, les autres vont dessous (Œil vif).
	var rest_goes_under: bool = false

	func _init(choosing_player: PlayerState, awaited: MatchState.Decision) -> void:
		player = choosing_player
		decision = awaited


## Une attaque déclarée, pas encore résolue.
class PendingAttack:
	var attacker_owner: PlayerState
	var attacker: CardInstance
	var target: CardInstance
	## La ligne visée, et les créatures qui s'y trouvaient à la déclaration : si une réponse y en
	## amène une nouvelle, l'attaque est rejouée (GDD, Cible qui change pendant une attaque).
	var target_line: Board.Line
	var creatures_on_target_line: Array[CardInstance] = []

	func _init(owner: PlayerState, attacking: CardInstance, attacked: CardInstance, line: Board.Line) -> void:
		attacker_owner = owner
		attacker = attacking
		target = attacked
		target_line = line


func _init(setup: MatchSetup) -> void:
	assert(setup.decks.size() == RulesConfig.PLAYER_COUNT, "un match se joue avec un deck par joueur.")
	assert(setup.first_player_index >= 0 and setup.first_player_index < RulesConfig.PLAYER_COUNT)
	assert(
		setup.starting_resources >= 1 and setup.starting_resources <= RulesConfig.MAX_RESOURCES,
		"ressources de départ : de 1 à %d." % RulesConfig.MAX_RESOURCES
	)
	_starting_resources = setup.starting_resources
	_rng = MatchRng.new(setup.seed_value)
	for token: CardData in setup.tokens:
		_tokens[token.id] = token
	_set_terrain(setup.terrain)
	for race: RaceData in setup.races:
		assert(not _races.has(race.race_name), "race « %s » décrite deux fois." % race.race_name)
		_races[race.race_name] = race
	for player_index: int in setup.decks.size():
		state.players.append(PlayerState.new(player_index, setup.decks[player_index]))
	state.active_player_index = setup.first_player_index
	_assert_every_race_is_described(setup)
	_create_objectives(setup.objectives)
	_create_commanders(setup)


## Mélange les decks, distribue les mains de départ (sans mulligan) et lance le premier tour.
## Objectifs et UI doivent s'abonner aux événements avant cet appel.
func start() -> ActionResult:
	if state.phase != MatchState.Phase.NOT_STARTED:
		return ActionResult.refused("Le match a déjà commencé.")
	events.match_started.emit()
	for player: PlayerState in state.players:
		_rng.shuffle(player.deck)
	for player: PlayerState in state.players:
		for _card_index: int in RulesConfig.STARTING_HAND_SIZE:
			_draw_card(player)
	_start_turn()
	return ActionResult.accepted()


## La décision que le moteur attend (voir MatchState.Decision).
func awaited_decision() -> MatchState.Decision:
	if state.phase == MatchState.Phase.NOT_STARTED or state.is_over():
		return MatchState.Decision.NONE
	if _awaiting_new_target:
		return MatchState.Decision.NEW_ATTACK_TARGET
	if _pending_choice != null:
		return _pending_choice.decision
	if _responder != null:
		return MatchState.Decision.RESPOND
	if _phase_window_open:
		return MatchState.Decision.PHASE_WINDOW
	if _terrain_token_offered:
		return MatchState.Decision.TERRAIN_TOKEN
	if pending_hand_discards() > 0:
		return MatchState.Decision.HAND_DISCARD
	return MatchState.Decision.PLAY


## Le joueur dont le moteur attend la décision, ou -1 s'il n'attend rien.
func awaited_player() -> int:
	match awaited_decision():
		MatchState.Decision.NONE:
			return -1
		MatchState.Decision.RESPOND:
			return _responder.index
		MatchState.Decision.PHASE_WINDOW:
			return _window_priority
		MatchState.Decision.NEW_ATTACK_TARGET:
			return _pending_attack.attacker_owner.index
		MatchState.Decision.EFFECT_DISCARD, MatchState.Decision.DECK_ORDER:
			return _pending_choice.player.index
	return state.active_player_index


## Cartes que le joueur actif doit encore défausser en fin de tour pour revenir à 8 en main. Tant
## qu'il en reste, le tour attend ses choix. Le compte suit la main : si elle change pendant
## l'attente, il change aussi.
func pending_hand_discards() -> int:
	if (
		state.phase != MatchState.Phase.END
		or state.is_over()
		or _phase_window_open
		or _responder != null
	):
		return 0
	return maxi(state.active_player().hand.size() - RulesConfig.MAX_HAND_SIZE, 0)


## Le joueur actif termine sa phase principale (place au combat) ou sa phase de combat (place à la
## fin de tour).
func end_phase(player_index: int) -> ActionResult:
	var why_not: String = _why_player_cannot_play(player_index)
	if why_not != "":
		return ActionResult.refused(why_not)
	if state.phase == MatchState.Phase.MAIN:
		_enter_phase(MatchState.Phase.COMBAT)
	else:
		_end_combat_phase()
	return ActionResult.accepted()


## En fin de tour, le joueur actif qui a plus de 8 cartes en main défausse celles de son choix, une
## par une. Dès qu'il revient à 8, le tour passe à l'adversaire.
func discard_for_hand_limit(player_index: int, card: CardInstance) -> ActionResult:
	var why_not: String = _why_match_not_running()
	if why_not == "" and player_index != state.active_player_index:
		why_not = "Ce n'est pas votre tour."
	if why_not == "" and pending_hand_discards() == 0:
		why_not = "Vous n'avez aucune carte à défausser."
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = state.active_player()
	if not player.hand.has(card):
		return ActionResult.refused("Cette carte n'est pas dans votre main.")
	player.hand.erase(card)
	player.discard.append(card)
	events.card_discarded.emit(player.index, card)
	_refill_deck_if_empty(player)
	if pending_hand_discards() == 0:
		_pass_turn()
	return ActionResult.accepted()


## Pendant sa phase principale, le joueur actif invoque une créature de sa main, ou pose un artéfact,
## sur un emplacement libre de la ligne choisie, en payant son coût (GDD, Plateau ; Portée et lignes).
##
## Batramorphose (trait de la race Batracien) : `batramorphosis_tadpole` est l'un de ses jetons Têtard,
## détruit pour réduire le coût de 1. Comme tout coût, il se paie avant que la créature soit posée :
## le Têtard libère son emplacement, et l'invocation se fait sur le plateau tel qu'il est après ce
## paiement (GDD, Coûts).
func summon(
	player_index: int, card: CardInstance, line: Board.Line, slot: int,
	batramorphosis_tadpole: CardInstance = null
) -> ActionResult:
	var why_not: String = _why_player_cannot_play(player_index)
	if why_not == "":
		why_not = _why_card_cannot_be_summoned(state.active_player(), card, line, slot, batramorphosis_tadpole)
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = state.active_player()
	_spend_resources(player, _summon_cost(card, batramorphosis_tadpole != null))
	if batramorphosis_tadpole != null:
		# La ligne de front peut être vide entre ce paiement et la pose de la créature : l'avancée
		# automatique (T04) se vérifie à la fin de la résolution, pas sur cet événement.
		_destroy_entity(player, batramorphosis_tadpole, MatchEvents.DestructionCause.COST)
	player.hand.erase(card)
	_enter_play(player, card, line, slot)
	events.entity_summoned.emit(player.index, card, line, slot)
	_announce_continuous_bonus_change(player, card)
	_finish_action()
	return ActionResult.accepted()


## Pendant sa phase principale, le joueur actif invoque une carte de sa défausse qui le permet
## (Axolotl Régénérant), sans payer de ressources, en détruisant l'un de ses jetons Têtard (GDD,
## Précisions sur les cartes). Comme pour Batramorphose, le Têtard est détruit avant que la créature
## soit posée, et libère son emplacement.
func summon_from_discard(
	player_index: int, card: CardInstance, line: Board.Line, slot: int, sacrificed_tadpole: CardInstance
) -> ActionResult:
	var why_not: String = _why_player_cannot_play(player_index)
	if why_not == "":
		why_not = _why_card_cannot_be_summoned_from_discard(
			state.active_player(), card, line, slot, sacrificed_tadpole
		)
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = state.active_player()
	_destroy_entity(player, sacrificed_tadpole, MatchEvents.DestructionCause.COST)
	player.discard.erase(card)
	events.card_left_discard.emit(player.index, card)
	_enter_play(player, card, line, slot)
	events.entity_summoned.emit(player.index, card, line, slot)
	_announce_continuous_bonus_change(player, card)
	_finish_action()
	return ActionResult.accepted()


## Crée un jeton sur un emplacement libre choisi par le joueur, aux mêmes conditions qu'une
## invocation. Ce n'est pas une action du joueur : ce sont les effets (terrain, cartes, commandants)
## qui l'appellent, après avoir vérifié qu'il reste un emplacement libre pour chaque jeton.
func create_token(player_index: int, token_id: String, line: Board.Line, slot: int) -> ActionResult:
	if state.is_over():
		return ActionResult.refused("Le match est terminé.")
	if player_index < 0 or player_index >= state.players.size():
		return ActionResult.refused("Joueur inconnu : %d." % player_index)
	if not _tokens.has(token_id):
		return ActionResult.refused("Jeton inconnu : « %s »." % token_id)
	var player: PlayerState = state.players[player_index]
	var why_not: String = _why_entity_cannot_go_there(player.board, _tokens[token_id], line, slot)
	if why_not != "":
		return ActionResult.refused(why_not)
	_place_token(player, _tokens[token_id], line, slot)
	return ActionResult.accepted()


## Au début de sa phase principale, le joueur actif peut invoquer le jeton que propose le terrain (le
## Têtard du Marécage), sur un emplacement libre de son choix, aux mêmes conditions qu'une invocation ;
## ou y renoncer avec pass_priority (GDD, Terrain). Ses autres actions attendent cette décision. Comme
## après une invocation, son adversaire peut ensuite jouer un sort rapide. Un joueur dont le plateau
## n'a plus de place ne se voit rien proposer.
func summon_terrain_token(player_index: int, line: Board.Line, slot: int) -> ActionResult:
	var why_not: String = _why_match_not_running()
	if why_not == "" and player_index != state.active_player_index:
		why_not = "Ce n'est pas votre tour."
	if why_not == "" and awaited_decision() != MatchState.Decision.TERRAIN_TOKEN:
		why_not = "Le terrain ne vous propose pas de jeton maintenant."
	if why_not == "":
		why_not = _why_entity_cannot_go_there(state.active_player().board, _terrain_token(), line, slot)
	if why_not != "":
		return ActionResult.refused(why_not)
	_terrain_token_offered = false
	_place_token(state.active_player(), _terrain_token(), line, slot)
	_offer_window_after_action()
	return ActionResult.accepted()


## Lance un sort de sa main, en payant son coût : il passe dans la zone de résolution, l'adversaire
## peut y répondre par un sort rapide, puis il produit son effet et part en défausse (GDD, Plateau).
##
## Sort normal : pendant sa phase principale. Sort rapide sans fenêtre précisée : n'importe quand
## (GDD, Types de cartes). Pendant son tour, quand on a la main ; pendant le tour adverse, en réponse
## à un sort ou à une attaque, juste après une autre action adverse, ou pendant la pioche et la fin de
## tour. Une réponse se résout aussitôt, avant le sort ou l'attaque auquel elle répond ; on ne peut
## pas y répondre. Un sort lancé après une action adverse, lui, est un sort comme un autre : son
## adversaire peut y répondre.
func cast_spell(player_index: int, card: CardInstance, targets: EffectTargets = null) -> ActionResult:
	var chosen: EffectTargets = targets if targets != null else EffectTargets.none()
	var why_not: String = _why_player_cannot_cast(player_index, card)
	if why_not == "":
		why_not = _why_spell_targets_invalid(state.players[player_index], card, chosen)
	if why_not != "":
		return ActionResult.refused(why_not)
	var caster: PlayerState = state.players[player_index]
	var is_response: bool = _responder == caster and _has_pending_action()
	_spend_resources(caster, card.data.cost)
	caster.hand.erase(card)
	state.resolution_zone.append(card)
	# Le sort garde sa copie des cibles annoncées : l'appelant peut réutiliser les siennes.
	var spell := PendingSpell.new(caster, card, chosen.copy())
	events.spell_cast.emit(caster.index, card, spell.targets)
	if is_response:
		_responder = null
		_resolve_spell(spell)
		_resolve_pending_action()
	else:
		_responder = null
		_pending_spell = spell
		_offer_response(state.opponent_of(caster.index))
	return ActionResult.accepted()


## Le joueur qui pourrait répondre, ou jouer un sort rapide dans la fenêtre de phase, choisit de ne
## pas le faire. Au début de sa phase principale, le joueur actif renonce ainsi au jeton du terrain ;
## pendant un replay, l'attaquant renonce à attaquer les cibles qui restent : l'attaque est ratée
## (GDD, Cible qui change pendant une attaque).
func pass_priority(player_index: int) -> ActionResult:
	var why_not: String = _why_match_not_running()
	if why_not != "":
		return ActionResult.refused(why_not)
	match awaited_decision():
		MatchState.Decision.RESPOND:
			if player_index == _responder.index:
				if _has_pending_action():
					_resolve_pending_action()
				else:
					_responder = null
				return ActionResult.accepted()
		MatchState.Decision.PHASE_WINDOW:
			if player_index == _window_priority:
				_window_passes += 1
				_run_phase_window(state.opponent_of(player_index))
				return ActionResult.accepted()
		MatchState.Decision.TERRAIN_TOKEN:
			if player_index == state.active_player_index:
				_terrain_token_offered = false
				return ActionResult.accepted()
		MatchState.Decision.NEW_ATTACK_TARGET:
			if player_index == _pending_attack.attacker_owner.index:
				_end_attack(false)
				return ActionResult.accepted()
	return ActionResult.refused("Il n'y a rien à passer : le moteur n'attend pas votre réponse.")


## Toutes les cibles valides d'un sort de la main de ce joueur, s'il peut le lancer maintenant : une
## seule entrée sans cible pour un sort qui ne cible rien, et rien si le sort n'est pas jouable (pas
## de cible, pas le moment, pas assez de ressources, ou pas un sort).
func valid_targets(player_index: int, card: CardInstance) -> Array[EffectTargets]:
	if _why_player_cannot_cast(player_index, card) != "":
		return []
	var effect: CardEffect = EffectRegistry.effect_of(card.data.id)
	return TargetRules.valid_targets(self, effect, state.players[player_index], card)


## Pendant sa phase principale, le joueur actif active la capacité « Engager : » de l'une de ses
## entités dégagées ; celle d'un artéfact, aussi pendant sa phase de combat (entre deux attaques).
## L'entité s'engage, paie son coût éventuel en PV, puis l'effet se produit aussitôt. Personne ne peut
## y répondre (GDD, Engagement ; Réponses). Une créature qui s'engage ainsi ne peut plus attaquer ni
## changer de ligne ce tour-là.
func activate(player_index: int, source: CardInstance, targets: EffectTargets = null) -> ActionResult:
	var chosen: EffectTargets = targets.copy() if targets != null else EffectTargets.none()
	var why_not: String = _why_player_cannot_play(player_index)
	if why_not == "":
		why_not = _why_ability_cannot_be_activated(state.active_player(), source)
	if why_not == "":
		var check := EffectContext.new(self, state.active_player(), source, chosen)
		why_not = TargetRules.why_invalid(self, _effect_of(source), check)
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = state.active_player()
	var ability: CardEffect = _effect_of(source)
	_tap(player, source)
	_pay_hp_cost(player, source, ability.activation_hp_cost())
	events.ability_activated.emit(player.index, source, chosen)
	_activation_in_progress = true
	ability.resolve(EffectContext.new(self, player, source, chosen))
	_activation_in_progress = false
	_end_activation_unless_choice_pending()
	return ActionResult.accepted()


## Toutes les cibles valides de la capacité « Engager : » de cette entité, si le joueur peut l'activer
## maintenant : rien sinon (pas son tour, entité engagée, pas de capacité, créature hors de la phase
## principale, pas de cible).
func valid_ability_targets(player_index: int, source: CardInstance) -> Array[EffectTargets]:
	if _why_player_cannot_play(player_index) != "":
		return []
	if _why_ability_cannot_be_activated(state.active_player(), source) != "":
		return []
	return TargetRules.valid_targets(self, _effect_of(source), state.active_player(), source)


## Pendant sa phase principale, le joueur actif active le commandant de cette ligne, dégagé : il
## s'engage, puis produit l'effet de sa ligne (GDD, Commandants). Les commandants du POC ne coûtent
## aucune ressource ; l'effet d'un héros d'escarmouche peut en coûter, en plus de l'engagement
## (CardEffect.activation_resource_cost) : le coût se paie à l'activation, avant l'effet, et l'effet
## est refusé sans les ressources. Un seul effet par commandant et par tour : engagé, il ne se dégage
## qu'au début du prochain tour de son propriétaire. Comme après une capacité « Engager : »,
## l'adversaire peut ensuite jouer un sort rapide. Un effet qui demande un choix (la carte à défausser,
## l'ordre des cartes regardées) attend ce choix avant de se terminer.
func activate_commander(player_index: int, line: Board.Line, targets: EffectTargets = null) -> ActionResult:
	var chosen: EffectTargets = targets.copy() if targets != null else EffectTargets.none()
	var player: PlayerState = state.active_player()
	var why_not: String = _why_player_cannot_play(player_index)
	if why_not == "":
		why_not = _why_commander_cannot_be_activated(player, line)
	if why_not == "":
		why_not = TargetRules.why_invalid(
			self, _commander_effect(player, line), EffectContext.new(self, player, null, chosen)
		)
	if why_not != "":
		return ActionResult.refused(why_not)
	var commander: Commander = player.commander_on(line)
	var effect: CardEffect = _commander_effect(player, line)
	commander.tapped = true
	_spend_resources(player, effect.activation_resource_cost())
	events.commander_activated.emit(player.index, commander, line, chosen)
	_activation_in_progress = true
	effect.resolve(EffectContext.new(self, player, null, chosen))
	_activation_in_progress = false
	_end_activation_unless_choice_pending()
	return ActionResult.accepted()


## Toutes les cibles valides de l'effet du commandant de cette ligne, si le joueur peut l'activer
## maintenant : rien sinon (pas sa phase principale, commandant engagé, pas assez de ressources pour un
## effet qui en coûte, pas de cible).
func valid_commander_targets(player_index: int, line: Board.Line) -> Array[EffectTargets]:
	if _why_player_cannot_play(player_index) != "":
		return []
	var player: PlayerState = state.active_player()
	if _why_commander_cannot_be_activated(player, line) != "":
		return []
	return TargetRules.valid_targets(self, _commander_effect(player, line), player, null)


## Pendant sa phase de combat, entre deux attaques, le joueur actif échange la position de ses deux
## commandants : une fois par tour, s'il en a au moins un dégagé. L'échange ne les engage pas ;
## chacun produira désormais l'effet de sa nouvelle ligne (GDD, Commandants). L'adversaire ne peut
## pas y répondre.
func swap_commanders(player_index: int) -> ActionResult:
	var why_not: String = _why_player_cannot_play(player_index)
	if why_not == "":
		why_not = _why_commanders_cannot_swap(state.active_player())
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = state.active_player()
	player.swap_commanders()
	player.commanders_swapped_on_turn = state.turn_number
	events.commanders_swapped.emit(player.index, player.front_commander, player.back_commander)
	return ActionResult.accepted()


## L'effet d'un commandant demande au joueur de défausser une carte de son choix (EFFECT_DISCARD) :
## il la choisit dans sa main. L'effet se termine quand il a défaussé tout ce qu'il devait.
func discard_for_effect(player_index: int, card: CardInstance) -> ActionResult:
	var why_not: String = _why_match_not_running()
	if why_not == "" and awaited_decision() != MatchState.Decision.EFFECT_DISCARD:
		why_not = "Aucun effet ne vous demande de défausser."
	if why_not == "" and player_index != awaited_player():
		why_not = "Ce n'est pas à vous de défausser."
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = _pending_choice.player
	if not player.hand.has(card):
		return ActionResult.refused("Cette carte n'est pas dans votre main.")
	player.hand.erase(card)
	player.discard.append(card)
	events.card_discarded.emit(player.index, card)
	_refill_deck_if_empty(player)
	_pending_choice.count -= 1
	if _pending_choice.count == 0:
		_pending_choice = null
		_end_activation_unless_choice_pending()
	return ActionResult.accepted()


## Les cartes que le joueur regarde et doit remettre sur son deck (DECK_ORDER), celle du dessus
## d'abord ; vide sinon. Seul ce joueur doit les voir.
func cards_to_put_back() -> Array[CardInstance]:
	if awaited_decision() != MatchState.Decision.DECK_ORDER:
		return []
	return _pending_choice.cards.duplicate()


## Le joueur remet sur son deck les cartes qu'il regarde (DECK_ORDER), dans l'ordre de son choix :
## `order` les donne toutes, la première sur le dessus du deck. L'effet se termine alors. Quand une
## seule revient sur le dessus (Œil vif, voir keeps_one_on_top), c'est la première de `order` : les
## suivantes vont sous le deck, la dernière tout en dessous.
func put_back_on_deck(player_index: int, order: Array[CardInstance]) -> ActionResult:
	var why_not: String = _why_match_not_running()
	if why_not == "" and awaited_decision() != MatchState.Decision.DECK_ORDER:
		why_not = "Vous ne regardez aucune carte de votre deck."
	if why_not == "" and player_index != awaited_player():
		why_not = "Ce n'est pas à vous de remettre ces cartes."
	if why_not == "":
		why_not = _why_order_invalid(_pending_choice.cards, order)
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = _pending_choice.player
	var kept_on_top: int = 1 if _pending_choice.rest_goes_under else order.size()
	player.deck.resize(player.deck.size() - order.size())
	# Le dessus du deck est la fin du tableau : le dessous en est le début.
	for index: int in range(kept_on_top, order.size()):
		player.deck.push_front(order[index])
	for index: int in range(kept_on_top - 1, -1, -1):
		player.deck.append(order[index])
	if kept_on_top < order.size():
		events.deck_top_kept.emit(player.index)
	else:
		events.deck_reordered.emit(player.index)
	_pending_choice = null
	_end_activation_unless_choice_pending()
	return ActionResult.accepted()


## La carte que le joueur regarde (DECK_ORDER) peut aussi aller sous son deck : « vous pouvez la mettre
## en dessous » (le lettré, ligne de front). Voir put_under_deck.
func can_put_under_deck() -> bool:
	return awaited_decision() == MatchState.Decision.DECK_ORDER and _pending_choice.may_put_under


## Des cartes que le joueur regarde (DECK_ORDER), une seule revient sur le dessus de son deck, celle de
## son choix ; les autres vont dessous : « remettez-en une dessus, l'autre dessous » (Œil vif). Avec
## une seule carte regardée, elle revient sur le dessus. Voir put_back_on_deck.
func keeps_one_on_top() -> bool:
	return awaited_decision() == MatchState.Decision.DECK_ORDER and _pending_choice.rest_goes_under


## Le joueur met sous son deck la carte qu'il regarde (DECK_ORDER), quand l'effet le permet, au lieu de
## la remettre dessus (put_back_on_deck). L'effet se termine alors.
func put_under_deck(player_index: int) -> ActionResult:
	var why_not: String = _why_match_not_running()
	if why_not == "" and awaited_decision() != MatchState.Decision.DECK_ORDER:
		why_not = "Vous ne regardez aucune carte de votre deck."
	if why_not == "" and player_index != awaited_player():
		why_not = "Ce n'est pas à vous de remettre ces cartes."
	if why_not == "" and not _pending_choice.may_put_under:
		why_not = "Ces cartes se remettent sur le deck, pas en dessous."
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = _pending_choice.player
	# Le dessus du deck est la fin du tableau : le dessous en est le début.
	for card: CardInstance in _pending_choice.cards:
		player.deck.erase(card)
		player.deck.push_front(card)
	events.deck_top_put_under.emit(player.index)
	_pending_choice = null
	_end_activation_unless_choice_pending()
	return ActionResult.accepted()


## En phase de combat, une créature du joueur actif attaque une entité adverse à sa portée, et
## s'engage. Le défenseur peut répondre par un sort rapide. Puis la cible perd Attaque − Défense PV ;
## si elle survit et a Contre-attaque, elle riposte avec le même calcul, même engagée et quelle que
## soit la portée (GDD, Combat). Les morts vont en défausse, puis, l'attaque terminée, une ligne de
## front vidée laisse avancer la ligne arrière.
func attack(player_index: int, attacker: CardInstance, target: CardInstance) -> ActionResult:
	var why_not: String = _why_player_cannot_play(player_index)
	if why_not == "":
		why_not = _why_creature_cannot_attack(state.active_player(), attacker, target)
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = state.active_player()
	var defender: PlayerState = state.opponent_of(player.index)
	attacker.has_attacked = true
	_tap(player, attacker)
	events.attack_declared.emit(player.index, attacker, target)
	var target_line: Board.Line = defender.board.line_of(target)
	_pending_attack = PendingAttack.new(player, attacker, target, target_line)
	_pending_attack.creatures_on_target_line = defender.board.entities_in(target_line)
	_offer_response(defender)
	return ActionResult.accepted()


## Replay : une réponse a amené une créature sur la ligne visée, ou détruit la cible, ou l'a mise hors
## de portée, ou a changé la portée de l'attaquant ; l'attaquant choisit sa nouvelle cible parmi les
## entités adverses éligibles (GDD, Cible qui change pendant une attaque). Il peut aussi y renoncer
## (pass_priority).
func choose_new_target(player_index: int, target: CardInstance) -> ActionResult:
	var why_not: String = _why_match_not_running()
	if why_not == "" and awaited_decision() != MatchState.Decision.NEW_ATTACK_TARGET:
		why_not = "Aucune attaque n'attend de nouvelle cible."
	if why_not == "" and player_index != _pending_attack.attacker_owner.index:
		why_not = "Ce n'est pas votre attaque."
	if why_not == "":
		why_not = _why_target_cannot_be_attacked(_pending_attack.attacker_owner, _pending_attack.attacker, target)
	if why_not != "":
		return ActionResult.refused(why_not)
	_awaiting_new_target = false
	_pending_attack.target = target
	events.attack_retargeted.emit(player_index, _pending_attack.attacker, target)
	_fight(_pending_attack.attacker_owner, _pending_attack.attacker, target)
	_end_attack(true)
	return ActionResult.accepted()


## En phase de combat, une créature du joueur actif change de ligne : elle va sur l'emplacement libre
## de son choix dans l'autre ligne, et s'engage. Impossible si cette ligne est pleine, ou si c'est la
## dernière créature de la ligne de front. Sans Vol, elle n'attaque pas ce tour-là (GDD, Portée et
## lignes).
func change_line(player_index: int, creature: CardInstance, slot: int) -> ActionResult:
	var why_not: String = _why_player_cannot_play(player_index)
	if why_not == "":
		why_not = _why_creature_cannot_change_line(state.active_player(), creature, slot)
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = state.active_player()
	var new_line: Board.Line = Board.other_line(player.board.line_of(creature))
	player.board.remove(creature)
	player.board.place(creature, new_line, slot)
	creature.has_changed_line = true
	_tap(player, creature)
	events.entity_moved.emit(player.index, creature, new_line, slot, MatchEvents.MoveCause.LINE_CHANGE)
	_finish_action()
	return ActionResult.accepted()


## L'attaque déclarée et pas encore résolue, que les deux joueurs voient sur le plateau : son
## attaquant, ou null s'il n'y en a pas.
func pending_attacker() -> CardInstance:
	return _pending_attack.attacker if _pending_attack != null else null


## La cible de l'attaque déclarée et pas encore résolue, ou null.
func pending_attack_target() -> CardInstance:
	return _pending_attack.target if _pending_attack != null else null


## Caractéristiques d'une entité en jeu, bonus temporaires et effets continus compris (Soldat
## Salamandre Ancestrale…). L'Attaque et la Défense ne descendent jamais sous 0 (GDD, Combat).
func attack_of(entity: CardInstance) -> int:
	var value: int = entity.data.attack
	for modifier: StatModifier in _modifiers_of(entity):
		value += modifier.attack
	return maxi(value, 0)


func defense_of(entity: CardInstance) -> int:
	var value: int = entity.data.defense
	for modifier: StatModifier in _modifiers_of(entity):
		value += modifier.defense
	return maxi(value, 0)


## La portée, bonus et malus compris ; jamais sous 1 (GDD, Portée et lignes).
func range_of(entity: CardInstance) -> int:
	var value: int = entity.data.attack_range
	for modifier: StatModifier in _modifiers_of(entity):
		value += modifier.attack_range
	return maxi(value, RulesConfig.MIN_ATTACK_RANGE)


## PV maximum : ceux de la carte, plus ses bonus (Marécage : +1 PV aux Batraciens).
func max_hp_of(entity: CardInstance) -> int:
	var value: int = entity.data.hp
	for modifier: StatModifier in _modifiers_of(entity):
		value += modifier.hp
	return value


func remaining_hp_of(entity: CardInstance) -> int:
	return max_hp_of(entity) - entity.damage


## GDD, Anatomie des cartes : une carte a les traits écrits sur elle ; une créature a aussi ceux de
## sa race, retrouvée par son nom exact (un Bébé Batracien n'a pas les traits des Batraciens). La race
## d'un sort ne sert qu'à restreindre ses cibles : elle ne lui donne aucun trait. Les traits qu'un
## effet donne ou retire s'ajouteront ici.
func has_trait(card: CardInstance, trait_name: String) -> bool:
	if card.data.traits.has(trait_name):
		return true
	if not card.data.is_creature():
		return false
	var race: RaceData = _races.get(card.data.race)
	return race != null and race.traits.has(trait_name)


## Le joueur dont l'entité est sur le plateau, ou -1 si elle n'est pas en jeu.
func owner_index_of(entity: CardInstance) -> int:
	var owner: PlayerState = _owner_of(entity)
	return owner.index if owner != null else -1


## Le terrain du match, par son id (CardIds.SWAMP_TERRAIN pour le Marécage) ; vide sans terrain.
func terrain_id() -> String:
	return _terrain.id if _terrain != null else ""


## Le maximum de ressources de chaque joueur à son premier tour (1 dans le POC, 3 dans une escarmouche).
func starting_resources() -> int:
	return _starting_resources


## L'objectif de ce joueur (son compteur, son seuil, ses noms), ou null dans un match sans objectif.
func objective_of(player_index: int) -> Objective:
	if player_index < 0 or player_index >= _objectives.size():
		return null
	return _objectives[player_index]


## Cette créature volera-t-elle à la fin de la prochaine phase de combat de son propriétaire, si rien
## ne change d'ici là (GDD, Escarmouche : les bandits) ? Vrai seulement pour une créature en jeu d'un
## joueur dont l'objectif compte les voleurs (Détrousser), sur sa ligne de front (l'avancée automatique
## y a déjà amené la ligne arrière si le front était vide) :
## - pendant le tour de son propriétaire, avant la fin de sa phase de combat : dégagée, et en jeu
##   depuis le début du tour (la condition du Butin, _is_thief) ;
## - sinon, le prochain combat est celui de son prochain tour : elle s'y sera dégagée, sauf si un effet
##   l'en empêche (Brume du Marais), et elle y sera en jeu depuis le début du tour.
## Le poison n'est pas compté : une voleuse qu'il tuera avant ce combat reste annoncée (« si rien ne
## change » s'entend sans prévoir les dégâts à venir).
## Une lecture pour l'affichage (la marque du voleur) : elle ne change rien au match.
func will_steal(entity: CardInstance) -> bool:
	var owner: PlayerState = _owner_of(entity)
	if owner == null or state.is_over() or not entity.data.is_creature():
		return false
	var objective: Objective = objective_of(owner.index)
	if objective == null or not objective.counts_thieves():
		return false
	if owner.board.line_of(entity) != Board.Line.FRONT:
		return false
	var combat_to_come: bool = (
		owner.index == state.active_player_index
		and state.phase in [MatchState.Phase.DRAW, MatchState.Phase.MAIN, MatchState.Phase.COMBAT]
	)
	if combat_to_come:
		return _is_thief(entity)
	if _kept_tapped_at_turn_start.has(entity):
		return false
	return not entity.stays_tapped


## Curée : les dégâts de plus qu'infligent ce tour-ci les attaques de `creature`. Le bonus d'un sort
## de race ne profite qu'aux créatures de cette race (Curée, race Oiseau). 0 hors du plateau.
func bonus_attack_damage_by(creature: CardInstance) -> int:
	var owner: PlayerState = _owner_of(creature)
	if owner == null or owner.bonus_attack_damage_turn != state.turn_number:
		return 0
	var total: int = 0
	for race: String in owner.bonus_attack_damage:
		if race == "" or creature.data.is_of_race(race):
			total += owner.bonus_attack_damage[race]
	return total


## Les dégâts de plus d'un coup de `source` sur `target` qui en inflige déjà `amount` : rien si le coup
## n'en inflige aucun (GDD, Combat). Curée, pour une attaque ; Buse Chasseresse, contre une créature
## déjà blessée. Les deux se cumulent.
func extra_combat_damage(
	source: CardInstance, target: CardInstance, amount: int, kind: MatchEvents.DamageKind
) -> int:
	if amount <= 0:
		return 0
	var extra: int = 0
	if kind == MatchEvents.DamageKind.ATTACK:
		extra += bonus_attack_damage_by(source)
	var effect: CardEffect = _effect_of(source)
	if effect != null and target.data.is_creature() and target.damage > 0:
		extra += effect.bonus_damage_to_wounded()
	return extra


# --- Ce que le joueur peut faire ------------------------------------------------------------------
# Les requêtes de l'UI et de l'IA (voir ActionCatalog). Elles font les mêmes vérifications que les
# actions, sans rien changer au match : un joueur qui n'a pas la main n'y trouve rien.


## Les emplacements où le joueur peut invoquer cette carte de sa main, maintenant ; en détruisant
## `batramorphosis_tadpole` pour Batramorphose, s'il est donné.
func summon_places(
	player_index: int, card: CardInstance, batramorphosis_tadpole: CardInstance = null
) -> Array[BoardPlace]:
	if _why_player_cannot_play(player_index) != "":
		return []
	var player: PlayerState = state.active_player()
	return _places_where(
		func(place: BoardPlace) -> bool:
			return _why_card_cannot_be_summoned(player, card, place.line, place.slot, batramorphosis_tadpole) == ""
	)


## Les emplacements où le joueur peut invoquer cette carte de sa défausse (Axolotl Régénérant), en
## détruisant ce Têtard.
func discard_summon_places(
	player_index: int, card: CardInstance, sacrificed_tadpole: CardInstance
) -> Array[BoardPlace]:
	if _why_player_cannot_play(player_index) != "":
		return []
	var player: PlayerState = state.active_player()
	return _places_where(
		func(place: BoardPlace) -> bool:
			return (
				_why_card_cannot_be_summoned_from_discard(player, card, place.line, place.slot, sacrificed_tadpole)
				== ""
			)
	)


## Les entités adverses que cette créature peut attaquer, maintenant.
func attack_targets(player_index: int, attacker: CardInstance) -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	if _why_player_cannot_play(player_index) != "":
		return result
	var player: PlayerState = state.active_player()
	for entity: CardInstance in state.opponent_of(player.index).board.entities():
		if _why_creature_cannot_attack(player, attacker, entity) == "":
			result.append(entity)
	return result


## Replay : les entités adverses que l'attaquant peut viser à nouveau.
func new_attack_targets(player_index: int) -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	if awaited_decision() != MatchState.Decision.NEW_ATTACK_TARGET or player_index != awaited_player():
		return result
	var attacker_owner: PlayerState = _pending_attack.attacker_owner
	for entity: CardInstance in state.opponent_of(attacker_owner.index).board.entities():
		if _why_target_cannot_be_attacked(attacker_owner, _pending_attack.attacker, entity) == "":
			result.append(entity)
	return result


## Les emplacements de l'autre ligne où cette créature peut aller, maintenant.
func line_change_places(player_index: int, creature: CardInstance) -> Array[BoardPlace]:
	var result: Array[BoardPlace] = []
	if _why_player_cannot_play(player_index) != "":
		return result
	var player: PlayerState = state.active_player()
	if not player.board.contains(creature):
		return result
	var new_line: Board.Line = Board.other_line(player.board.line_of(creature))
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		if _why_creature_cannot_change_line(player, creature, slot) == "":
			result.append(BoardPlace.new(new_line, slot))
	return result


## Les emplacements où le joueur peut invoquer le jeton que propose le terrain (TERRAIN_TOKEN).
func terrain_token_places(player_index: int) -> Array[BoardPlace]:
	if awaited_decision() != MatchState.Decision.TERRAIN_TOKEN or player_index != awaited_player():
		return []
	var board: Board = state.active_player().board
	return _places_where(
		func(place: BoardPlace) -> bool:
			return _why_entity_cannot_go_there(board, _terrain_token(), place.line, place.slot) == ""
	)


func can_end_phase(player_index: int) -> bool:
	return _why_player_cannot_play(player_index) == ""


func can_swap_commanders(player_index: int) -> bool:
	return can_end_phase(player_index) and _why_commanders_cannot_swap(state.active_player()) == ""


## Le joueur peut renoncer à répondre, à jouer dans la fenêtre de phase, au jeton du terrain, ou, pendant
## un replay, à attaquer.
func can_pass(player_index: int) -> bool:
	if _why_match_not_running() != "" or player_index != awaited_player():
		return false
	return [
		MatchState.Decision.RESPOND, MatchState.Decision.PHASE_WINDOW, MatchState.Decision.TERRAIN_TOKEN,
		MatchState.Decision.NEW_ATTACK_TARGET,
	].has(awaited_decision())


func _places_where(is_valid: Callable) -> Array[BoardPlace]:
	var result: Array[BoardPlace] = []
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			var place := BoardPlace.new(line, slot)
			if is_valid.call(place):
				result.append(place)
	return result


# --- Opérations des effets (appelées par EffectContext) -------------------------------------------


## `dealer` : le joueur dont le sort ou la carte inflige les dégâts.
func _deal_effect_damage(target: CardInstance, amount: int, source: CardInstance, dealer: PlayerState) -> void:
	var owner: PlayerState = _owner_of(target)
	if owner == null or amount <= 0:
		return
	target.damage += amount
	events.damage_dealt.emit(owner.index, target, amount, source, MatchEvents.DamageKind.EFFECT, dealer.index)
	if not _is_alive(target):
		_destroy_entity(owner, target, MatchEvents.DestructionCause.EFFECT)


func _tap_and_lock(target: CardInstance) -> void:
	var owner: PlayerState = _owner_of(target)
	_tap(owner, target)
	target.stays_tapped = true
	events.entity_untap_skipped_next_turn.emit(owner.index, target)


func _move_by_effect(creature: CardInstance, place: BoardPlace) -> void:
	var owner: PlayerState = _owner_of(creature)
	owner.board.remove(creature)
	owner.board.place(creature, place.line, place.slot)
	events.entity_moved.emit(owner.index, creature, place.line, place.slot, MatchEvents.MoveCause.EFFECT)


func _add_modifier(creature: CardInstance, modifier: StatModifier) -> void:
	creature.modifiers.append(modifier)
	events.entity_stats_changed.emit(owner_index_of(creature), creature)


func _heal(target: CardInstance, amount: int) -> void:
	var owner: PlayerState = _owner_of(target)
	if owner == null or target.hemorrhaging:
		return
	var healed: int = mini(amount, target.damage)
	if healed <= 0:
		return
	target.damage -= healed
	events.entity_healed.emit(owner.index, target, healed)


func _untap_by_effect(entity: CardInstance) -> void:
	var owner: PlayerState = _owner_of(entity)
	if owner == null or not entity.tapped:
		return
	entity.untap()
	events.entity_untapped.emit(owner.index, entity)




func _await_killer_to_untap(player: PlayerState, race: String) -> void:
	player.untap_next_killer_race = race
	player.untap_next_killer_turn = state.turn_number


func _add_bonus_attack_damage(player: PlayerState, amount: int, race: String) -> void:
	if player.bonus_attack_damage_turn != state.turn_number:
		player.bonus_attack_damage.clear()
		player.bonus_attack_damage_turn = state.turn_number
	player.bonus_attack_damage[race] = player.bonus_attack_damage.get(race, 0) + amount


# --- Règles internes ------------------------------------------------------------------------------


func _why_creature_cannot_attack(player: PlayerState, attacker: CardInstance, target: CardInstance) -> String:
	if state.phase != MatchState.Phase.COMBAT:
		return "On n'attaque qu'en phase de combat."
	if not player.board.contains(attacker):
		return "Cette créature n'est pas sur votre plateau."
	if not attacker.data.is_creature():
		return "Un artéfact n'attaque pas."
	var why_not: String = _why_combat_action_is_spent(
		attacker, attacker.has_attacked, attacker.has_changed_line, "Cette créature a déjà attaqué."
	)
	if why_not != "":
		return why_not
	return _why_target_cannot_be_attacked(player, attacker, target)


## La cible peut-elle être choisie pour cette attaque ? À la déclaration et au replay. Une créature
## adverse qui doit être attaquée en priorité (Hoplite Crapaud-Buffle, Salamandre Gardien), si elle est
## à portée, doit être visée ; s'il y en a plusieurs à portée, l'attaquant choisit laquelle.
func _why_target_cannot_be_attacked(player: PlayerState, attacker: CardInstance, target: CardInstance) -> String:
	var why_not: String = _why_target_out_of_reach(player, attacker, target)
	if why_not != "" or _must_be_attacked_first(target):
		return why_not
	for entity: CardInstance in state.opponent_of(player.index).board.entities():
		if _must_be_attacked_first(entity) and _why_target_out_of_reach(player, attacker, entity) == "":
			return "%s doit être attaqué en priorité : il est à portée." % entity.data.display_name
	return ""


func _must_be_attacked_first(entity: CardInstance) -> bool:
	var effect: CardEffect = _effect_of(entity)
	return effect != null and effect.must_be_attacked_first()


## La cible est-elle toujours atteignable : sur le plateau adverse, et à portée ? Sinon, après une
## réponse, l'attaque est rejouée ou ratée (voir _resolve_attack).
func _why_target_out_of_reach(player: PlayerState, attacker: CardInstance, target: CardInstance) -> String:
	var opponent: PlayerState = state.opponent_of(player.index)
	if not opponent.board.contains(target):
		return "Cette cible n'est pas sur le plateau adverse."
	var attacker_line: Board.Line = player.board.line_of(attacker)
	var target_line: Board.Line = opponent.board.line_of(target)
	if not CombatRules.is_in_range(attacker_line, target_line, range_of(attacker)):
		return "Cible hors de portée : elle est à distance %d, la portée est de %d." % [
			CombatRules.distance(attacker_line, target_line), range_of(attacker)
		]
	return ""


func _why_creature_cannot_change_line(player: PlayerState, creature: CardInstance, slot: int) -> String:
	if state.phase != MatchState.Phase.COMBAT:
		return "On ne change de ligne qu'en phase de combat."
	if not player.board.contains(creature):
		return "Cette créature n'est pas sur votre plateau."
	if not creature.data.is_creature():
		return "Un artéfact ne change jamais de ligne."
	var why_not: String = _why_combat_action_is_spent(
		creature, creature.has_changed_line, creature.has_attacked, "Cette créature a déjà changé de ligne."
	)
	if why_not != "":
		return why_not
	var current_line: Board.Line = player.board.line_of(creature)
	if current_line == Board.Line.FRONT and not player.board.has_creature_in(Board.Line.FRONT, creature):
		return "Votre dernière créature de ligne de front ne peut pas reculer."
	var new_line: Board.Line = Board.other_line(current_line)
	if player.board.is_full(new_line):
		return "L'autre ligne est pleine."
	if not Board.is_valid_slot(slot):
		return "Cet emplacement n'existe pas."
	if not player.board.is_free(new_line, slot):
		return "Cet emplacement est occupé."
	return ""


## GDD, Engagement et Vol : attaquer ou changer de ligne engage la créature, qui ne peut alors plus
## rien faire. Avec Vol, elle peut faire l'autre action en restant engagée : au plus une attaque et un
## changement de ligne, dans l'ordre de son choix. `done` dit si l'action demandée est déjà faite,
## `other_done` si l'autre l'est.
func _why_combat_action_is_spent(
	creature: CardInstance, done: bool, other_done: bool, done_message: String
) -> String:
	if not creature.tapped:
		return ""
	if done:
		return done_message
	if not other_done:
		return "Cette créature est engagée."
	if not has_trait(creature, CardIds.FLYING_TRAIT):
		return "Sans Vol, une créature ne peut pas attaquer et changer de ligne dans la même phase."
	return ""


## L'attaque déclarée, la réponse éventuelle résolue (GDD, Cible qui change pendant une attaque).
## Elle est rejouée si une créature est arrivée sur la ligne visée, ou si la cible est perdue :
## l'attaquant choisit à nouveau sa cible, ou y renonce, et l'attaque est ratée s'il n'en reste aucune.
## Elle est ratée aussi si l'attaquant a quitté le plateau. Une réponse qui remplit un objectif ne
## termine pas le match au milieu de l'attaque : l'attaque se résout d'abord.
func _resolve_attack() -> void:
	var pending: PendingAttack = _pending_attack
	var player: PlayerState = pending.attacker_owner
	if not player.board.contains(pending.attacker):
		_end_attack(false)
		return
	if _new_creature_on_target_line(pending) or _target_lost(pending):
		# La réponse a déjà rempli un objectif (une Déroute) : on ne demande pas de nouvelle cible à un
		# match gagné. L'attaque est ratée, et le match se termine avec elle (voir _end_attack).
		if _attackable_targets(player, pending.attacker).is_empty() or _is_an_objective_met():
			_end_attack(false)
			return
		_awaiting_new_target = true
		events.decision_required.emit(player.index, MatchState.Decision.NEW_ATTACK_TARGET)
		return
	_fight(player, pending.attacker, pending.target)
	_end_attack(true)


## Après la réponse, la cible n'est plus atteignable, quelle qu'en soit la raison : elle a quitté le
## plateau (« La cible est détruite »), changé de ligne hors de portée (« La cible sort de portée »),
## ou la portée de l'attaquant a changé (« La portée de l'attaquant change »).
func _target_lost(pending: PendingAttack) -> bool:
	return _why_target_out_of_reach(pending.attacker_owner, pending.attacker, pending.target) != ""


func _new_creature_on_target_line(pending: PendingAttack) -> bool:
	var defender: PlayerState = state.opponent_of(pending.attacker_owner.index)
	for entity: CardInstance in defender.board.entities_in(pending.target_line):
		if entity.data.is_creature() and not pending.creatures_on_target_line.has(entity):
			return true
	return false


func _attackable_targets(player: PlayerState, attacker: CardInstance) -> Array[CardInstance]:
	var targets: Array[CardInstance] = []
	for entity: CardInstance in state.opponent_of(player.index).board.entities():
		if _why_target_cannot_be_attacked(player, attacker, entity) == "":
			targets.append(entity)
	return targets


## Les dégâts de l'attaque, la riposte, les statuts (Peau toxique, Serres coupantes), puis les morts.
func _fight(player: PlayerState, attacker: CardInstance, target: CardInstance) -> void:
	var defender: PlayerState = state.opponent_of(player.index)
	_deal_combat_damage(defender, target, attacker, MatchEvents.DamageKind.ATTACK)
	if _is_alive(target) and has_trait(target, CardIds.COUNTER_ATTACK_TRAIT):
		_deal_combat_damage(player, attacker, target, MatchEvents.DamageKind.RIPOSTE)
	_apply_toxic_skin(player, attacker, defender, target)
	_apply_sharp_talons(attacker, defender, target)
	var target_killed: bool = not _is_alive(target)
	var attacker_killed: bool = not _is_alive(attacker)
	_destroy_if_dead(defender, target)
	_destroy_if_dead(player, attacker)
	if target_killed and target.data.is_creature():
		_trigger_combat_kill(player, attacker, target)
	if attacker_killed:
		_trigger_combat_kill(defender, target, attacker)


func _end_attack(fought: bool) -> void:
	var pending: PendingAttack = _pending_attack
	_pending_attack = null
	_awaiting_new_target = false
	if not fought:
		events.attack_missed.emit(pending.attacker_owner.index, pending.attacker, pending.target)
	events.attack_ended.emit(pending.attacker_owner.index, pending.attacker, pending.target)
	_advance_empty_front_lines()
	_end_match_if_objective_met()


## Attaque − Défense, avec le bonus de l'attaquant pour cette attaque (Chevalier Faucon Pèlerin), puis
## les dégâts de plus (Curée, Buse Chasseresse) si le coup fait au moins 1 dégât : un coup inférieur ou
## égal à la Défense n'en fait aucun (GDD, Combat).
func _deal_combat_damage(
	target_owner: PlayerState, target: CardInstance, source: CardInstance, kind: MatchEvents.DamageKind
) -> void:
	var source_owner: PlayerState = state.opponent_of(target_owner.index)
	var source_effect: CardEffect = _effect_of(source)
	var attack_value: int = attack_of(source)
	if kind == MatchEvents.DamageKind.ATTACK and source_effect != null:
		attack_value += source_effect.attack_bonus_when_attacking(source)
	var amount: int = CombatRules.damage(attack_value, defense_of(target))
	amount += extra_combat_damage(source, target, amount, kind)
	if amount == 0:
		return
	target.damage += amount
	events.damage_dealt.emit(target_owner.index, target, amount, source, kind, source_owner.index)


## La créature `killer` vient de tuer `victim` au combat : son effet déclenché, si elle est toujours en
## jeu (Pie-grièche Assassine, Aigle Royal).
func _trigger_combat_kill(killer_owner: PlayerState, killer: CardInstance, victim: CardInstance) -> void:
	if not killer_owner.board.contains(killer):
		return
	var effect: CardEffect = _effect_of(killer)
	if effect != null:
		effect.on_combat_kill(_context_of(killer_owner, killer), victim)
	_untap_awaited_killer(killer_owner, killer)


## Eprex, Seigneur des Serres : la première créature de la race guettée qui tue au combat ce tour se dégage.
## Si elle s'est déjà dégagée d'elle-même (Aigle Royal), l'effet attend la mort suivante.
func _untap_awaited_killer(killer_owner: PlayerState, killer: CardInstance) -> void:
	if killer_owner.untap_next_killer_turn != state.turn_number or not killer.tapped:
		return
	if not killer.data.is_of_race(killer_owner.untap_next_killer_race):
		return
	killer_owner.untap_next_killer_turn = -1
	_untap_by_effect(killer)


## « Quand cette créature meurt, … » : l'effet de l'entité qui vient de quitter le plateau (Grenouille
## Sentinelle).
func _trigger_death(player: PlayerState, entity: CardInstance) -> void:
	var effect: CardEffect = _effect_of(entity)
	if effect != null:
		effect.on_death(_context_of(player, entity))


## « Fin de votre tour : … » : les effets des cartes en jeu du joueur dont le tour se termine.
func _trigger_end_of_turn(player: PlayerState) -> void:
	for entity: CardInstance in player.board.entities():
		var effect: CardEffect = _effect_of(entity)
		if effect != null:
			effect.on_end_of_owner_turn(_context_of(player, entity))


func _effect_of(card: CardInstance) -> CardEffect:
	return EffectRegistry.effect_of(card.data.id) if card != null else null


## Le contexte d'un effet continu ou déclenché : la carte en jeu et son propriétaire, sans cible.
func _context_of(owner: PlayerState, source: CardInstance) -> EffectContext:
	return EffectContext.new(self, owner, source, EffectTargets.none())


## Les bonus temporaires de l'entité, puis ceux que lui donnent les effets continus des cartes en jeu,
## et enfin celui du terrain.
func _modifiers_of(entity: CardInstance) -> Array[StatModifier]:
	var result: Array[StatModifier] = entity.modifiers.duplicate()
	if _owner_of(entity) == null:
		return result
	for player: PlayerState in state.players:
		for source: CardInstance in player.board.entities():
			var effect: CardEffect = _effect_of(source)
			var bonus: StatModifier = effect.continuous_bonus(self, source, entity) if effect != null else null
			if bonus != null:
				result.append(bonus)
	if _has_terrain_bonus(entity):
		result.append(_terrain_bonus)
	return result


## GDD, Terrain : toute créature en jeu de la race du terrain a son bonus, quelle que soit son
## allégeance. Nom exact : un Têtard (Bébé Batracien) n'a pas le bonus des Batraciens.
func _has_terrain_bonus(entity: CardInstance) -> bool:
	return _terrain_bonus != null and entity.data.is_creature() and entity.data.is_of_race(_terrain.bonus_race)


## GDD, Combat : une créature qui attaque une créature à Peau toxique, ou qu'une créature à Peau
## toxique attaque, est empoisonnée, même si l'attaque ne fait aucun dégât. Pas un artéfact.
func _apply_toxic_skin(
	attacker_owner: PlayerState, attacker: CardInstance, defender: PlayerState, target: CardInstance
) -> void:
	if has_trait(target, CardIds.TOXIC_SKIN_TRAIT):
		_poison(attacker_owner, attacker)
	if has_trait(attacker, CardIds.TOXIC_SKIN_TRAIT) and target.data.is_creature():
		_poison(defender, target)


## Serres coupantes (Saigneur Milan) : à l'issue d'un combat, la créature attaquée subit Hémorragie.
## Comme Peau toxique, même si l'attaque ne fait aucun dégât ; pas un artéfact, ni une créature morte.
func _apply_sharp_talons(attacker: CardInstance, defender: PlayerState, target: CardInstance) -> void:
	if not has_trait(attacker, CardIds.SHARP_TALONS_TRAIT) or not target.data.is_creature():
		return
	if not _is_alive(target) or target.hemorrhaging:
		return
	target.hemorrhaging = true
	events.entity_hemorrhaging.emit(defender.index, target)


func _poison(owner: PlayerState, creature: CardInstance) -> void:
	if creature.poisoned:
		return
	creature.poisoned = true
	events.entity_poisoned.emit(owner.index, creature)


## GDD, Combat : une créature empoisonnée subit 1 dégât à la fin du tour de chaque joueur, jusqu'à
## sa mort. Ces dégâts ignorent la Défense.
func _apply_poison() -> void:
	for player: PlayerState in state.players:
		for entity: CardInstance in player.board.entities():
			if not entity.poisoned:
				continue
			entity.damage += RulesConfig.POISON_DAMAGE
			events.damage_dealt.emit(
				player.index, entity, RulesConfig.POISON_DAMAGE, null, MatchEvents.DamageKind.POISON, -1
			)
			if not _is_alive(entity):
				_destroy_entity(player, entity, MatchEvents.DestructionCause.POISON)
	_advance_empty_front_lines()


func _is_alive(entity: CardInstance) -> bool:
	return remaining_hp_of(entity) > 0


func _destroy_if_dead(entity_owner: PlayerState, entity: CardInstance) -> void:
	if not _is_alive(entity):
		_destroy_entity(entity_owner, entity, MatchEvents.DestructionCause.COMBAT)


func _tap(player: PlayerState, entity: CardInstance) -> void:
	if entity.tapped:
		return
	entity.tapped = true
	events.entity_tapped.emit(player.index, entity)


func _owner_of(entity: CardInstance) -> PlayerState:
	for player: PlayerState in state.players:
		if player.board.contains(entity):
			return player
	return null


## GDD, avancée automatique : dès que la ligne de front d'un joueur est vide, ses créatures de ligne
## arrière passent en ligne de front, chacune sur l'emplacement en face du sien ; les artéfacts
## restent. Appelée à la fin de chaque action, une fois sa résolution terminée.
func _advance_empty_front_lines() -> void:
	for player: PlayerState in state.players:
		if not player.board.entities_in(Board.Line.FRONT).is_empty():
			continue
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			var entity: CardInstance = player.board.entity_at(Board.Line.BACK, slot)
			if entity == null or not entity.data.is_creature():
				continue
			player.board.remove(entity)
			player.board.place(entity, Board.Line.FRONT, slot)
			events.entity_moved.emit(
				player.index, entity, Board.Line.FRONT, slot, MatchEvents.MoveCause.AUTO_ADVANCE
			)


func _why_card_cannot_be_summoned(
	player: PlayerState, card: CardInstance, line: Board.Line, slot: int, batramorphosis_tadpole: CardInstance
) -> String:
	if state.phase != MatchState.Phase.MAIN:
		return "On n'invoque que pendant sa phase principale."
	if not player.hand.has(card):
		return "Cette carte n'est pas dans votre main."
	if card.data.is_spell():
		return "Un sort ne s'invoque pas : il se lance."
	if batramorphosis_tadpole != null:
		if not has_trait(card, CardIds.BATRAMORPHOSIS_TRAIT):
			return "Cette créature n'a pas Batramorphose."
		if not _is_tadpole_of(player, batramorphosis_tadpole):
			return "Batramorphose demande de détruire l'un de vos jetons Têtard en jeu."
	var cost: int = _summon_cost(card, batramorphosis_tadpole != null)
	if cost > player.resources:
		return "Pas assez de ressources : cette carte coûte %d, vous en avez %d." % [cost, player.resources]
	return _why_entity_cannot_go_there(player.board, card.data, line, slot, batramorphosis_tadpole)


func _why_card_cannot_be_summoned_from_discard(
	player: PlayerState, card: CardInstance, line: Board.Line, slot: int, sacrificed_tadpole: CardInstance
) -> String:
	if state.phase != MatchState.Phase.MAIN:
		return "On n'invoque que pendant sa phase principale."
	if not player.discard.has(card):
		return "Cette carte n'est pas dans votre défausse."
	var effect: CardEffect = _effect_of(card)
	if effect == null or not effect.can_be_summoned_from_discard():
		return "Cette carte ne s'invoque pas depuis la défausse."
	if sacrificed_tadpole == null or not _is_tadpole_of(player, sacrificed_tadpole):
		return "Pour l'invoquer depuis la défausse, détruisez l'un de vos jetons Têtard en jeu."
	return _why_entity_cannot_go_there(player.board, card.data, line, slot, sacrificed_tadpole)


## Le moteur attend que le joueur actif joue (phase principale ou de combat) : restent l'entité, et
## la phase. GDD, Engagement : sauf si son effet dit explicitement qu'elle se joue en phase de combat
## (aucune dans le POC), une créature n'active sa capacité que pendant la phase principale.
func _why_ability_cannot_be_activated(player: PlayerState, source: CardInstance) -> String:
	if source == null or not player.board.contains(source):
		return "Cette entité n'est pas sur votre plateau."
	var effect: CardEffect = _effect_of(source)
	if effect == null or not effect.is_activated_ability():
		return "Cette entité n'a pas de capacité « Engager : »."
	if source.tapped:
		return "Cette entité est engagée : elle ne peut pas activer sa capacité."
	if state.phase != MatchState.Phase.MAIN and source.data.is_creature():
		return "Une créature n'active sa capacité « Engager : » que pendant la phase principale."
	return ""


## Les règles de placement, communes aux invocations et aux jetons. `leaving` est l'entité qui aura
## quitté le plateau au moment de poser la nouvelle (le Têtard de Batramorphose) : son emplacement
## compte comme libre, et elle ne compte plus comme créature de front.
func _why_entity_cannot_go_there(
	board: Board, data: CardData, line: Board.Line, slot: int, leaving: CardInstance = null
) -> String:
	if not Board.is_valid_slot(slot):
		return "Cet emplacement n'existe pas."
	if data.is_artifact() and line != Board.Line.BACK:
		return "Un artéfact se pose en ligne arrière."
	var occupant: CardInstance = board.entity_at(line, slot)
	if occupant != null and occupant != leaving:
		return "Cet emplacement est occupé."
	if (
		data.is_creature()
		and line == Board.Line.BACK
		and not board.has_creature_in(Board.Line.FRONT, leaving)
	):
		return "Il faut au moins une créature en ligne de front pour invoquer en ligne arrière."
	return ""


func _is_tadpole_of(player: PlayerState, entity: CardInstance) -> bool:
	return entity.is_token and entity.data.id == CardIds.TADPOLE_TOKEN and player.board.contains(entity)


## GDD, Batramorphose : le coût baisse de 1 et ne descend pas sous 0.
func _summon_cost(card: CardInstance, uses_batramorphosis: bool) -> int:
	var cost: int = card.data.cost
	if uses_batramorphosis:
		cost -= RulesConfig.BATRAMORPHOSIS_COST_REDUCTION
	return maxi(cost, 0)


func _spend_resources(player: PlayerState, amount: int) -> void:
	if amount == 0:
		return
	player.resources -= amount
	events.resources_changed.emit(player.index, player.resources, player.max_resources)


## Troubadour Batracien : perdre des PV pour activer sa capacité. Permis même avec son dernier PV ;
## il meurt alors, et l'effet se produit quand même.
func _pay_hp_cost(player: PlayerState, source: CardInstance, amount: int) -> void:
	if amount <= 0:
		return
	source.damage += amount
	events.damage_dealt.emit(player.index, source, amount, source, MatchEvents.DamageKind.COST, player.index)
	if not _is_alive(source):
		_destroy_entity(player, source, MatchEvents.DestructionCause.COST)


## L'entité quitte le plateau : une carte va en défausse, un jeton disparaît (GDD, Vocabulaire).
func _destroy_entity(player: PlayerState, entity: CardInstance, cause: MatchEvents.DestructionCause) -> void:
	player.board.remove(entity)
	entity.leave_play()
	if not entity.is_token:
		player.discard.append(entity)
	events.entity_destroyed.emit(player.index, entity, cause)
	_announce_continuous_bonus_change(player, entity)
	_refill_deck_if_empty(player)
	_trigger_death(player, entity)


## Une carte dont l'effet continu touche d'autres entités (Soldat Salamandre Ancestrale) arrive en jeu
## ou le quitte : les caractéristiques des autres entités de son propriétaire ont pu changer.
func _announce_continuous_bonus_change(player: PlayerState, entity: CardInstance) -> void:
	var effect: CardEffect = _effect_of(entity)
	if effect == null or not effect.affects_other_entities():
		return
	for other: CardInstance in player.board.entities():
		if other != entity:
			events.entity_stats_changed.emit(player.index, other)


## GDD, Engagement : les cartes se dégagent au début du tour de leur propriétaire, et oublient leurs
## actions de combat du tour précédent (même celles qu'un effet empêche de se dégager). Une carte
## engagée par Brume du Marais saute ce dégagement-là.
func _untap_entities(player: PlayerState) -> void:
	for entity: CardInstance in player.board.entities():
		entity.reset_combat_actions()
		if entity.stays_tapped:
			entity.stays_tapped = false
			_kept_tapped_at_turn_start.append(entity)
			continue
		if entity.tapped:
			entity.untap()
			events.entity_untapped.emit(player.index, entity)


## Les bonus « jusqu'à la fin du tour » disparaissent à la fin du tour indiqué.
func _expire_modifiers() -> void:
	for player: PlayerState in state.players:
		for entity: CardInstance in player.board.entities():
			var kept: Array[StatModifier] = entity.modifiers.filter(
				func(modifier: StatModifier) -> bool: return modifier.last_turn > state.turn_number
			)
			if kept.size() != entity.modifiers.size():
				entity.modifiers = kept
				events.entity_stats_changed.emit(player.index, entity)


## Une race absente de setup.races priverait ses créatures de leurs traits sans aucune erreur : un
## Oiseau perdrait Vol. Chaque race des decks et des jetons doit donc être décrite, même sans trait.
func _assert_every_race_is_described(setup: MatchSetup) -> void:
	var cards: Array[CardData] = setup.tokens.duplicate()
	for deck: Array in setup.decks:
		for card: CardInstance in deck:
			cards.append(card.data)
	for card: CardData in cards:
		assert(
			card.race == "" or _races.has(card.race),
			"race « %s » (%s) absente de setup.races." % [card.race, card.id]
		)


# --- Sorts, réponses et fenêtres de phase ---------------------------------------------------------


func _why_match_not_running() -> String:
	if state.phase == MatchState.Phase.NOT_STARTED:
		return "Le match n'a pas encore commencé."
	if state.is_over():
		return "Le match est terminé."
	return ""


## Les actions libres du joueur actif (invoquer, attaquer, changer de ligne, finir sa phase) : il
## faut que ce soit son tour, et que le moteur n'attende rien d'autre.
func _why_player_cannot_play(player_index: int) -> String:
	var why_not: String = _why_match_not_running()
	if why_not != "":
		return why_not
	if player_index != state.active_player_index:
		return "Ce n'est pas votre tour."
	return _why_waiting_for_another_decision(MatchState.Decision.PLAY)


## Le message à afficher quand le moteur attend une autre décision que celle demandée.
func _why_waiting_for_another_decision(wanted: MatchState.Decision) -> String:
	var decision: MatchState.Decision = awaited_decision()
	if decision == wanted:
		return ""
	match decision:
		MatchState.Decision.RESPOND:
			return "L'adversaire peut répondre : attendez sa décision."
		MatchState.Decision.PHASE_WINDOW:
			return "Attendez la fin de la phase : les joueurs peuvent encore y jouer des sorts rapides."
		MatchState.Decision.NEW_ATTACK_TARGET:
			return "Choisissez d'abord la nouvelle cible de l'attaque."
		MatchState.Decision.HAND_DISCARD:
			return "Défaussez d'abord jusqu'à n'avoir que %d cartes en main." % RulesConfig.MAX_HAND_SIZE
		MatchState.Decision.TERRAIN_TOKEN:
			return "Le terrain vous propose un %s : invoquez-le, ou passez." % _terrain_token().display_name
		MatchState.Decision.EFFECT_DISCARD:
			return "Choisissez d'abord la carte à défausser."
		MatchState.Decision.DECK_ORDER:
			return "Remettez d'abord les cartes regardées sur votre deck, dans l'ordre de votre choix."
	return "Ce n'est pas le moment."


func _why_player_cannot_cast(player_index: int, card: CardInstance) -> String:
	var why_not: String = _why_match_not_running()
	if why_not != "":
		return why_not
	if player_index < 0 or player_index >= state.players.size():
		return "Joueur inconnu : %d." % player_index
	var player: PlayerState = state.players[player_index]
	if not player.hand.has(card):
		return "Cette carte n'est pas dans votre main."
	if not card.data.is_spell():
		return "Seul un sort se lance : une créature ou un artéfact s'invoque."
	var is_fast: bool = card.data.spell_speed == CardData.SpellSpeed.FAST
	match awaited_decision():
		MatchState.Decision.PLAY:
			var is_own_main_phase: bool = (
				player_index == state.active_player_index and state.phase == MatchState.Phase.MAIN
			)
			if not is_fast and not is_own_main_phase:
				return "Un sort normal ne se lance que pendant votre phase principale."
			if player_index != state.active_player_index:
				return (
					"Pendant le tour adverse, un sort rapide se joue quand vous avez la main : après une"
					+ " action adverse, en réponse, ou pendant la pioche et la fin de tour."
				)
		MatchState.Decision.RESPOND:
			if player != _responder:
				return "L'adversaire peut répondre : attendez sa décision."
			if not is_fast:
				return "On ne répond qu'avec un sort rapide."
		MatchState.Decision.PHASE_WINDOW:
			if player_index != _window_priority:
				return "Attendez que l'adversaire joue ou passe."
			if not is_fast:
				return "Un sort normal ne se lance que pendant votre phase principale."
		_:
			if player_index != awaited_player():
				return "Attendez la décision de l'adversaire."
			return _why_waiting_for_another_decision(MatchState.Decision.PLAY)
	if card.data.cost > player.resources:
		return "Pas assez de ressources : ce sort coûte %d, vous en avez %d." % [card.data.cost, player.resources]
	var effect: CardEffect = EffectRegistry.effect_of(card.data.id)
	if effect == null:
		return "L'effet de cette carte n'est pas encore programmé."
	return _why_outside_window(player, effect)


## GDD, Types de cartes : le texte d'un sort peut préciser sa fenêtre (CardEffect.PlayWindow). Main Leste ne
## se joue que pendant la phase de combat de celui qui la lance ; Poudre aux Yeux, qu'en réponse à une
## attaque adverse : l'attaque est déclarée, pas encore résolue, et c'est au défenseur de répondre.
func _why_outside_window(player: PlayerState, effect: CardEffect) -> String:
	match effect.window():
		CardEffect.PlayWindow.OWN_COMBAT_PHASE:
			if player.index != state.active_player_index or state.phase != MatchState.Phase.COMBAT:
				return "Ce sort ne se joue que pendant votre phase de combat."
		CardEffect.PlayWindow.RESPONSE_TO_ENEMY_ATTACK:
			if _pending_attack == null or _pending_attack.attacker_owner == player:
				return "Ce sort ne se joue qu'en réponse à une attaque adverse."
	return ""


func _why_spell_targets_invalid(caster: PlayerState, card: CardInstance, targets: EffectTargets) -> String:
	var effect: CardEffect = EffectRegistry.effect_of(card.data.id)
	return TargetRules.why_invalid(self, effect, EffectContext.new(self, caster, card, targets))


## Le joueur a-t-il un sort rapide qu'il pourrait lancer tout de suite (ressources et cibles) ? Sinon,
## il passe d'office : le moteur n'attend pas sa décision.
func _has_castable_fast_spell(player: PlayerState) -> bool:
	for card: CardInstance in player.hand:
		if not card.data.is_spell() or card.data.spell_speed != CardData.SpellSpeed.FAST:
			continue
		if card.data.cost > player.resources:
			continue
		var effect: CardEffect = EffectRegistry.effect_of(card.data.id)
		if effect == null or _why_outside_window(player, effect) != "":
			continue
		if not TargetRules.valid_targets(self, effect, player, card).is_empty():
			return true
	return false


## Un sort vient d'être lancé, ou une attaque déclarée : le joueur qui peut y répondre a la main. S'il
## n'a aucun sort rapide jouable, l'action se résout tout de suite.
func _offer_response(responder: PlayerState) -> void:
	if _has_castable_fast_spell(responder):
		_responder = responder
		events.decision_required.emit(responder.index, MatchState.Decision.RESPOND)
	else:
		_resolve_pending_action()


## La fenêtre de réponse est close (réponse résolue, ou passée) : le sort ou l'attaque en attente se
## résout.
func _resolve_pending_action() -> void:
	_responder = null
	if _pending_spell != null:
		var spell: PendingSpell = _pending_spell
		_pending_spell = null
		_resolve_spell(spell)
		_after_spell_chain(spell.caster)
	elif _pending_attack != null:
		_resolve_attack()


## Le sort produit son effet si ses cibles sont toujours valides (sinon, il n'en a aucun), puis part
## en défausse.
func _resolve_spell(spell: PendingSpell) -> void:
	var effect: CardEffect = EffectRegistry.effect_of(spell.card.data.id)
	var context := EffectContext.new(self, spell.caster, spell.card, spell.targets)
	var fizzles: bool = TargetRules.why_invalid(self, effect, context) != ""
	if not fizzles:
		effect.resolve(context)
	state.resolution_zone.erase(spell.card)
	spell.caster.discard.append(spell.card)
	if fizzles:
		events.spell_fizzled.emit(spell.caster.index, spell.card)
	else:
		events.spell_resolved.emit(spell.caster.index, spell.card)
	_refill_deck_if_empty(spell.caster)


## Le sort et sa réponse éventuelle sont résolus : l'avancée automatique s'applique, et le match se
## termine si l'un d'eux a rempli un objectif (une Déroute par un sort). Sinon, dans une fenêtre de
## phase, la main revient au joueur actif. Si c'est l'adversaire du joueur actif qui l'a lancé après une
## action adverse, il garde la main pour en lancer un autre.
func _after_spell_chain(caster: PlayerState) -> void:
	_advance_empty_front_lines()
	if _end_match_if_objective_met():
		return
	if _phase_window_open:
		_window_passes = 0
		_run_phase_window(state.active_player())
	elif caster.index != state.active_player_index:
		_offer_window_after_action()


func _has_pending_action() -> bool:
	return _pending_spell != null or _pending_attack != null


## Juste après une action du joueur actif (invocation, capacité, changement de ligne), son adversaire
## peut jouer un sort rapide : sans fenêtre précisée, il se joue n'importe quand (GDD, Types de
## cartes). Un sort ou une attaque, eux, lui laissent la main avant leur résolution (réponse). Il
## passe d'office s'il n'a aucun sort rapide jouable.
func _offer_window_after_action() -> void:
	var opponent: PlayerState = state.opponent_of(state.active_player_index)
	if _has_castable_fast_spell(opponent):
		_responder = opponent
		events.decision_required.emit(opponent.index, MatchState.Decision.RESPOND)


## La fin d'une action du joueur actif, une fois sa résolution terminée (invocation, changement de
## ligne, capacité, effet d'un commandant) : la ligne arrière avance si la ligne de front s'est vidée ;
## le match se termine si l'action a rempli un objectif (une Déroute par une capacité) ; sinon
## l'adversaire peut jouer un sort rapide.
func _finish_action() -> void:
	_advance_empty_front_lines()
	if _end_match_if_objective_met():
		return
	_offer_window_after_action()


func _open_phase_window() -> void:
	_phase_window_open = true
	_window_passes = 0
	_run_phase_window(state.active_player())


## Donne la main au premier joueur, à partir de `player`, qui a un sort rapide jouable. Les autres
## passent d'office. Quand les deux joueurs ont passé l'un après l'autre, la fenêtre se ferme.
func _run_phase_window(player: PlayerState) -> void:
	var current: PlayerState = player
	while _window_passes < RulesConfig.PLAYER_COUNT:
		if _has_castable_fast_spell(current):
			_window_priority = current.index
			events.decision_required.emit(current.index, MatchState.Decision.PHASE_WINDOW)
			return
		_window_passes += 1
		current = state.opponent_of(current.index)
	_close_phase_window()


func _close_phase_window() -> void:
	_phase_window_open = false
	_window_priority = -1
	if state.phase == MatchState.Phase.DRAW:
		_enter_main_phase()
	elif state.phase == MatchState.Phase.END:
		_finish_end_phase()


# --- Déroulement du tour --------------------------------------------------------------------------


## GDD, limite de tours : au-delà de 200 tours (100 par joueur), le match est déclaré nul.
func _start_turn() -> void:
	if state.turn_number >= RulesConfig.TURN_LIMIT:
		_end_match(MatchState.Outcome.TIE, -1)
		return
	state.turn_number += 1
	var player: PlayerState = state.active_player()
	player.turns_started += 1
	events.turn_started.emit(player.index, state.turn_number)
	_untap_entities(player)
	_untap_commanders(player)
	_refill_resources(player)
	_kept_tapped_at_turn_start.clear()
	_enter_phase(MatchState.Phase.DRAW)
	_draw_card(player)
	# Pioche faite, les joueurs peuvent jouer des sorts rapides avant la phase principale.
	_open_phase_window()


## GDD : on gagne 1 point de ressource par tour, jusqu'à 10 ; les points se rechargent au début du
## tour du joueur. À son premier tour, le joueur a les ressources de départ du scénario (1 dans le
## POC, 3 dans une escarmouche).
func _refill_resources(player: PlayerState) -> void:
	var gain: int = _starting_resources if player.turns_started == 1 else 1
	player.max_resources = mini(player.max_resources + gain, RulesConfig.MAX_RESOURCES)
	player.resources = player.max_resources
	events.resources_changed.emit(player.index, player.resources, player.max_resources)


## GDD, Deck : deck et défausse vides, on ne pioche pas, sans autre pénalité.
func _draw_card(player: PlayerState) -> void:
	_refill_deck_if_empty(player)
	if player.deck.is_empty():
		return
	var card: CardInstance = player.deck.pop_back()
	player.hand.append(card)
	events.card_drawn.emit(player.index, card)
	_refill_deck_if_empty(player)


## GDD, Deck : le deck n'est jamais vide. Dès qu'il l'est, la défausse est remélangée pour former un
## nouveau deck. Si la défausse est vide elle aussi, le deck le reste jusqu'à ce qu'une carte y arrive :
## on vérifie donc après chaque pioche, et après chaque carte mise en défausse (défausse de la main,
## entité détruite, sort résolu).
func _refill_deck_if_empty(player: PlayerState) -> void:
	if player.deck.is_empty() and not player.discard.is_empty():
		_reshuffle_discard_into_deck(player)


func _reshuffle_discard_into_deck(player: PlayerState) -> void:
	player.deck.assign(player.discard)
	player.discard.clear()
	_rng.shuffle(player.deck)
	events.deck_reshuffled.emit(player.index)


func _enter_phase(phase: MatchState.Phase) -> void:
	state.phase = phase
	events.phase_changed.emit(state.active_player_index, phase)


## La phase principale commence : le terrain propose d'abord son jeton au joueur actif, s'il a de la
## place pour le poser (GDD, Terrain).
func _enter_main_phase() -> void:
	_enter_phase(MatchState.Phase.MAIN)
	var token: CardData = _terrain_token()
	if token != null and _has_free_place_for(state.active_player(), token):
		_terrain_token_offered = true
		events.decision_required.emit(state.active_player_index, MatchState.Decision.TERRAIN_TOKEN)


## La phase de combat du joueur actif se termine : les objectifs comptent les créatures de chaque
## joueur (Paix, Conquête), et apprennent si le joueur actif contrôle un voleur (Butin). Puis la fin de
## tour commence, sauf si le match vient de se terminer.
func _end_combat_phase() -> void:
	var creatures_controlled: Array[int] = []
	for player: PlayerState in state.players:
		creatures_controlled.append(_creature_count(player))
	events.combat_phase_ended.emit(
		state.active_player_index, creatures_controlled, _controls_thief(state.active_player())
	)
	if _end_match_if_objective_met():
		return
	_enter_end_phase()


## Fin de tour : le poison frappe en premier, avant tout autre effet ; puis une fenêtre où les joueurs
## peuvent jouer des sorts rapides, puis la suite de la fin de tour (voir _finish_end_phase). Si le
## poison remplit un objectif (une Déroute), le match se termine là, sans fenêtre.
func _enter_end_phase() -> void:
	_enter_phase(MatchState.Phase.END)
	_apply_poison()
	if _end_match_if_objective_met():
		return
	_open_phase_window()


## Les effets « Fin de votre tour : … » (le poison a déjà frappé, en premier), puis la fin des bonus
## « jusqu'à la fin du tour ». Ensuite, au-delà de 8 cartes en main, le joueur actif défausse jusqu'à
## 8 : le tour attend ses choix. Rien de cela si un effet de fin de tour vient de remplir un objectif.
func _finish_end_phase() -> void:
	_trigger_end_of_turn(state.active_player())
	_expire_modifiers()
	if _end_match_if_objective_met():
		return
	var discard_count: int = pending_hand_discards()
	if discard_count > 0:
		events.hand_limit_discard_required.emit(state.active_player_index, discard_count)
		return
	_pass_turn()


func _pass_turn() -> void:
	events.turn_ended.emit(state.active_player_index, state.turn_number)
	if _end_match_if_objective_met():
		return
	state.active_player_index = (state.active_player_index + 1) % RulesConfig.PLAYER_COUNT
	_start_turn()


func _end_match(outcome: MatchState.Outcome, winner_index: int) -> void:
	state.outcome = outcome
	state.winner_index = winner_index
	events.match_ended.emit(outcome, winner_index)


# --- Terrain et objectifs -------------------------------------------------------------------------


func _set_terrain(terrain: TerrainData) -> void:
	_terrain = terrain
	if terrain == null:
		return
	assert(
		terrain.main_phase_token_id == "" or _tokens.has(terrain.main_phase_token_id),
		"jeton « %s » du terrain absent de setup.tokens." % terrain.main_phase_token_id
	)
	if terrain.bonus_race != "":
		_terrain_bonus = StatModifier.new()
		_terrain_bonus.attack = terrain.bonus_attack
		_terrain_bonus.defense = terrain.bonus_defense
		_terrain_bonus.hp = terrain.bonus_hp


## Le jeton que le terrain propose au début de chaque phase principale, ou null (aucun, ou absent de
## setup.tokens : _set_terrain le signale).
func _terrain_token() -> CardData:
	if _terrain == null:
		return null
	return _tokens.get(_terrain.main_phase_token_id, null)


func _has_free_place_for(player: PlayerState, data: CardData) -> bool:
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			if _why_entity_cannot_go_there(player.board, data, line, slot) == "":
				return true
	return false


func _place_token(player: PlayerState, data: CardData, line: Board.Line, slot: int) -> void:
	var token := CardInstance.new(data)
	token.is_token = true
	_enter_play(player, token, line, slot)
	events.token_created.emit(player.index, token, line, slot)


## L'entité arrive en jeu (invoquée, ou créée pour un jeton) : elle retient le tour de son arrivée. Un
## déplacement (changement de ligne, avancée automatique, effet) ne passe pas par ici.
func _enter_play(player: PlayerState, entity: CardInstance, line: Board.Line, slot: int) -> void:
	entity.entered_play_on_turn = state.turn_number
	player.board.place(entity, line, slot)


## GDD, Escarmouche : les bandits. Le joueur contrôle un voleur : sur sa ligne de front, une créature
## dégagée, en jeu depuis le début du tour en cours. Une créature qui a attaqué puis s'est dégagée par
## un effet en est un ; une créature avancée automatiquement aussi ; pas une créature arrivée en jeu
## pendant ce tour. Un jeton est une créature comme une autre.
func _controls_thief(player: PlayerState) -> bool:
	for entity: CardInstance in player.board.entities_in(Board.Line.FRONT):
		if _is_thief(entity):
			return true
	return false


## Une créature de la ligne de front vole si elle est dégagée et en jeu depuis le début du tour en cours.
func _is_thief(entity: CardInstance) -> bool:
	return entity.data.is_creature() and not entity.tapped and entity.entered_play_on_turn < state.turn_number


## Les créatures que contrôle le joueur, jetons compris (GDD, Périmètre du POC).
func _creature_count(player: PlayerState) -> int:
	var count: int = 0
	for entity: CardInstance in player.board.entities():
		if entity.data.is_creature():
			count += 1
	return count


func _create_objectives(objectives: Array[ObjectiveData]) -> void:
	assert(
		objectives.is_empty() or objectives.size() == RulesConfig.PLAYER_COUNT,
		"un objectif par joueur, ou aucun."
	)
	for player_index: int in objectives.size():
		var objective: Objective = ObjectiveFactory.create(objectives[player_index], player_index)
		assert(objective != null, "type d'objectif inconnu : « %s »." % objectives[player_index].type)
		objective.listen_to(events)
		objective.progressed.connect(_on_objective_progressed)
		_objectives.append(objective)


func _on_objective_progressed(player_index: int, counter: int, threshold: int) -> void:
	events.objective_progressed.emit(player_index, counter, threshold)


## GDD, Fin de partie : le match se termine dès qu'une allégeance remplit sa condition de victoire.
## Vérifié là où les objectifs progressent. Ceux du POC : à la fin d'une attaque (créature tuée), à la
## fin d'une phase de combat (Paix, et Butin d'une escarmouche) et à la fin d'un tour (adversaire sans
## créature). La Déroute d'une escarmouche monte à chaque mort, quelle qu'en soit la cause : aussi une
## fois résolus un sort et sa réponse (_after_spell_chain), une capacité, l'effet d'un commandant ou
## une invocation (_finish_action), le poison (_enter_end_phase) et les effets de fin de tour
## (_finish_end_phase). Jamais au milieu d'une résolution : une réponse qui tue laisse d'abord se
## résoudre le sort ou l'attaque auquel elle répond. Un nouveau type d'objectif qui progresserait
## ailleurs demandera d'appeler cette fonction là aussi. Un match terminé le reste : un second appel
## ne l'annonce pas deux fois. Les conditions d'un scénario ne se remplissent jamais en même temps ;
## si c'était le cas, le match serait nul.
func _end_match_if_objective_met() -> bool:
	if state.is_over():
		return true
	var winners: Array[int] = []
	for objective: Objective in _objectives:
		if objective.is_met():
			winners.append(objective.owner_index)
	if winners.is_empty():
		return false
	if winners.size() == 1:
		_end_match(MatchState.Outcome.VICTORY, winners[0])
	else:
		_end_match(MatchState.Outcome.TIE, -1)
	return true


func _is_an_objective_met() -> bool:
	for objective: Objective in _objectives:
		if objective.is_met():
			return true
	return false


# --- Commandants ----------------------------------------------------------------------------------


## Chaque joueur a ses deux commandants, ou aucun : un joueur peut n'en avoir aucun face à un joueur qui
## en a deux (null pour lui dans les deux tableaux), mais jamais un seul.
func _create_commanders(setup: MatchSetup) -> void:
	assert(
		setup.front_commanders.size() == setup.back_commanders.size()
		and (setup.front_commanders.is_empty() or setup.front_commanders.size() == RulesConfig.PLAYER_COUNT),
		"un tableau de commandants par ligne, avec une entrée par joueur, ou vides."
	)
	for player_index: int in setup.front_commanders.size():
		var front: CommanderData = setup.front_commanders[player_index]
		var back: CommanderData = setup.back_commanders[player_index]
		assert((front == null) == (back == null), "deux commandants par joueur, ou aucun : jamais un seul.")
		if front == null or back == null:
			continue
		var player: PlayerState = state.players[player_index]
		# Des copies : ce que porte un commandant (T47) ne change plus une fois le match créé, même si
		# le MatchSetup change ensuite.
		player.front_commander = Commander.new(front.copy())
		player.back_commander = Commander.new(back.copy())


func _commander_effect(player: PlayerState, line: Board.Line) -> CardEffect:
	var commander: Commander = player.commander_on(line)
	return commander.data.effect_on(line) if commander != null else null


## GDD, Commandants : leurs effets ne se jouent que pendant la phase principale, un par commandant et
## par tour. Un effet qui coûte des ressources (GDD, Escarmouche : les bandits) demande de les avoir.
func _why_commander_cannot_be_activated(player: PlayerState, line: Board.Line) -> String:
	if not player.has_commanders():
		return "Vous n'avez pas de commandants."
	if state.phase != MatchState.Phase.MAIN:
		return "Les commandants n'agissent que pendant votre phase principale."
	if player.commander_on(line).tapped:
		return "Ce commandant est engagé : il a déjà produit son effet ce tour."
	var effect: CardEffect = _commander_effect(player, line)
	if effect == null:
		# GDD, L'équipement et les maîtrises : un emplacement vide ne donne aucun effet.
		var data: CommanderData = player.commander_on(line).data
		if data.carries_equipment and data.equipment_on(line) == null:
			return "Ce commandant ne porte aucun équipement sur cette ligne : il n'a aucun effet."
		return "L'effet de ce commandant n'est pas encore programmé."
	var cost: int = effect.activation_resource_cost()
	if cost > player.resources:
		return "Pas assez de ressources : cet effet coûte %d, vous en avez %d." % [cost, player.resources]
	return ""


func _why_commanders_cannot_swap(player: PlayerState) -> String:
	if not player.has_commanders():
		return "Vous n'avez pas de commandants."
	if state.phase != MatchState.Phase.COMBAT:
		return "Les commandants n'échangent leur position que pendant votre phase de combat."
	if player.commanders_swapped_on_turn == state.turn_number:
		return "Vos commandants ont déjà échangé leur position ce tour."
	if player.front_commander.tapped and player.back_commander.tapped:
		return "Vos deux commandants sont engagés : il en faut au moins un dégagé pour les échanger."
	return ""


## GDD, Engagement : les commandants se dégagent au début du tour de leur propriétaire.
func _untap_commanders(player: PlayerState) -> void:
	if not player.has_commanders():
		return
	for commander: Commander in [player.front_commander, player.back_commander]:
		if commander.tapped:
			commander.tapped = false
			events.commander_untapped.emit(player.index, commander)


## L'effet est produit : la ligne arrière avance si la ligne de front s'est vidée, puis l'adversaire
## peut jouer un sort rapide, sauf si l'effet vient de donner la victoire (voir _finish_action). Si
## l'effet attend encore un choix du joueur, cela se fera quand il l'aura fait.
func _end_activation_unless_choice_pending() -> void:
	if _pending_choice != null:
		return
	_finish_action()


## Le joueur défausse `count` cartes de son choix (EFFECT_DISCARD), autant que sa main en contient.
func _ask_effect_discard(player: PlayerState, count: int) -> void:
	_assert_choice_can_be_asked()
	var discard_count: int = mini(count, player.hand.size())
	if discard_count == 0:
		return
	_pending_choice = PendingChoice.new(player, MatchState.Decision.EFFECT_DISCARD)
	_pending_choice.count = discard_count
	events.decision_required.emit(player.index, MatchState.Decision.EFFECT_DISCARD)


## Le joueur regarde les `count` cartes du dessus de son deck (moins s'il en reste moins), puis les
## remet dans l'ordre de son choix (DECK_ORDER). Avec `may_put_under`, il peut aussi mettre la carte
## regardée sous son deck (put_under_deck). Avec `rest_goes_under`, il n'en remet qu'une sur le dessus,
## les autres vont dessous (keeps_one_on_top).
func _ask_deck_order(
	player: PlayerState, count: int, may_put_under: bool = false, rest_goes_under: bool = false
) -> void:
	_assert_choice_can_be_asked()
	_refill_deck_if_empty(player)
	if player.deck.is_empty():
		return
	_pending_choice = PendingChoice.new(player, MatchState.Decision.DECK_ORDER)
	_pending_choice.may_put_under = may_put_under
	_pending_choice.rest_goes_under = rest_goes_under
	var first_looked: int = maxi(player.deck.size() - count, 0)
	for index: int in range(player.deck.size() - 1, first_looked - 1, -1):
		_pending_choice.cards.append(player.deck[index])
	events.deck_top_looked.emit(player.index, _pending_choice.cards.duplicate())
	events.decision_required.emit(player.index, MatchState.Decision.DECK_ORDER)


## Un choix n'est attendu qu'à la fin d'une capacité ou de l'effet d'un commandant, un seul à la fois :
## ce sont les seuls chemins qui attendent le choix avant d'ouvrir la fenêtre de réponse adverse. Un
## sort ou un effet déclenché qui en demanderait un devra d'abord apprendre à l'attendre.
func _assert_choice_can_be_asked() -> void:
	assert(_activation_in_progress, "seule une capacité ou un commandant peut demander un choix.")
	assert(_pending_choice == null, "un choix est déjà attendu.")


## `order` doit contenir chacune des cartes regardées, une seule fois.
func _why_order_invalid(looked: Array[CardInstance], order: Array[CardInstance]) -> String:
	if order.size() != looked.size():
		return "Remettez les %d cartes regardées, ni plus ni moins." % looked.size()
	for card: CardInstance in looked:
		if order.count(card) != 1:
			return "Remettez chacune des cartes regardées, une seule fois."
	return ""
