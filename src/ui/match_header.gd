class_name MatchHeader
extends Control
## L'en-tête du match, en haut à droite de la partie gauche de l'écran (T20) : le scénario, en doré ;
## dessous, le terrain et la graine (pour rejouer la partie), puis deux boutons carrés à icône : le
## journal du combat et le menu (Échap). Au doigt, ces petits boutons 16×16 se touchent dans une zone plus
## large qu'eux (T30, TouchButton, ScreenLayout.LOG_BUTTON_TOUCH et MENU_BUTTON_TOUCH).

## Le bouton du menu est cliqué.
signal menu_requested
## Le bouton du journal est cliqué : il ouvre ou referme le journal du combat.
signal log_requested

const MENU_ICON: String = "reglages"
const MENU_TOOLTIP: String = "Menu (Échap) : nouvelle partie, plein écran (F11), quitter"
const LOG_ICON: String = "journal"
const LOG_TOOLTIP: String = "Journal du combat, depuis le premier tour (Échap pour le refermer)"

var _lines: Array[String] = []
var _menu_button: TouchButton
var _log_button: TouchButton


func _init() -> void:
	# Le thème d'abord : la taille d'un bouton se borne à celle de son contenu, avec ses marges.
	theme = PixelTheme.theme()
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_button = _icon_button(LOG_ICON, LOG_TOOLTIP, ScreenLayout.LOG_BUTTON, ScreenLayout.LOG_BUTTON_TOUCH)
	_log_button.pressed.connect(log_requested.emit)
	_menu_button = _icon_button(MENU_ICON, MENU_TOOLTIP, ScreenLayout.MENU_BUTTON, ScreenLayout.MENU_BUTTON_TOUCH)
	_menu_button.pressed.connect(menu_requested.emit)


## Les lignes de l'en-tête : le scénario (en doré), puis le terrain et la graine, plus discrets.
func show_lines(lines: Array[String]) -> void:
	_lines = lines.duplicate()
	queue_redraw()


func menu_button() -> TouchButton:
	return _menu_button


func log_button() -> TouchButton:
	return _log_button


func text() -> String:
	return "\n".join(_lines)


## Chaque ligne alignée à droite de son rectangle : le titre sur toute la largeur, la seconde avant les
## boutons.
func _draw() -> void:
	var boxes: Array[Rect2i] = [ScreenLayout.HEADER_TITLE, ScreenLayout.HEADER_DETAILS]
	for index: int in mini(_lines.size(), boxes.size()):
		var line: String = _lines[index]
		var box: Rect2i = boxes[index]
		var left: float = box.end.x - PixelTheme.text_width(line)
		var color: Color = PixelTheme.GOLD if index == 0 else PixelTheme.TEXT_MUTED
		PixelTheme.draw_outlined_text(self, Vector2(left, box.position.y), line, color)


## Un bouton carré du gabarit, sans texte : une icône 8×8 au centre ; au doigt, il se touche dans tout
## `touch_rect`.
func _icon_button(icon_name: String, tooltip: String, rect: Rect2i, touch_rect: Rect2i) -> TouchButton:
	var button := TouchButton.new()
	button.set_touch_rect(touch_rect, rect)
	button.icon = ImageLibrary.icon(icon_name)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	add_child(button)
	PixelTheme.place(button, rect)
	return button
