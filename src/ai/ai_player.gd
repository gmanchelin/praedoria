class_name AiPlayer
extends RefCounted
## L'IA adverse (T09). Elle joue par la même API que le joueur : elle prend les actions que le moteur
## permet (ActionCatalog), note chacune (voir AiWeights) et joue la meilleure. Finir la phase et
## passer valent 0 et sont notés en premier : à égalité, l'IA attend. Le choix est déterministe : à
## partie identique, même action.
##
## Sa stratégie, guidée par son objectif : jouer ce qu'elle peut payer, attaquer les cibles qu'elle
## peut tuer, briser la Paix adverse, se protéger des blessures si elle veut Contenir l'invasion. Elle
## ne voit que ce que voit un joueur (AiView) : jamais la main adverse.
##
## Dans une escarmouche (T43), les objectifs changent sa stratégie sans changer sa méthode. Les bandits
## (Détrousser) gardent dégagé sur leur ligne de front le voleur dont l'attaque vaut le moins, et
## frappent avec les autres ; Main Leste fait frapper puis voler la même créature. Le joueur (Mettre en
## fuite) cherche les morts, vise d'abord les voleurs possibles, et engage celui qu'il ne peut pas tuer
## quand cela retire le Butin du tour (voir AiView, « Escarmouche »).

var player_index: int


func _init(index: int) -> void:
	player_index = index


## L'action que l'IA joue maintenant, ou null si le moteur n'attend rien d'elle.
func choose_action(game: Match) -> MatchAction:
	var view := AiView.new(game, player_index)
	var best: MatchAction = null
	var best_score: float = -INF
	for action: MatchAction in _waiting_first(ActionCatalog.legal_actions(game, player_index)):
		var action_score: float = _score(view, action)
		if action_score > best_score:
			best = action
			best_score = action_score
	return best


## La note de cette action pour l'IA, maintenant.
func score_of(game: Match, action: MatchAction) -> float:
	return _score(AiView.new(game, player_index), action)


## Finir la phase et passer d'abord : une action ne les remplace que si elle vaut strictement plus.
static func _waiting_first(actions: Array[MatchAction]) -> Array[MatchAction]:
	var ordered: Array[MatchAction] = []
	for action: MatchAction in actions:
		if _is_waiting(action):
			ordered.append(action)
	for action: MatchAction in actions:
		if not _is_waiting(action):
			ordered.append(action)
	return ordered


static func _is_waiting(action: MatchAction) -> bool:
	return action.kind in [MatchAction.Kind.END_PHASE, MatchAction.Kind.PASS]


func _score(view: AiView, action: MatchAction) -> float:
	match action.kind:
		MatchAction.Kind.SUMMON, MatchAction.Kind.SUMMON_FROM_DISCARD:
			return _summon_score(view, action)
		MatchAction.Kind.CAST_SPELL:
			var spell: CardEffect = EffectRegistry.effect_of(action.card.data.id)
			return (
				AiEffects.score(view, spell, action.targets, action.card)
				- action.card.data.cost * AiWeights.SPELL_COST_WEIGHT
			)
		MatchAction.Kind.ACTIVATE:
			return _ability_score(view, action) - view.loot_given_up_by(action.card)
		MatchAction.Kind.ACTIVATE_COMMANDER:
			var effect: CardEffect = view.me.commander_on(action.commander_line).data.effect_on(action.commander_line)
			return AiEffects.score(view, effect, action.targets, null) - _swap_given_up(view, action.commander_line)
		MatchAction.Kind.SWAP_COMMANDERS:
			return AiEffects.swap_gain(view) - AiEffects.swap_margin(view)
		MatchAction.Kind.ATTACK:
			return (
				view.attack_score(action.card, action.target)
				- view.loot_given_up_by_attack(action.card, action.target)
			)
		MatchAction.Kind.CHOOSE_NEW_TARGET:
			return view.attack_score(view.game.pending_attacker(), action.target)
		MatchAction.Kind.CHANGE_LINE:
			return _line_change_score(view, action.card, action.place.line) - view.loot_given_up_by(action.card)
		MatchAction.Kind.SUMMON_TERRAIN_TOKEN:
			return _terrain_token_score(view, action.place.line)
		MatchAction.Kind.DISCARD_FOR_HAND_LIMIT, MatchAction.Kind.DISCARD_FOR_EFFECT:
			return -float(action.card.data.cost)
		MatchAction.Kind.PUT_BACK_ON_DECK:
			return _deck_order_score(view, action.order)
		MatchAction.Kind.PUT_UNDER_DECK:
			return AiWeights.UNKNOWN_CARD_VALUE
	return 0.0


