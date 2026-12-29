class_name TargetRules
extends RefCounted
## Les règles de ciblage communes à tous les effets, d'après la forme de cibles que chacun déclare
## (CardEffect.creature_target, place_target). Elles disent pourquoi des cibles sont refusées, et
## énumèrent toutes les cibles valides (pour savoir si un sort est jouable, et pour l'IA).


static func why_invalid(game: Match, effect: CardEffect, context: EffectContext) -> String:
	var modes: Array[CardEffect] = effect.modes()
	if not modes.is_empty():
		if context.targets.mode < 0 or context.targets.mode >= modes.size():
			return "Choisissez l'un des effets proposés."
		return why_invalid(game, modes[context.targets.mode], context)
	var why_not: String = _why_creature_invalid(game, effect, context)
	if why_not == "":
		why_not = _why_places_invalid(game, effect, context)
	if why_not == "":
		why_not = effect.why_targets_rejected(context)
	return why_not


## Toutes les cibles valides de l'effet, pour ce joueur et cette carte (null pour un commandant).
## Pour un effet à choix, celles de chacun de ses effets, avec leur index (EffectTargets.mode).
static func valid_targets(
	game: Match, effect: CardEffect, controller: PlayerState, source: CardInstance
) -> Array[EffectTargets]:
	var result: Array[EffectTargets] = []
	var modes: Array[CardEffect] = effect.modes()
	for index: int in modes.size():
		for targets: EffectTargets in valid_targets(game, modes[index], controller, source):
			result.append(targets.in_mode(index))
	if not modes.is_empty():
		return result
	for creature: CardInstance in _creature_options(game, effect, controller):
		for places: Array in _place_options(game, effect, controller, creature):
			var targets := EffectTargets.new()
			targets.creature = creature
			targets.places.assign(places)
			if why_invalid(game, effect, EffectContext.new(game, controller, source, targets)) == "":
				result.append(targets)
	return result


static func _why_creature_invalid(game: Match, effect: CardEffect, context: EffectContext) -> String:
	var target: CardInstance = context.targets.creature
	var scope: CardEffect.CreatureTarget = effect.creature_target()
	if scope == CardEffect.CreatureTarget.NONE:
		return "" if target == null else "Cet effet ne cible pas de créature."
	if target == null:
		return "Choisissez une créature à cibler."
	var owner_index: int = game.owner_index_of(target)
	if owner_index == -1:
		return "Cette cible n'est pas en jeu."
	if not target.data.is_creature():
		return "Ciblez une créature, pas un artéfact."
	if scope == CardEffect.CreatureTarget.OWN and owner_index != context.controller.index:
		return "Ciblez l'une de vos créatures."
	if scope == CardEffect.CreatureTarget.ENEMY and owner_index == context.controller.index:
		return "Ciblez une créature adverse."
	# GDD, Types de cartes : un sort qui porte une race ou une allégeance ne cible qu'une créature de
	# cette race ou de cette allégeance (nom exact). L'effet d'un commandant n'a pas de carte source.
	if context.source == null:
		return ""
	var source_data: CardData = context.source.data
	if source_data.is_spell():
		if source_data.race != "" and not target.data.is_of_race(source_data.race):
			return "Ce sort ne cible qu'une créature de race %s." % source_data.race
		if source_data.allegiance != "" and not target.data.is_of_allegiance(source_data.allegiance):
			return "Ce sort ne cible qu'une créature de l'allégeance %s." % source_data.allegiance
	return ""


static func _why_places_invalid(game: Match, effect: CardEffect, context: EffectContext) -> String:
	var places: Array[BoardPlace] = context.targets.places
	match effect.place_target():
		CardEffect.PlaceTarget.FREE_SLOTS_FOR_TOKENS:
			return _why_token_places_invalid(context.controller.board, places, effect.place_count())
		CardEffect.PlaceTarget.OTHER_LINE_OF_TARGET:
			return _why_destination_invalid(game, context.targets.creature, places)
	return "" if places.is_empty() else "Cet effet ne demande pas d'emplacement."


