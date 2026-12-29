class_name BoardHalf
extends Control
## Une moitié du plateau (GDD, Plateau), celle d'un joueur : sur chaque ligne, le commandant à gauche,
## les trois emplacements, puis le deck (ligne arrière) ou la défausse (ligne de front) à droite, aux
## places de ScreenLayout. Entre ses deux commandants, le bouton qui les échange, que l'écran ne montre
## qu'au joueur affiché, pendant sa phase de combat (T20). Un camp sans commandants (T44) n'a ni leurs
## emplacements, ni ce bouton.
##
## Elle affiche le plateau du joueur tel que le moteur le donne, sans aucune règle. Un clic ou un survol
## de l'un de ses éléments remonte à l'écran, qui décide quoi en faire ; un appui long du doigt aussi (T30).

## Un élément de cette moitié est cliqué : un emplacement, un commandant, le deck ou la défausse.
signal view_clicked(view: CardView)
## Un élément de cette moitié est survolé.
signal view_hovered(view: CardView)
## Un doigt est resté posé sur un élément de cette moitié (T30).
signal view_long_pressed(view: CardView)
## Le bouton qui échange les commandants est cliqué.
signal swap_clicked

const SWAP_TEXT: String = "Échanger"
const SWAP_TOOLTIP: String = "Échanger vos commandants de ligne"

var _glossary: CardGlossary
## Les emplacements, par « ligne:emplacement ».
var _slot_views: Dictionary[String, CardView] = {}
## Les commandants, par ligne.
var _commander_views: Dictionary[Board.Line, CardView] = {}
var _deck_view: CardView
var _discard_view: CardView
var _swap_button: Button
## Les éléments qui ont une clé, à mettre en surbrillance après chaque clic.
var _keyed_views: Array[CardView] = []


## `lines` : les deux lignes de haut en bas à l'écran, posées sur les rangées du gabarit à partir de
## `first_row` (0 en haut de l'écran). `glossary` donne le texte des races et des traits.
func _init(lines: Array[Board.Line], first_row: int, glossary: CardGlossary) -> void:
	_glossary = glossary
	# Le thème d'abord : la taille d'un bouton se borne à celle de son texte, dans sa police.
	theme = PixelTheme.theme()
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in lines.size():
		var line: Board.Line = lines[index]
		var row: int = first_row + index
		_commander_views[line] = _board_view(ScreenLayout.board_slot(row, 0))
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			_slot_views[_slot_id(line, slot)] = _board_view(ScreenLayout.board_slot(row, slot + 1))
		var pile: CardView = _board_view(ScreenLayout.board_slot(row, RulesConfig.SLOTS_PER_LINE + 1))
		if line == Board.Line.BACK:
			_deck_view = pile
		else:
			_discard_view = pile
	_swap_button = Button.new()
	_swap_button.text = SWAP_TEXT
	_swap_button.tooltip_text = SWAP_TOOLTIP
	_swap_button.focus_mode = Control.FOCUS_NONE
	_swap_button.pressed.connect(swap_clicked.emit)
	_swap_button.visible = false
	add_child(_swap_button)
	PixelTheme.place(_swap_button, ScreenLayout.swap_button(first_row))


## Les entités, les commandants, le deck et la défausse de ce joueur. `faces`, s'il est donné, fixe la
## face des entités : celle d'un instant passé (DisplayFrame, T15).
func show_player(game: Match, player: PlayerState, faces: Dictionary[CardInstance, CardFace] = {}) -> void:
	_keyed_views.clear()
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			var view: CardView = _slot_views[_slot_id(line, slot)]
			var entity: CardInstance = player.board.entity_at(line, slot)
			if entity != null:
				view.show_card(game, entity, player.index, true, faces.get(entity) as CardFace)
				view.key = ActionKeys.card(entity)
			else:
				view.show_empty(ActionLabels.place_name(BoardPlace.new(line, slot)))
				view.key = ActionKeys.place(player.index, line, slot)
			_keyed_views.append(view)
		var commander_slot: CardView = _commander_views[line]
		# T44 : un camp sans commandants (les bandits d'une escarmouche) n'a pas leurs emplacements.
		commander_slot.visible = player.has_commanders()
		if player.has_commanders():
			commander_slot.show_commander(player.commander_on(line), line, player.index)
			commander_slot.key = ActionKeys.commander(player.index, line)
			_keyed_views.append(commander_slot)
		else:
			commander_slot.show_empty("Pas de commandant")
			commander_slot.key = ""
	show_deck(game, player)
	_discard_view.show_pile("Défausse", player.discard, player.index, true, game)


## Le deck de ce joueur, de dos, et le nombre de ses cartes. La file d'animations le recompte dès
## qu'une carte piochée le quitte, sans attendre qu'elle arrive dans la main.
func show_deck(game: Match, player: PlayerState) -> void:
	_deck_view.show_pile("Deck", player.deck, player.index, false, game)


## Le bouton d'échange est montré (`shown`), et se clique si le moteur propose l'échange (`enabled`).
func show_swap(shown: bool, enabled: bool) -> void:
	_swap_button.visible = shown
	_swap_button.disabled = not enabled


func is_swap_shown() -> bool:
	return _swap_button.visible


func swap_button() -> Button:
	return _swap_button


## La vue de cet emplacement.
func slot_view(line: Board.Line, slot: int) -> CardView:
	return _slot_views[_slot_id(line, slot)]


func commander_view(line: Board.Line) -> CardView:
	return _commander_views[line]


func deck_view() -> CardView:
	return _deck_view


## La pile de la défausse : un clic l'ouvre en grand.
func discard_view() -> CardView:
	return _discard_view


## Toutes ses vues : les emplacements, les commandants, le deck et la défausse.
func views() -> Array[CardView]:
	var all: Array[CardView] = []
	all.append_array(_slot_views.values())
	all.append_array(_commander_views.values())
	all.append_array([_deck_view, _discard_view])
	return all


## Les emplacements et les commandants qui ont une clé, tels que les a montrés le dernier show_player.
func keyed_views() -> Array[CardView]:
	return _keyed_views.duplicate()


func _board_view(rect: Rect2i) -> CardView:
	var view := CardView.new(_glossary)
	view.position = Vector2(rect.position)
	view.clicked.connect(view_clicked.emit)
	view.hovered.connect(view_hovered.emit)
	view.long_pressed.connect(view_long_pressed.emit)
	add_child(view)
	return view


static func _slot_id(line: Board.Line, slot: int) -> String:
	return "%d:%d" % [line, slot]