## Activer ce commandant alors que l'autre est déjà engagé les engagerait tous les deux : ils ne
## pourraient plus échanger leur position en phase de combat (GDD, Commandants). Ce que l'IA y perd :
## l'échange, s'il valait d'être fait. C'est ce qui permet à Torita, Shogun Kaeru de passer en ligne
## arrière (T11).
static func _swap_given_up(view: AiView, line: Board.Line) -> float:
	var other_line: Board.Line = Board.Line.BACK if line == Board.Line.FRONT else Board.Line.FRONT
	if not view.me.commander_on(other_line).tapped:
		return 0.0
	return maxf(0.0, AiEffects.swap_gain(view) - AiEffects.swap_margin(view))


## Invoquer passe avant le reste, la carte la plus chère d'abord (une créature avant un artéfact), sur
## la ligne d'où elle attaque. Détruire un Têtard (Batramorphose, Axolotl Régénérant) coûte ce Têtard.
## Une créature qui n'attaquerait pas d'où elle arrive ne remplit pas le plateau (voir _fills_board_idle).
static func _summon_score(view: AiView, action: MatchAction) -> float:
	var data: CardData = action.card.data
	if _fills_board_idle(view, action):
		return AiWeights.IDLE_LAST_SLOT
	if _is_one_thief_too_many(view, action):
		return AiWeights.KEPT_IN_HAND
	var value: float = AiWeights.SUMMON_BASE + data.cost
	if view.wants_loot() and data.is_creature():
		value = AiWeights.SUMMON_BASE + data.defense * AiWeights.THIEF_DEFENSE_WEIGHT + data.hp
	if data.is_creature():
		value += AiWeights.CREATURE_SUMMON_BONUS
	if view.counts_any_kill() and data.traits.has(CardIds.TOXIC_SKIN_TRAIT):
		value += AiWeights.TOXIC_SUMMON_BONUS
	if action.place.line == _preferred_line(data):
		value += AiWeights.PREFERRED_LINE_BONUS
	if action.tadpole != null:
		value -= AiWeights.TADPOLE_VALUE
	return value


## Une créature de portée 1 invoquée en ligne arrière n'y atteint aucune ligne adverse (GDD, Portée et
## lignes) : sans bonus de portée (Nid de Guet), elle n'attaque pas tant qu'elle ne passe pas devant. Si
## elle y prend le dernier emplacement libre, le plateau est plein : plus aucune carte de la main ne
## s'invoque tant que rien ne meurt. Elle attend alors en main qu'une place se libère devant. C'est la
## boucle de la graine 5291 (T34) : deux Axolotls en ligne arrière, et pendant 170 tours plus de
## place pour une Rainette, un Archer ou un Troubadour, qui auraient tiré de loin. Un Têtard détruit
## pour payer l'invocation libère son emplacement. La règle est étroite par choix : elle vaut aussi
## pour le Hoplite et la Guérisseuse, qui servent de derrière, et pas pour la Grappe d'Œufs, qui ne
## sert plus sur un plateau plein. Les variantes mesurées : docs/propositions/T34_cartes.md, « Le
## match nul de la graine 5291 ».
## T43 : le joueur d'une escarmouche (Déroute) garde toujours en main une telle créature : derrière,
## elle ne tue rien et prend la place d'une carte qui tirerait de loin (mesuré sur 1 000 parties par
## scénario : +1,6 et +0,9 point de victoires).
static func _fills_board_idle(view: AiView, action: MatchAction) -> bool:
	if action.place.line != Board.Line.BACK or _preferred_line(action.card.data) != Board.Line.FRONT:
		return false
	if view.counts_any_kill():
		return true
	var free_after: int = view.me.board.free_slot_count() - 1
	if action.tadpole != null:
		free_after += 1
	return free_after <= 0