## Des jetons à créer : il faut un emplacement libre pour chacun (GDD, Types de cartes). Ils se posent
## ligne de front d'abord, si bien qu'un jeton posé devant permet d'en poser un autre derrière.
static func _why_token_places_invalid(board: Board, places: Array[BoardPlace], count: int) -> String:
	if board.free_slot_count() < count:
		return "Il faut %d emplacement(s) libre(s) sur votre plateau." % count
	if places.size() != count:
		return "Choisissez %d emplacement(s)." % count
	var why_not: String = _why_places_malformed(places)
	if why_not != "":
		return why_not
	var has_front_creature: bool = board.has_creature_in(Board.Line.FRONT)
	for place: BoardPlace in front_first(places):
		if not board.is_free(place.line, place.slot):
			return "Cet emplacement est occupé."
		if place.line == Board.Line.BACK and not has_front_creature:
			return "Il faut au moins une créature en ligne de front pour invoquer en ligne arrière."
		if place.line == Board.Line.FRONT:
			has_front_creature = true
	return ""


## Une créature que l'effet déplace : elle va sur un emplacement libre de son autre ligne.
static func _why_destination_invalid(
	game: Match, creature: CardInstance, places: Array[BoardPlace]
) -> String:
	if places.size() != 1:
		return "Choisissez l'emplacement où va la créature."
	var why_not: String = _why_places_malformed(places)
	if why_not != "":
		return why_not
	var board: Board = game.state.players[game.owner_index_of(creature)].board
	var other_line: Board.Line = Board.other_line(board.line_of(creature))
	if board.is_full(other_line):
		return "L'autre ligne de cette créature est pleine."
	if places[0].line != other_line:
		return "La créature doit aller dans son autre ligne."
	if not board.is_free(places[0].line, places[0].slot):
		return "Cet emplacement est occupé."
	return ""


static func _why_places_malformed(places: Array[BoardPlace]) -> String:
	for index: int in places.size():
		if places[index] == null:
			return "Choisissez un emplacement."
		if not Board.is_valid_slot(places[index].slot):
			return "Cet emplacement n'existe pas."
		for previous: int in index:
			if places[previous].equals(places[index]):
				return "Choisissez des emplacements différents."
	return ""


## Les emplacements, ligne de front d'abord : c'est l'ordre dans lequel les jetons se posent.
static func front_first(places: Array[BoardPlace]) -> Array[BoardPlace]:
	var sorted: Array[BoardPlace] = places.duplicate()
	sorted.sort_custom(
		func(a: BoardPlace, b: BoardPlace) -> bool:
			return a.line == Board.Line.FRONT and b.line == Board.Line.BACK
	)
	return sorted


static func _creature_options(
	game: Match, effect: CardEffect, controller: PlayerState
) -> Array[CardInstance]:
	var scope: CardEffect.CreatureTarget = effect.creature_target()
	var options: Array[CardInstance] = []
	if scope == CardEffect.CreatureTarget.NONE:
		options.append(null)
		return options
	for player: PlayerState in game.state.players:
		var is_own: bool = player == controller
		if (
			scope == CardEffect.CreatureTarget.ANY
			or (scope == CardEffect.CreatureTarget.OWN and is_own)
			or (scope == CardEffect.CreatureTarget.ENEMY and not is_own)
		):
			options.append_array(player.board.entities())
	return options


## Les listes d'emplacements à essayer pour cette créature (ou sans créature).
static func _place_options(
	game: Match, effect: CardEffect, controller: PlayerState, creature: CardInstance
) -> Array[Array]:
	var options: Array[Array] = []
	match effect.place_target():
		CardEffect.PlaceTarget.NONE:
			options.append([])
		CardEffect.PlaceTarget.FREE_SLOTS_FOR_TOKENS:
			options = _combinations(_all_places(controller.board), effect.place_count(), 0)
		CardEffect.PlaceTarget.OTHER_LINE_OF_TARGET:
			var owner_index: int = game.owner_index_of(creature) if creature != null else -1
			if owner_index != -1:
				var board: Board = game.state.players[owner_index].board
				var other_line: Board.Line = Board.other_line(board.line_of(creature))
				for slot: int in RulesConfig.SLOTS_PER_LINE:
					options.append([BoardPlace.new(other_line, slot)])
	return options


static func _all_places(board: Board) -> Array[BoardPlace]:
	var places: Array[BoardPlace] = []
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			if board.is_free(line, slot):
				places.append(BoardPlace.new(line, slot))
	return places


static func _combinations(items: Array[BoardPlace], count: int, start: int) -> Array[Array]:
	var result: Array[Array] = []
	if count == 0:
		result.append([])
		return result
	for index: int in range(start, items.size()):
		for rest: Array in _combinations(items, count - 1, index + 1):
			result.append([items[index]] + rest)
	return result
