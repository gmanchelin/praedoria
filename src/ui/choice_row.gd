class_name ChoiceRow
extends Button
## Un choix de l'écran d'équipement (T50) : un bouton large qui montre un nom, une note à sa droite (qui
## porte l'objet, la sorte d'une maîtrise) et, dessous, un texte en toutes lettres, coupé à sa largeur.
## C'est un bouton comme les autres : la souris, le doigt (le clic émulé) et le clavier le pressent, et il
## fait le son des boutons.
##
## Il ne contient aucun texte à lui : l'écran lui donne ceux des données.

const MARGIN: int = 4
## Au-dessus et au-dessous du texte : quatre boutons de trois lignes tiennent entre les héros et l'encadré
## du bas de l'écran d'équipement.
const VERTICAL_MARGIN: int = 3
const LINE_GAP: int = 0

var _width: int
var _name_label: Label
var _note_label: Label
var _body_label: Label
var _marked: bool = false


func _init(width: int) -> void:
	_width = width
	clip_contents = true
	_name_label = _add_label(PixelTheme.GOLD)
	_note_label = _add_label(PixelTheme.TEXT)
	_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_body_label = _add_label(PixelTheme.TEXT)
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	show_content("", "", "")


## Le nom, la note à droite du nom, et le texte du dessous ; un texte vide ne prend aucune ligne. La
## hauteur du bouton suit celle du texte.
func show_content(shown_name: String, note: String, body: String) -> void:
	_name_label.text = shown_name
	_note_label.text = note
	_body_label.text = body
	var inner: int = _width - 2 * MARGIN
	_name_label.position = Vector2(MARGIN, VERTICAL_MARGIN - 1)
	_name_label.size = Vector2(inner, PixelTheme.LINE_HEIGHT)
	_note_label.position = _name_label.position
	_note_label.size = _name_label.size
	var body_height: int = PixelTheme.wrapped_height(body, inner) if body != "" else 0
	_body_label.visible = body != ""
	_body_label.position = Vector2(MARGIN, VERTICAL_MARGIN - 1 + PixelTheme.LINE_HEIGHT + LINE_GAP)
	_body_label.size = Vector2(inner, body_height)
	var height: int = 2 * VERTICAL_MARGIN + PixelTheme.LINE_HEIGHT + (LINE_GAP + body_height if body != "" else 0)
	custom_minimum_size = Vector2(_width, height)
	size = custom_minimum_size


## Marqué : c'est le choix en cours (l'emplacement choisi, l'objet qui s'y trouve). Il garde le cadre
## d'un bouton appuyé, et son nom passe à la couleur de la sélection.
func set_marked(marked: bool) -> void:
	_marked = marked
	for state: String in ["normal", "hover"]:
		if marked:
			add_theme_stylebox_override(state, PixelTheme.button_box("appuye"))
		else:
			remove_theme_stylebox_override(state)
	_name_label.add_theme_color_override("font_color", PixelTheme.SELECTED if marked else PixelTheme.GOLD)


func is_marked() -> bool:
	return _marked


func shown_name() -> String:
	return _name_label.text


func note() -> String:
	return _note_label.text


func body() -> String:
	return _body_label.text


## Tout ce que le bouton montre, une ligne par texte non vide.
func full_text() -> String:
	var lines: Array[String] = []
	for line: String in [_name_label.text, _note_label.text, _body_label.text]:
		if line != "":
			lines.append(line)
	return "\n".join(lines)


func _add_label(color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label
