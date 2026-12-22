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
			return _summon_score(action)
		MatchAction.Kind.CAST_SPELL:
			var spell: CardEffect = EffectRegistry.effect_of(action.card.data.id)
			return (
				AiEffects.score(view, spell, action.targets, action.card)
				- action.card.data.cost * AiWeights.SPELL_COST_WEIGHT
			)
		MatchAction.Kind.ACTIVATE:
			return _ability_score(view, action)
		MatchAction.Kind.ACTIVATE_COMMANDER:
			var commander_id: String = view.me.commander_on(action.commander_line).data.id
			var effect: CardEffect = EffectRegistry.commander_effect_of(commander_id, action.commander_line)
			return AiEffects.score(view, effect, action.targets, null) - _swap_given_up(view, action.commander_line)
		MatchAction.Kind.SWAP_COMMANDERS:
			return AiEffects.swap_gain(view) - AiWeights.SWAP_MARGIN
		MatchAction.Kind.ATTACK:
			return view.attack_score(action.card, action.target)
		MatchAction.Kind.CHOOSE_NEW_TARGET:
			return view.attack_score(view.game.pending_attacker(), action.target)
		MatchAction.Kind.CHANGE_LINE:
			return _line_change_score(view, action.card, action.place.line)
		MatchAction.Kind.SUMMON_TERRAIN_TOKEN:
			return _terrain_token_score(view, action.place.line)
		MatchAction.Kind.DISCARD_FOR_HAND_LIMIT, MatchAction.Kind.DISCARD_FOR_EFFECT:
			return -float(action.card.data.cost)
		MatchAction.Kind.PUT_BACK_ON_DECK:
			return _deck_order_score(view, action.order)
	return 0.0


## Activer ce commandant alors que l'autre est déjà engagé les engagerait tous les deux : ils ne
## pourraient plus échanger leur position en phase de combat (GDD, Commandants). Ce que l'IA y perd :
## l'échange, s'il valait d'être fait. C'est ce qui permet à Torita, Shogun Kaeru de passer en ligne
## arrière (T11).
static func _swap_given_up(view: AiView, line: Board.Line) -> float:
	var other_line: Board.Line = Board.Line.BACK if line == Board.Line.FRONT else Board.Line.FRONT
	if not view.me.commander_on(other_line).tapped:
		return 0.0
	return maxf(0.0, AiEffects.swap_gain(view) - AiWeights.SWAP_MARGIN)


## Invoquer passe avant le reste, la carte la plus chère d'abord (une créature avant un artéfact), sur
## la ligne d'où elle attaque. Détruire un Têtard (Batramorphose, Axolotl Régénérant) coûte ce Têtard.
static func _summon_score(action: MatchAction) -> float:
	var data: CardData = action.card.data
	var value: float = AiWeights.SUMMON_BASE + data.cost
	if data.is_creature():
		value += AiWeights.CREATURE_SUMMON_BONUS
	if action.place.line == _preferred_line(data):
		value += AiWeights.PREFERRED_LINE_BONUS
	if action.tadpole != null:
		value -= AiWeights.TADPOLE_VALUE
	return value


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
	var value: float = 0.0
	for index: int in order.size():
		value += (order.size() - index) * _desirability(view, order[index].data)
	return value


static func _desirability(view: AiView, data: CardData) -> float:
	if data.cost <= view.next_turn_resources():
		return data.cost + 1.0
	return AiWeights.FILTER_VALUE
