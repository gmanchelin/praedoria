class_name ActionKeys
extends RefCounted
## Les éléments de l'écran sur lesquels on clique pour faire une action : une carte (en main, en jeu,
## en défausse), un emplacement libre, un commandant, ou un bouton. Chaque élément a une clé ; une
## action est la suite des clés à cliquer, celle qui agit d'abord (voir ActionPicker).
##
## Un emplacement occupé se clique par sa carte : l'emplacement du Têtard détruit par Batramorphose,
## où la créature peut prendre sa place, se désigne donc en cliquant le Têtard.

const END_PHASE_BUTTON: String = "button:end_phase"
const PASS_BUTTON: String = "button:pass"
const SWAP_BUTTON: String = "button:swap_commanders"


static func card(instance: CardInstance) -> String:
	return "card:%d" % instance.get_instance_id()


static func place(player_index: int, line: Board.Line, slot: int) -> String:
	return "place:%d:%d:%d" % [player_index, line, slot]


static func commander(player_index: int, line: Board.Line) -> String:
	return "commander:%d:%d" % [player_index, line]


## Les clés à cliquer pour cette action, dans l'ordre, chacune une fois : une capacité qui vise
## l'entité qui l'active se joue en recliquant cette entité. Vide pour une action qui ne se choisit
## que dans la liste (l'ordre des cartes remises sur le deck).
static func of(action: MatchAction, game: Match) -> Array[String]:
	var keys: Array[String] = []
	var player: int = action.player_index
	match action.kind:
		MatchAction.Kind.SUMMON, MatchAction.Kind.SUMMON_FROM_DISCARD:
			keys.append(card(action.card))
			if action.tadpole != null:
				keys.append(card(action.tadpole))
			_append_place(keys, game, player, action.place)
		MatchAction.Kind.CAST_SPELL, MatchAction.Kind.ACTIVATE:
			keys.append(card(action.card))
			_append_targets(keys, game, action)
		MatchAction.Kind.ACTIVATE_COMMANDER:
			keys.append(commander(player, action.commander_line))
			_append_targets(keys, game, action)
		MatchAction.Kind.ATTACK:
			keys.append_array([card(action.card), card(action.target)])
		MatchAction.Kind.CHANGE_LINE:
			keys.append(card(action.card))
			_append_place(keys, game, player, action.place)
		MatchAction.Kind.CHOOSE_NEW_TARGET:
			keys.append(card(action.target))
		MatchAction.Kind.SUMMON_TERRAIN_TOKEN:
			_append_place(keys, game, player, action.place)
		MatchAction.Kind.DISCARD_FOR_HAND_LIMIT, MatchAction.Kind.DISCARD_FOR_EFFECT:
			keys.append(card(action.card))
		MatchAction.Kind.SWAP_COMMANDERS:
			keys.append(SWAP_BUTTON)
		MatchAction.Kind.END_PHASE:
			keys.append(END_PHASE_BUTTON)
		MatchAction.Kind.PASS:
			keys.append(PASS_BUTTON)
	var unique: Array[String] = []
	for key: String in keys:
		if not unique.has(key):
			unique.append(key)
	return unique


static func _append_targets(keys: Array[String], game: Match, action: MatchAction) -> void:
	if action.targets.creature != null:
		keys.append(card(action.targets.creature))
	for target_place: BoardPlace in action.targets.places:
		_append_place(keys, game, action.targets_places_owner, target_place)


## Un emplacement libre se clique ; un emplacement occupé, par la carte qui l'occupe, déjà dans les
## clés de l'action.
static func _append_place(keys: Array[String], game: Match, player_index: int, target_place: BoardPlace) -> void:
	var board: Board = game.state.players[player_index].board
	if board.entity_at(target_place.line, target_place.slot) == null:
		keys.append(place(player_index, target_place.line, target_place.slot))
