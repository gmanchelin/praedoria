class_name DialogueBox
extends Panel
## La boîte de dialogue, en bas de l'écran : le nom de celui qui parle, et ses répliques l'une après l'autre,
## écrites lettre à lettre. `next` finit d'écrire la réplique, puis passe à la suivante, puis ferme.

var _name: Label = Label.new()
var _text: Label = Label.new()
var _more: Label = Label.new()
var _lines: Array[String] = []
var _index: int = 0
var _letters: float = 0.0


func _init() -> void:
	theme = PixelTheme.theme()
	add_theme_stylebox_override("panel", PixelTheme.window_box())
	PixelTheme.place(self, WorldSettings.DIALOGUE_BOX)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Des rectangles fixes : un conteneur grandirait avec son texte et sortirait de l'écran.
	var inside := Rect2i(Vector2i.ZERO, WorldSettings.DIALOGUE_BOX.size).grow(-WorldSettings.DIALOGUE_MARGIN)
	var name_height: int = PixelTheme.LINE_HEIGHT + 3
	PixelTheme.place(_name, Rect2i(inside.position, Vector2i(inside.size.x, PixelTheme.LINE_HEIGHT)))
	_name.add_theme_color_override("font_color", PixelTheme.GOLD)
	add_child(_name)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PixelTheme.place(_text, Rect2i(inside.position + Vector2i(0, name_height), inside.size - Vector2i(0, name_height)))
	add_child(_text)
	_more.text = "…"
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.add_theme_color_override("font_color", PixelTheme.GOLD)
	PixelTheme.place(_more, Rect2i(inside.position.x, inside.end.y - PixelTheme.LINE_HEIGHT, inside.size.x, PixelTheme.LINE_HEIGHT))
	add_child(_more)
	visible = false


func open(speaker: String, lines: Array[String]) -> void:
	_name.text = speaker
	_name.visible = speaker != ""
	_lines = lines
	visible = not lines.is_empty()
	_show_line(0)


func next() -> void:
	if is_writing():
		_letters = _text.text.length()
		_refresh()
	elif _index + 1 < _lines.size():
		_show_line(_index + 1)
	else:
		visible = false


func is_writing() -> bool:
	return visible and _letters < _text.text.length()


func current_line() -> String:
	return _text.text if visible else ""


func advance(seconds: float) -> void:
	if is_writing():
		_letters += seconds * WorldSettings.DIALOGUE_LETTERS_PER_SECOND
		_refresh()


func _show_line(index: int) -> void:
	_index = index
	_letters = 0.0
	_text.text = _lines[index] if index < _lines.size() else ""
	_refresh()


func _refresh() -> void:
	_text.visible_characters = -1 if _letters >= _text.text.length() else int(_letters)
	_more.visible = not is_writing() and _index + 1 < _lines.size()
