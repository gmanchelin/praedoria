class_name ActionCatalog
extends RefCounted
## Toutes les actions qu'un joueur peut faire maintenant, prêtes à être jouées (MatchAction). Les
## règles restent dans Match : le catalogue ne fait qu'essayer chaque carte, emplacement et cible avec
## ses requêtes (summon_places, attack_targets, valid_targets…). Un joueur dont le moteur n'attend
## rien n'a aucune action.


static func legal_actions(game: Match, player_index: int) -> Array[MatchAction]:
	var actions: Array[MatchAction] = []
	if game.state.is_over() or game.awaited_player() != player_index:
		return actions
	var player: PlayerState = game.state.players[player_index]
	match game.awaited_decision():
		MatchState.Decision.HAND_DISCARD:
			_add_discards(actions, player, MatchAction.Kind.DISCARD_FOR_HAND_LIMIT)
		MatchState.Decision.EFFECT_DISCARD:
			_add_discards(actions, player, MatchAction.Kind.DISCARD_FOR_EFFECT)
		MatchState.Decision.DECK_ORDER:
			_add_deck_orders(actions, game, player_index)
		MatchState.Decision.NEW_ATTACK_TARGET:
			for target: CardInstance in game.new_attack_targets(player_index):
				var action := MatchAction.new(MatchAction.Kind.CHOOSE_NEW_TARGET, player_index)
				action.target = target
				actions.append(action)
		MatchState.Decision.TERRAIN_TOKEN:
			for place: BoardPlace in game.terrain_token_places(player_index):
				var action := MatchAction.new(MatchAction.Kind.SUMMON_TERRAIN_TOKEN, player_index)
				action.place = place
				actions.append(action)
		_:
			_add_play_actions(actions, game, player)
	if game.can_pass(player_index):
		actions.append(MatchAction.new(MatchAction.Kind.PASS, player_index))
	return actions


static func _add_play_actions(actions: Array[MatchAction], game: Match, player: PlayerState) -> void:
	for card: CardInstance in player.hand:
		_add_summons(actions, game, player, card)
		_add_effect_actions(
			actions, game, player.index, MatchAction.Kind.CAST_SPELL, card,
			game.valid_targets(player.index, card), EffectRegistry.effect_of(card.data.id)
		)
	for card: CardInstance in player.discard:
		_add_summons_from_discard(actions, game, player, card)
	for entity: CardInstance in player.board.entities():
		_add_effect_actions(
			actions, game, player.index, MatchAction.Kind.ACTIVATE, entity,
			game.valid_ability_targets(player.index, entity), EffectRegistry.effect_of(entity.data.id)
		)
		_add_combat_actions(actions, game, player.index, entity)
	if player.has_commanders():
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			_add_commander_actions(actions, game, player, line)
	if game.can_swap_commanders(player.index):
		actions.append(MatchAction.new(MatchAction.Kind.SWAP_COMMANDERS, player.index))
	if game.can_end_phase(player.index):
		actions.append(MatchAction.new(MatchAction.Kind.END_PHASE, player.index))


## Une invocation sans Batramorphose, puis une par Têtard que la créature peut détruire pour elle :
## chaque entité du joueur est essayée, le moteur refuse celles qui ne conviennent pas.
static func _add_summons(actions: Array[MatchAction], game: Match, player: PlayerState, card: CardInstance) -> void:
	var tadpoles: Array = [null]
	tadpoles.append_array(player.board.entities())
	for tadpole: Variant in tadpoles:
		var sacrificed: CardInstance = tadpole as CardInstance
		for place: BoardPlace in game.summon_places(player.index, card, sacrificed):
			var action := MatchAction.new(MatchAction.Kind.SUMMON, player.index)
			action.card = card
			action.place = place
			action.tadpole = sacrificed
			actions.append(action)