## T43 : les bandits n'exposent que peu de créatures à la fois (AiWeights.BANDITS_EXPOSED). Chaque
## créature de plus en jeu est une Déroute de plus à prendre pour le joueur, et un seul voleur suffit
## pour un Butin : les autres attendent en main que l'une meure. Seules comptent les créatures qui
## voleront (AiView.my_thieves_to_come) : pas celle que le joueur a engagée pour ce tour (Brume du
## Marais, Troubadour), ni celles qu'elle retient en ligne arrière ; il en faut alors une autre, devant.
## Sans cela, un Troubadour par voleur arrête l'horloge pour toujours (graine 66 de l'attaque des
## bandits : 58 tours ; graine 710 de l'embuscade : un Blaireau engagé à chaque tour devant deux
## Fouines qui attendaient derrière lui).
static func _is_one_thief_too_many(view: AiView, action: MatchAction) -> bool:
	if not view.wants_loot() or not action.card.data.is_creature():
		return false
	if action.place.line == Board.Line.BACK and view.my_front_is_held():
		return true
	return view.my_thieves_to_come().size() >= AiWeights.BANDITS_EXPOSED


## Une créature de portée 1 attaque depuis la ligne de front ; les autres, et les artéfacts, depuis la
## ligne arrière.
static func _preferred_line(data: CardData) -> Board.Line:
	if data.is_creature() and data.attack_range <= RulesConfig.MIN_ATTACK_RANGE:
		return Board.Line.FRONT
	return Board.Line.BACK


## La capacité vaut son effet, moins les PV payés (et la créature, si elle en meurt), moins l'attaque
## que la créature, engagée, ne fera pas ce tour.
static func _ability_score(view: AiView, action: MatchAction) -> float:
	var source: CardInstance = action.card
	var effect: CardEffect = EffectRegistry.effect_of(source.data.id)
	var value: float = AiEffects.score(view, effect, action.targets, source)
	var hp_cost: int = effect.activation_hp_cost()
	value -= hp_cost * AiWeights.HP_COST_VALUE
	if hp_cost > 0 and hp_cost >= view.game.remaining_hp_of(source):
		value -= view.value_of(source)
	if source.data.is_creature():
		value -= view.best_attack_score(source, view.me.board.line_of(source))
	return value


## Le Têtard du terrain (T34) : seule l'IA qui veut Contenir l'invasion le prend. Pour l'envahisseur,
## c'est une créature inutile (GDD, Terrain) : elle encombre sa ligne arrière, où ses créatures de
## portée 2 ne peuvent plus s'invoquer, et ses parties ne finissent plus.
static func _terrain_token_score(view: AiView, line: Board.Line) -> float:
	if not view.avoids_wounds():
		return -AiWeights.TADPOLE_VALUE
	return AiEffects.token_value(view.me.board.free_slot_count() - 1, line)


## Avec Vol, changer de ligne puis attaquer : ce que gagne la meilleure attaque (Piqué compris). Sans
## Vol, la créature s'engage : elle ne change de ligne que si elle n'a aucune attaque d'ici, et en
## aurait depuis l'autre ligne.
static func _line_change_score(view: AiView, creature: CardInstance, new_line: Board.Line) -> float:
	var current: float = view.best_attack_score(creature, view.me.board.line_of(creature))
	if view.game.has_trait(creature, CardIds.FLYING_TRAIT):
		return view.best_attack_score(creature, new_line, view.dive_bonus_after_move(creature)) - current
	if current <= 0.0 and view.best_attack_score(creature, new_line) > 0.0:
		return AiWeights.REPOSITION_VALUE
	return 0.0


## Bubos, Grand-Duc Stratège : les cartes que l'IA pourra payer au prochain tour sur le dessus, la plus
## chère d'abord. order[0] est piochée la première.
static func _deck_order_score(view: AiView, order: Array[CardInstance]) -> float:
	if view.game.keeps_one_on_top():
		# Œil vif (T49) : seule order[0] revient sur le dessus, les autres vont sous le deck.
		return _desirability(view, order[0].data)
	var value: float = 0.0
	for index: int in order.size():
		value += (order.size() - index) * _desirability(view, order[index].data)
	return value


static func _desirability(view: AiView, data: CardData) -> float:
	if data.cost <= view.next_turn_resources():
		return data.cost + 1.0
	return AiWeights.FILTER_VALUE
