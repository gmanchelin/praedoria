class_name BoardHalf
extends CenterContainer
## Une moitié du plateau (GDD, Plateau), celle d'un joueur : sur chaque ligne, le commandant à gauche,
## les trois emplacements, puis le deck (ligne arrière) ou la défausse (ligne de front) à droite.
##
## Elle affiche le plateau du joueur tel que le moteur le donne, sans aucune règle. Un clic sur l'un de
## ses éléments remonte à l'écran (view_clicked), qui décide quoi en faire.

## Un élément de cette moitié est cliqué : un emplacement, un commandant, le deck ou la défausse.
signal view_clicked(view: CardView)

var _glossary: CardGlossary
## Les emplacements, par « ligne:emplacement ».
var _slot_views: Dictionary[String, CardView] = {}
## Les commandants, par ligne.
var _commander_views: Dictionary[Board.Line, CardView] = {}
var _deck_view: CardView
var _discard_view: CardView
## Les éléments qui ont une clé, à mettre en surbrillance après chaque clic.
var _keyed_views: Array[CardView] = []


## `lines` : les deux lignes, de haut en bas à l'écran. `glossary` donne le texte des infobulles.
func _init(lines: Array[Board.Line], glossary: CardGlossary) -> void:
	_glossary = glossary
	var grid := GridContainer.new()
	grid.columns = RulesConfig.SLOTS_PER_LINE + 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	add_child(grid)
	for line: Board.Line in lines:
		_commander_views[line] = _board_view(grid)
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			_slot_views[_slot_id(line, slot)] = _board_view(grid)
		var pile: CardView = _board_view(grid)
		if line == Board.Line.BACK:
			_deck_view = pile
		else:
			_discard_view = pile


## Les entités, les commandants, le deck et la défausse de ce joueur.
func show_player(game: Match, player: PlayerState) -> void:
	_keyed_views.clear()
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			var view: CardView = _slot_views[_slot_id(line, slot)]
			var entity: CardInstance = player.board.entity_at(line, slot)
			if entity != null:
				view.show_card(game, entity, player.index, true)
				view.key = ActionKeys.card(entity)
			else:
				view.show_empty(ActionLabels.place_name(BoardPlace.new(line, slot)))
				view.key = ActionKeys.place(player.index, line, slot)
			_keyed_views.append(view)
		var commander_view: CardView = _commander_views[line]
		if player.has_commanders():
			commander_view.show_commander(player.commander_on(line), line, player.index)
			commander_view.key = ActionKeys.commander(player.index, line)
			_keyed_views.append(commander_view)
		else:
			commander_view.show_empty("Pas de commandant")
			commander_view.key = ""
	_deck_view.show_pile("Deck", player.deck, player.index, false)
	_discard_view.show_pile("Défausse", player.discard, player.index, true)


## La vue de cet emplacement.
func slot_view(line: Board.Line, slot: int) -> CardView:
	return _slot_views[_slot_id(line, slot)]


## La pile de la défausse : un clic l'ouvre en grand.
func discard_view() -> CardView:
	return _discard_view


## Les emplacements et les commandants qui ont une clé, tels que les a montrés le dernier show_player.
func keyed_views() -> Array[CardView]:
	return _keyed_views.duplicate()


func _board_view(grid: GridContainer) -> CardView:
	var view := CardView.new(_glossary)
	view.clicked.connect(view_clicked.emit)
	grid.add_child(view)
	return view


static func _slot_id(line: Board.Line, slot: int) -> String:
	return "%d:%d" % [line, slot]