static func _add_summons_from_discard(
	actions: Array[MatchAction], game: Match, player: PlayerState, card: CardInstance
) -> void:
	for tadpole: CardInstance in player.board.entities():
		for place: BoardPlace in game.discard_summon_places(player.index, card, tadpole):
			var action := MatchAction.new(MatchAction.Kind.SUMMON_FROM_DISCARD, player.index)
			action.card = card
			action.place = place
			action.tadpole = tadpole
			actions.append(action)


static func _add_combat_actions(
	actions: Array[MatchAction], game: Match, player_index: int, entity: CardInstance
) -> void:
	for target: CardInstance in game.attack_targets(player_index, entity):
		var attack := MatchAction.new(MatchAction.Kind.ATTACK, player_index)
		attack.card = entity
		attack.target = target
		actions.append(attack)
	for place: BoardPlace in game.line_change_places(player_index, entity):
		var move := MatchAction.new(MatchAction.Kind.CHANGE_LINE, player_index)
		move.card = entity
		move.place = place
		actions.append(move)


static func _add_commander_actions(
	actions: Array[MatchAction], game: Match, player: PlayerState, line: Board.Line
) -> void:
	var effect: CardEffect = EffectRegistry.commander_effect_of(player.commander_on(line).data.id, line)
	var before: int = actions.size()
	_add_effect_actions(
		actions, game, player.index, MatchAction.Kind.ACTIVATE_COMMANDER, null,
		game.valid_commander_targets(player.index, line), effect
	)
	for index: int in range(before, actions.size()):
		actions[index].commander_line = line


static func _add_effect_actions(
	actions: Array[MatchAction], game: Match, player_index: int, kind: MatchAction.Kind,
	card: CardInstance, all_targets: Array[EffectTargets], effect: CardEffect
) -> void:
	for targets: EffectTargets in all_targets:
		var action := MatchAction.new(kind, player_index)
		action.card = card
		action.targets = targets
		action.targets_places_owner = _places_owner(game, effect, player_index, targets)
		actions.append(action)


## GDD, forme des cibles (voir CardEffect.PlaceTarget) : des jetons vont sur le plateau du joueur, une
## créature déplacée reste sur celui de son propriétaire.
static func _places_owner(game: Match, effect: CardEffect, player_index: int, targets: EffectTargets) -> int:
	var shape: CardEffect = effect
	if not effect.modes().is_empty():
		shape = effect.modes()[targets.mode]
	if shape.place_target() == CardEffect.PlaceTarget.OTHER_LINE_OF_TARGET:
		return game.owner_index_of(targets.creature)
	return player_index


static func _add_discards(actions: Array[MatchAction], player: PlayerState, kind: MatchAction.Kind) -> void:
	for card: CardInstance in player.hand:
		var action := MatchAction.new(kind, player.index)
		action.card = card
		actions.append(action)


## Chaque ordre possible des cartes regardées (6 au plus, pour 3 cartes) ; et, quand l'effet le permet,
## mettre la carte regardée sous le deck (le lettré).
static func _add_deck_orders(actions: Array[MatchAction], game: Match, player_index: int) -> void:
	for order: Array[CardInstance] in _permutations(game.cards_to_put_back()):
		var action := MatchAction.new(MatchAction.Kind.PUT_BACK_ON_DECK, player_index)
		action.order = order
		actions.append(action)
	if game.can_put_under_deck():
		actions.append(MatchAction.new(MatchAction.Kind.PUT_UNDER_DECK, player_index))


static func _permutations(cards: Array[CardInstance]) -> Array[Array]:
	var result: Array[Array] = []
	if cards.size() <= 1:
		result.append(cards.duplicate())
		return result
	for index: int in cards.size():
		var rest: Array[CardInstance] = cards.duplicate()
		rest.remove_at(index)
		for tail: Array in _permutations(rest):
			var order: Array[CardInstance] = [cards[index]]
			order.append_array(tail)
			result.append(order)
	return result
