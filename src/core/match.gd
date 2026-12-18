class_name Match
extends RefCounted
## Le moteur d'un match. C'est l'API unique par laquelle agissent le joueur (via l'UI) et l'IA
## (CLAUDE.md, règle 2) : chaque action renvoie un ActionResult, et chaque changement d'état est
## annoncé par un événement de `events`.
##
## Déroulement d'un tour (GDD) : pioche → phase principale → phase de combat → fin de tour.
## La pioche et la fin de tour se déroulent d'elles-mêmes ; le joueur actif clôt sa phase principale
## et sa phase de combat avec end_phase().

var state: MatchState = MatchState.new()
var events: MatchEvents = MatchEvents.new()
var _rng: MatchRng
## Les jetons que les effets peuvent créer, par id.
var _tokens: Dictionary[String, CardData] = {}
## Les races, par nom exact, avec les traits qu'elles donnent à leurs créatures.
var _races: Dictionary[String, RaceData] = {}


func _init(setup: MatchSetup) -> void:
	assert(setup.decks.size() == RulesConfig.PLAYER_COUNT, "un match se joue avec un deck par joueur.")
	assert(setup.first_player_index >= 0 and setup.first_player_index < RulesConfig.PLAYER_COUNT)
	_rng = MatchRng.new(setup.seed_value)
	for token: CardData in setup.tokens:
		_tokens[token.id] = token
	for race: RaceData in setup.races:
		assert(not _races.has(race.race_name), "race « %s » décrite deux fois." % race.race_name)
		_races[race.race_name] = race
	for player_index: int in setup.decks.size():
		state.players.append(PlayerState.new(player_index, setup.decks[player_index]))
	state.active_player_index = setup.first_player_index
	_assert_every_race_is_described(setup)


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


## Cartes que le joueur actif doit encore défausser en fin de tour pour revenir à 8 en main. Tant
## qu'il en reste, le tour attend ses choix. Le compte suit la main : si elle change pendant
## l'attente, il change aussi.
func pending_hand_discards() -> int:
	if state.phase != MatchState.Phase.END or state.is_over():
		return 0
	return maxi(state.active_player().hand.size() - RulesConfig.MAX_HAND_SIZE, 0)


## Le joueur actif termine sa phase principale (place au combat) ou sa phase de combat (place à la
## fin de tour).
func end_phase(player_index: int) -> ActionResult:
	var why_not: String = _why_player_cannot_act(player_index)
	if why_not != "":
		return ActionResult.refused(why_not)
	if pending_hand_discards() > 0:
		return ActionResult.refused(
			"Défaussez d'abord jusqu'à n'avoir que %d cartes en main." % RulesConfig.MAX_HAND_SIZE
		)
	if state.phase == MatchState.Phase.MAIN:
		_enter_phase(MatchState.Phase.COMBAT)
	else:
		_enter_end_phase()
	return ActionResult.accepted()


## En fin de tour, le joueur actif qui a plus de 8 cartes en main défausse celles de son choix, une
## par une. Dès qu'il revient à 8, le tour passe à l'adversaire.
func discard_for_hand_limit(player_index: int, card: CardInstance) -> ActionResult:
	var why_not: String = _why_player_cannot_act(player_index)
	if why_not != "":
		return ActionResult.refused(why_not)
	if pending_hand_discards() == 0:
		return ActionResult.refused("Vous n'avez aucune carte à défausser.")
	var player: PlayerState = state.active_player()
	if not player.hand.has(card):
		return ActionResult.refused("Cette carte n'est pas dans votre main.")
	player.hand.erase(card)
	player.discard.append(card)
	events.card_discarded.emit(player.index, card)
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
	var why_not: String = _why_player_cannot_act(player_index)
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
	player.board.place(card, line, slot)
	events.entity_summoned.emit(player.index, card, line, slot)
	_advance_empty_front_lines()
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
	var token := CardInstance.new(_tokens[token_id])
	token.is_token = true
	var why_not: String = _why_entity_cannot_go_there(player.board, token.data, line, slot)
	if why_not != "":
		return ActionResult.refused(why_not)
	player.board.place(token, line, slot)
	events.token_created.emit(player_index, token, line, slot)
	return ActionResult.accepted()


## En phase de combat, une créature du joueur actif attaque une entité adverse à sa portée, et
## s'engage. La cible perd Attaque − Défense PV. Si elle survit et a Contre-attaque, elle riposte avec
## le même calcul, même engagée et quelle que soit la portée (GDD, Combat). Les morts vont en défausse,
## puis, l'attaque terminée, une ligne de front vidée laisse avancer la ligne arrière.
func attack(player_index: int, attacker: CardInstance, target: CardInstance) -> ActionResult:
	var why_not: String = _why_player_cannot_act(player_index)
	if why_not == "":
		why_not = _why_creature_cannot_attack(state.active_player(), attacker, target)
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = state.active_player()
	var opponent: PlayerState = state.opponent_of(player.index)
	attacker.has_attacked = true
	_tap(player, attacker)
	events.attack_declared.emit(player.index, attacker, target)
	_deal_combat_damage(opponent, target, attacker, MatchEvents.DamageKind.ATTACK)
	if _is_alive(target) and has_trait(target, CardIds.COUNTER_ATTACK_TRAIT):
		_deal_combat_damage(player, attacker, target, MatchEvents.DamageKind.RIPOSTE)
	_destroy_if_dead(opponent, target)
	_destroy_if_dead(player, attacker)
	events.attack_ended.emit(player.index, attacker, target)
	_advance_empty_front_lines()
	return ActionResult.accepted()


