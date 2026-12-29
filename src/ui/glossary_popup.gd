class_name GlossaryPopup
extends PanelContainer
## La petite fenêtre d'un nom survolé dans le texte d'une carte (T22) : les traits d'une race, le lore
## d'une allégeance (CardText.of_link). Le panneau des boîtes de texte (9 morceaux), la police du texte,
## les couleurs de la palette ; son texte se coupe à ScreenLayout.GLOSSARY_POPUP_TEXT_WIDTH au plus, une
## fenêtre courte est étroite.
##
## Elle se pose près de la souris, au pixel entier, sans jamais sortir de l'écran ni passer sous le
## pointeur (placed_rect). Dernier enfant du panneau de droite, elle se dessine par-dessus lui, mais sous
## ce que l'écran pose ensuite par-dessus tout (le menu, l'écran d'avant-combat, la transition) : jamais
## au-dessus d'eux, même si la souris reste sur le nom. Elle ne prend aucun clic, ni la molette.

var _label: RichTextLabel


func _init() -> void:
	theme = PixelTheme.theme()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", PixelTheme.text_panel_box(_margin()))
	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.scroll_active = false
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.selection_enabled = false
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


## S'ouvre avec ce texte (BBCode), près de ce nom survolé (`anchor` : le nom, haut de sa ligne du type
## au-dessus de lui, TextLinks.hovered) et de la souris, dans le repère de l'écran.
func open(bbcode: String, anchor: Rect2, mouse: Vector2) -> void:
	_label.text = bbcode
	var text_width: int = mini(ScreenLayout.GLOSSARY_POPUP_TEXT_WIDTH, _widest_paragraph(bbcode))
	_label.custom_minimum_size = Vector2(text_width, 0)
	_label.size = Vector2(text_width, _label.size.y)
	var frame: Vector2i = Vector2i(get_theme_stylebox("panel").get_minimum_size())
	var box_size := Vector2i(text_width, _label.get_content_height()) + frame
	var rect: Rect2i = placed_rect(box_size, Rect2i(anchor), Vector2i(mouse.floor()))
	global_position = Vector2(rect.position)
	size = Vector2(rect.size)
	visible = true


func close() -> void:
	visible = false


## Le texte affiché, sans balises.
func text() -> String:
	return _label.get_parsed_text()


## Son rectangle à l'écran.
func screen_rect() -> Rect2i:
	return Rect2i(Rect2(global_position, size))


## Où se pose une fenêtre de cette taille pour ce nom survolé (`anchor` : le nom, haut de sa ligne du type
## au-dessus de lui) et cette souris : juste au-dessus, son texte aligné sur le nom, sans cacher la ligne
## du type ; sans place au-dessus, dessous, sous le pointeur ; toujours dans l'écran, à
## ScreenLayout.GLOSSARY_POPUP_SCREEN_MARGIN de ses bords, et jamais sous la souris (en dernier recours,
## à côté d'elle).
static func placed_rect(box_size: Vector2i, anchor: Rect2i, mouse: Vector2i) -> Rect2i:
	var screen := Rect2i(Vector2i.ZERO, ScreenLayout.SCREEN_SIZE).grow(-ScreenLayout.GLOSSARY_POPUP_SCREEN_MARGIN)
	var left: int = clampi(anchor.position.x - _margin(), screen.position.x, screen.end.x - box_size.x)
	var top: int = anchor.position.y - ScreenLayout.GLOSSARY_POPUP_GAP - box_size.y
	if top < screen.position.y:
		top = maxi(anchor.end.y + ScreenLayout.GLOSSARY_POPUP_GAP, mouse.y + ScreenLayout.GLOSSARY_POPUP_CURSOR_ROOM)
	top = clampi(top, screen.position.y, screen.end.y - box_size.y)
	var rect := Rect2i(Vector2i(left, top), box_size)
	if rect.has_point(mouse):
		var beside: int = mouse.x - ScreenLayout.GLOSSARY_POPUP_GAP - box_size.x
		if beside < screen.position.x:
			beside = mouse.x + ScreenLayout.GLOSSARY_POPUP_CURSOR_ROOM
		rect.position.x = clampi(beside, screen.position.x, screen.end.x - box_size.x)
	return rect


## La marge entre le cadre et le texte : celle des boîtes de texte du panneau de droite.
static func _margin() -> int:
	return SidePanel.BOX_MARGIN


## La largeur du plus long paragraphe du texte, sur une ligne.
static func _widest_paragraph(bbcode: String) -> int:
	var widest: float = 0.0
	for paragraph: String in CardText.plain(bbcode).split("\n"):
		widest = maxf(widest, PixelTheme.text_width(paragraph))
	return ceili(widest)
