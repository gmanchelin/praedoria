class_name TouchScroll
extends RefCounted
## Le glisser du doigt fait défiler un texte (T30) de lignes entières, comme sa molette : le texte suit le
## doigt, une ligne par PixelTheme.LINE_HEIGHT pixels glissés, et s'arrête avec lui.
##
## Godot fait défiler de lui-même un RichTextLabel au doigt : son ascenseur écoute le texte (le signal
## gui_input) et le fait glisser au pixel près, avec de l'élan, ce qui couperait des lignes en deux. Ce
## défilement-là est débranché tant que l'ascenseur est dans l'arbre ; il est rebranché juste avant qu'il
## n'en sorte, l'ascenseur le débranchant lui-même à ce moment.

var _text: RichTextLabel
## Le défilement de Godot, débranché ; invalide s'il ne l'est pas.
var _native_scroll: Callable = Callable()
## Les pixels glissés depuis la dernière ligne défilée (positif : le doigt monte, le texte descend).
var _rest: float = 0.0


func _init(text: RichTextLabel) -> void:
	_text = text
	_text.gui_input.connect(_on_text_input)
	var bar: VScrollBar = _text.get_v_scroll_bar()
	bar.tree_entered.connect(_unplug_native_scroll)
	bar.tree_exiting.connect(_plug_native_scroll)
	if bar.is_inside_tree():
		_unplug_native_scroll()


## Le défilement de Godot est débranché : le doigt ne fait défiler le texte que de lignes entières.
func is_native_scroll_unplugged() -> bool:
	for connection: Dictionary in _text.gui_input.get_connections():
		var callable: Callable = connection["callable"]
		if callable.get_object() == _text.get_v_scroll_bar():
			return false
	return true


func _on_text_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_rest = 0.0
		return
	var drag := event as InputEventScreenDrag
	if drag == null:
		return
	_rest -= drag.relative.y
	var lines: int = int(_rest / PixelTheme.LINE_HEIGHT)
	if lines != 0:
		var bar: VScrollBar = _text.get_v_scroll_bar()
		var before: float = bar.value
		TextBox.scroll_label(_text, lines)
		# Au bout du texte, le doigt qui continue ne s'accumule pas : il repart dès qu'il revient.
		_rest = 0.0 if bar.value == before else _rest - lines * PixelTheme.LINE_HEIGHT
	_text.accept_event()


func _unplug_native_scroll() -> void:
	for connection: Dictionary in _text.gui_input.get_connections():
		var callable: Callable = connection["callable"]
		if callable.get_object() == _text.get_v_scroll_bar():
			_native_scroll = callable
			_text.gui_input.disconnect(callable)


func _plug_native_scroll() -> void:
	if _native_scroll.is_valid() and not _text.gui_input.is_connected(_native_scroll):
		_text.gui_input.connect(_native_scroll)
	_native_scroll = Callable()
