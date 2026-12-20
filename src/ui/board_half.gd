class_name BoardHalf
extends Control
## Une moitié du plateau (GDD, Plateau), celle d'un joueur : sur chaque ligne, le commandant à gauche,
## les trois emplacements, puis le deck (ligne arrière) ou la défausse (ligne de front) à droite, aux
## places du gabarit (ScreenLayout). À gauche du plateau, le nom de chaque ligne et, pour le joueur
## affiché, le bouton qui échange ses commandants.
##
## Elle affiche le plateau du joueur tel que le moteur le donne, sans aucune règle. Un clic ou un survol
## de l'un de ses éléments remonte à l'écran, qui décide quoi en faire.

## Un élément de cette moitié est cliqué : un emplacement, un commandant, le deck ou la défausse.
signal view_clicked(view: CardView)
## Un élément de cette moitié est survolé.
signal view_hovered(view: CardView)
## Le bouton qui échange les commandants est cliqué.
signal swap_clicked

## Le nom de chaque ligne, sur deux lignes, à gauche du plateau.
const LINE_LABELS: Dictionary[Board.Line, Array] = {
	Board.Line.FRONT: ["Ligne", "de front"], Board.Line.BACK: ["Ligne", "arrière"],
}
const SWAP_TEXT: String = "Échanger"
const SWAP_TOOLTIP: String = "Échanger vos commandants de ligne"

var _glossary: CardGlossary
## Les lignes de cette moitié, de haut en bas à l'écran, et la rangée du gabarit de chacune.
var _lines: Array[Board.Line] = []
var _rows: Array[int] = []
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
	_lines = lines.duplicate()
	# Le thème d'abord : la taille d'un bouton se borne à celle de son texte, dans sa police.
	theme = PixelTheme.theme()
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in lines.size():
		var line: Board.Line = lines[index]
		var row: int = first_row + index
		_rows.append(row)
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
	var swap_top: int = _middle_between_rows() - ScreenLayout.SWAP_BUTTON_SIZE.y / 2
	PixelTheme.place(_swap_button, Rect2i(Vector2i(ScreenLayout.SWAP_BUTTON_X, swap_top), ScreenLayout.SWAP_BUTTON_SIZE))


## Les entités, les commandants, le deck et la défausse de ce joueur. Le bouton d'échange des
## commandants n'apparaît que pour le joueur affiché (`is_viewer`). `faces`, s'il est donné, fixe la face
## des entités : celle d'un instant passé (DisplayFrame, T15).
func show_player(
	game: Match, player: PlayerState, is_viewer: bool, faces: Dictionary[CardInstance, CardFace] = {}
) -> void:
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
		if player.has_commanders():
			commander_slot.show_commander(player.commander_on(line), line, player.index)
			commander_slot.key = ActionKeys.commander(player.index, line)
			_keyed_views.append(commander_slot)
		else:
			commander_slot.show_empty("Pas de commandant")
			commander_slot.key = ""
	show_deck(game, player)
	_discard_view.show_pile("Défausse", player.discard, player.index, true, game)
	_swap_button.visible = is_viewer and player.has_commanders()


## Le deck de ce joueur, de dos, et le nombre de ses cartes. La file d'animations le recompte dès
## qu'une carte piochée le quitte, sans attendre qu'elle arrive dans la main.
func show_deck(game: Match, player: PlayerState) -> void:
	_deck_view.show_pile("Deck", player.deck, player.index, false, game)


## Le bouton d'échange se clique si le moteur propose l'échange.
func set_swap_enabled(enabled: bool) -> void:
	_swap_button.disabled = not enabled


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


## Les emplacements et les commandants qui ont une clé, tels que les a montrés le dernier show_player.
func keyed_views() -> Array[CardView]:
	return _keyed_views.duplicate()


## Le nom de chaque ligne, centré dans la colonne de gauche, à mi-hauteur de sa rangée.
func _draw() -> void:
	for index: int in _lines.size():
		var words: Array = LINE_LABELS[_lines[index]]
		var top: int = ScreenLayout.ROW_TOPS[_rows[index]] + (ScreenLayout.SLOT_SIZE.y - words.size() * PixelTheme.LINE_HEIGHT) / 2
		for word_index: int in words.size():
			var text: String = words[word_index]
			var left: float = ScreenLayout.ROW_LABEL_X + floorf((ScreenLayout.ROW_LABEL_WIDTH - PixelTheme.text_width(text)) / 2.0)
			var color: Color = PixelTheme.TEXT if word_index == 0 else PixelTheme.TEXT_MUTED
			PixelTheme.draw_outlined_text(self, Vector2(left, top + word_index * PixelTheme.LINE_HEIGHT), text, color)


## La hauteur du milieu entre les deux rangées de cette moitié.
func _middle_between_rows() -> int:
	var upper_bottom: int = ScreenLayout.ROW_TOPS[_rows[0]] + ScreenLayout.SLOT_SIZE.y
	return (upper_bottom + ScreenLayout.ROW_TOPS[_rows[1]]) / 2


func _board_view(rect: Rect2i) -> CardView:
	var view := CardView.new(_glossary)
	view.position = Vector2(rect.position)
	view.clicked.connect(view_clicked.emit)
	view.hovered.connect(view_hovered.emit)
	add_child(view)
	return view


static func _slot_id(line: Board.Line, slot: int) -> String:
	return "%d:%d" % [line, slot]
