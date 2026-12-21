class_name TextBox
extends PanelContainer
## Une boîte de texte en pixel art : le panneau des boîtes de texte, un texte coupé à sa largeur (BBCode). Un texte plus
## haut que la boîte défile à la molette ; un ascenseur à droite et une flèche en bas le signalent tant
## qu'il reste du texte à lire : rien n'est jamais coupé en silence. La boîte montre des lignes
## entières (ScreenLayout : une ligne fait PixelTheme.LINE_HEIGHT px), et défile d'une ligne entière.
## Les liens du texte (`[url=...]`) sont soulignés d'un pixel et disent quand la souris les survole
## (links(), TextLinks) ; pour Godot, ce ne sont pas des liens : rien à cliquer, pas de main au pointeur.
## Au doigt (T30), le texte défile de lignes entières en suivant le glisser (touch_scroll(), TouchScroll).

## La molette fait défiler le texte de tant de lignes.
const SCROLL_LINES: int = 2
## La flèche « il y a une suite » : un petit triangle doré en bas à droite.
const MORE_ARROW: PackedVector2Array = [Vector2(-9, -5), Vector2(-4, -5), Vector2(-6.5, -2)]

var label: RichTextLabel
## Le journal suit sa dernière ligne ; une autre boîte revient en haut à chaque nouveau texte.
var follow_end: bool = false
var _links: TextLinks
var _touch_scroll: TouchScroll


func _init(margin: int = 3) -> void:
	add_theme_stylebox_override("panel", PixelTheme.text_panel_box(margin))
	label = RichTextLabel.new()
	label.bbcode_enabled = true
	label.scroll_active = true
	label.fit_content = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.selection_enabled = false
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(label)
	label.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: queue_redraw())
	label.get_v_scroll_bar().changed.connect(queue_redraw)
	label.resized.connect(queue_redraw)
	label.finished.connect(queue_redraw)
	label.gui_input.connect(scroll_on_wheel.bind(label))
	_touch_scroll = TouchScroll.new(label)
	_links = TextLinks.new(label)
	label.add_child(_links)
	sort_children.connect(_show_whole_lines)


## Remplace le texte (BBCode). Le même texte ne bouge pas : le joueur garde sa lecture.
func set_text(bbcode: String) -> void:
	if bbcode == _links.source():
		return
	_links.set_source(bbcode)
	if not follow_end:
		label.scroll_to_line(0)
	_links.refresh()
	queue_redraw()


## Ajoute une ligne à la fin (le journal).
func add_line(bbcode: String) -> void:
	if label.get_parsed_text() != "":
		label.append_text("\n")
	label.append_text(bbcode)
	queue_redraw()


func clear() -> void:
	label.clear()
	_links.set_source("")
	_links.refresh()
	queue_redraw()


## Les liens du texte : leurs morceaux, celui que survole la souris.
func links() -> TextLinks:
	return _links


## Le défilement du texte au glisser du doigt (T30).
func touch_scroll() -> TouchScroll:
	return _touch_scroll


## Le texte tel que le lit le joueur.
func plain_text() -> String:
	return label.get_parsed_text()


## Le texte affiché (BBCode), tel que donné à set_text.
func bbcode() -> String:
	return _links.source()


## La hauteur que prendrait la boîte pour montrer tout son texte, à la largeur `width` : le texte et
## les marges du cadre.
func needed_height(width: float) -> int:
	var style: StyleBox = get_theme_stylebox("panel")
	var inner_width: float = width - style.get_minimum_size().x
	if not is_equal_approx(label.size.x, inner_width):
		label.size.x = inner_width
	return label.get_content_height() + int(style.get_minimum_size().y)


## Fait défiler le texte de `count` lignes (positif : vers le bas).
func scroll_lines(count: int) -> void:
	scroll_label(label, count)


## Fait défiler le texte de lignes entières, le moins possible, pour que ce passage (tel que le lit le
## joueur) se voie en entier ; plus haut que la boîte, il commence en haut. Le défilement attend la fin de
## l'image, que la boîte et son texte aient pris leur taille : le RichTextLabel remet ses lignes en page
## quand sa taille change, et perdrait un défilement donné avant.
func scroll_into_view(passage: String) -> void:
	_scroll_passage_into_view.call_deferred(passage)


func _scroll_passage_into_view(passage: String) -> void:
	var start: int = label.get_parsed_text().find(passage)
	if passage == "" or start < 0:
		return
	var first: int = label.get_character_line(start)
	var last: int = label.get_character_line(start + passage.length() - 1)
	var top: int = clampi(last - shown_lines() + 1, 0, first)
	label.get_v_scroll_bar().value = top * PixelTheme.LINE_HEIGHT


## Le nombre de lignes entières que la boîte montre, à sa taille (sans attendre que son texte s'y place).
func shown_lines() -> int:
	var inner_height: float = size.y - get_theme_stylebox("panel").get_minimum_size().y
	return maxi(1, floori(inner_height / PixelTheme.LINE_HEIGHT))


## Fait défiler un texte de `count` lignes entières (positif : vers le bas).
static func scroll_label(text: RichTextLabel, count: int) -> void:
	var bar: VScrollBar = text.get_v_scroll_bar()
	var line: int = PixelTheme.LINE_HEIGHT
	bar.value = clampf(roundi(bar.value / line + count) * line, 0.0, maxf(0.0, bar.max_value - bar.page))


## La molette au-dessus d'un texte le fait défiler de lignes entières, au lieu de quelques pixels.
static func scroll_on_wheel(event: InputEvent, text: RichTextLabel) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		scroll_label(text, -SCROLL_LINES)
		text.accept_event()
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		scroll_label(text, SCROLL_LINES)
		text.accept_event()


## Une partie du texte est cachée, à lire en faisant défiler.
func is_overflowing() -> bool:
	var bar: VScrollBar = label.get_v_scroll_bar()
	return bar.max_value > bar.page + 0.5


## Il reste du texte sous la partie affichée.
func has_more_below() -> bool:
	var bar: VScrollBar = label.get_v_scroll_bar()
	return is_overflowing() and bar.value + bar.page < bar.max_value - 0.5


## Le texte montre des lignes entières : la hauteur de trop va dans la marge du bas.
func _show_whole_lines() -> void:
	var lines: int = maxi(1, floori(label.size.y / PixelTheme.LINE_HEIGHT))
	label.size.y = lines * PixelTheme.LINE_HEIGHT


func _draw() -> void:
	if not has_more_below():
		return
	var corner := Vector2(size.x, size.y)
	var arrow := PackedVector2Array()
	for point: Vector2 in MORE_ARROW:
		arrow.append(corner + point)
	draw_colored_polygon(arrow, PixelTheme.GOLD)