## En phase de combat, une créature du joueur actif change de ligne : elle va sur l'emplacement libre
## de son choix dans l'autre ligne, et s'engage. Impossible si cette ligne est pleine, ou si c'est la
## dernière créature de la ligne de front. Sans Vol, elle n'attaque pas ce tour-là (GDD, Portée et
## lignes).
func change_line(player_index: int, creature: CardInstance, slot: int) -> ActionResult:
	var why_not: String = _why_player_cannot_act(player_index)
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
	_advance_empty_front_lines()
	return ActionResult.accepted()


## Caractéristiques d'une entité en jeu. Les bonus (terrain, effets) s'y ajouteront ; l'Attaque et la
## Défense ne descendent jamais sous 0 (GDD, Combat).
func attack_of(entity: CardInstance) -> int:
	return maxi(entity.data.attack, 0)


func defense_of(entity: CardInstance) -> int:
	return maxi(entity.data.defense, 0)


func range_of(entity: CardInstance) -> int:
	return entity.data.attack_range


func remaining_hp_of(entity: CardInstance) -> int:
	return entity.data.hp - entity.damage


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


func _deal_combat_damage(
	target_owner: PlayerState, target: CardInstance, source: CardInstance, kind: MatchEvents.DamageKind
) -> void:
	var amount: int = CombatRules.damage(attack_of(source), defense_of(target))
	if amount == 0:
		return
	target.damage += amount
	events.damage_dealt.emit(target_owner.index, target, amount, source, kind)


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


## L'entité quitte le plateau : une carte va en défausse, un jeton disparaît (GDD, Vocabulaire).
func _destroy_entity(player: PlayerState, entity: CardInstance, cause: MatchEvents.DestructionCause) -> void:
	player.board.remove(entity)
	entity.leave_play()
	if not entity.is_token:
		player.discard.append(entity)
	events.entity_destroyed.emit(player.index, entity, cause)


## GDD, Engagement : les cartes se dégagent au début du tour de leur propriétaire, et oublient leurs
## actions de combat du tour précédent (même celles qu'un effet empêche de se dégager).
func _untap_entities(player: PlayerState) -> void:
	for entity: CardInstance in player.board.entities():
		entity.reset_combat_actions()
		if entity.tapped:
			entity.untap()
			events.entity_untapped.emit(player.index, entity)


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


func _why_player_cannot_act(player_index: int) -> String:
	if state.phase == MatchState.Phase.NOT_STARTED:
		return "Le match n'a pas encore commencé."
	if state.is_over():
		return "Le match est terminé."
	if player_index != state.active_player_index:
		return "Ce n'est pas votre tour."
	return ""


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
	_refill_resources(player)
	_enter_phase(MatchState.Phase.DRAW)
	_draw_card(player)
	_enter_phase(MatchState.Phase.MAIN)


## GDD : on gagne 1 point de ressource par tour, jusqu'à 10 ; les points se rechargent au début du
## tour du joueur.
func _refill_resources(player: PlayerState) -> void:
	player.max_resources = mini(player.max_resources + 1, RulesConfig.MAX_RESOURCES)
	player.resources = player.max_resources
	events.resources_changed.emit(player.index, player.resources, player.max_resources)


## GDD : deck vide au moment de piocher, la défausse est remélangée pour former un nouveau deck ;
## deck et défausse vides, on ne pioche pas, sans autre pénalité.
func _draw_card(player: PlayerState) -> void:
	if player.deck.is_empty():
		if player.discard.is_empty():
			return
		_reshuffle_discard_into_deck(player)
	var card: CardInstance = player.deck.pop_back()
	player.hand.append(card)
	events.card_drawn.emit(player.index, card)


func _reshuffle_discard_into_deck(player: PlayerState) -> void:
	player.deck.assign(player.discard)
	player.discard.clear()
	_rng.shuffle(player.deck)
	events.deck_reshuffled.emit(player.index)


func _enter_phase(phase: MatchState.Phase) -> void:
	state.phase = phase
	events.phase_changed.emit(state.active_player_index, phase)


## Fin de tour : les effets de fin de tour (poison…) viendront avec leurs tickets. Ensuite, au-delà
## de 8 cartes en main, le joueur actif défausse jusqu'à 8 : le tour attend ses choix.
func _enter_end_phase() -> void:
	_enter_phase(MatchState.Phase.END)
	var discard_count: int = pending_hand_discards()
	if discard_count > 0:
		events.hand_limit_discard_required.emit(state.active_player_index, discard_count)
		return
	_pass_turn()


func _pass_turn() -> void:
	events.turn_ended.emit(state.active_player_index, state.turn_number)
	state.active_player_index = (state.active_player_index + 1) % RulesConfig.PLAYER_COUNT
	_start_turn()


func _end_match(outcome: MatchState.Outcome, winner_index: int) -> void:
	state.outcome = outcome
	state.winner_index = winner_index
	events.match_ended.emit(outcome, winner_index)
