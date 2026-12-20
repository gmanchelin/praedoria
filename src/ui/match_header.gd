class_name MatchHeader
extends Control
## L'en-tête du match, à droite du plateau, au-dessus de la zone de résolution : le scénario, le terrain
## et la graine (pour rejouer la partie), l'adversaire ; dessous, le bouton du menu (Échap).

## Le bouton du menu est cliqué.
signal menu_requested

const MENU_TEXT: String = "Menu"
const MENU_TOOLTIP: String = "Menu (Échap) : nouvelle partie, plein écran (F11), quitter"

var _lines: Array[String] = []
var _menu_button: Button


func _init() -> void:
	# Le thème d'abord : la taille d'un bouton se borne à celle de son texte, dans sa police.
	theme = PixelTheme.theme()
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_button = Button.new()
	_menu_button.text = MENU_TEXT
	_menu_button.tooltip_text = MENU_TOOLTIP
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.pressed.connect(menu_requested.emit)
	add_child(_menu_button)
	PixelTheme.place(_menu_button, ScreenLayout.MENU_BUTTON)


## Les lignes de l'en-tête : la première en doré (le scénario), les suivantes plus discrètes.
func show_lines(lines: Array[String]) -> void:
	_lines = lines.duplicate()
	queue_redraw()


func menu_button() -> Button:
	return _menu_button


func text() -> String:
	return "\n".join(_lines)


func _draw() -> void:
	var box: Rect2i = ScreenLayout.HEADER
	for index: int in _lines.size():
		var line: String = _lines[index]
		var left: float = box.end.x - PixelTheme.text_width(line)
		var color: Color = PixelTheme.GOLD if index == 0 else PixelTheme.TEXT_MUTED
		PixelTheme.draw_outlined_text(self, Vector2(left, box.position.y + index * PixelTheme.LINE_HEIGHT), line, color)
