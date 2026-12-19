class_name ModalPanel
extends Control
## Une fenêtre au-dessus du plateau, qui bloque les clics derrière elle : la question de la réponse,
## la défausse à consulter, la fin du match. Son contenu va dans `content`.

const DIM_COLOR: Color = Color(0, 0, 0, 0.55)
const PANEL_COLOR: Color = Color(0.13, 0.13, 0.17)

var title_label: Label
var content: VBoxContainer
## La zone où la fenêtre se centre : tout l'écran, ou une colonne à droite (in_right_column).
var _area: CenterContainer
var _box: PanelContainer


func _init(title: String = "") -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_area = CenterContainer.new()
	_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_area)
	var panel := PanelContainer.new()
	_box = panel
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = CardView.BORDER_COLORS[CardView.Highlight.CLICKABLE]
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	_area.add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	title_label = Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 20)
	content.add_child(title_label)


## La fenêtre se centre dans la colonne de cette largeur, à droite de l'écran, au lieu du milieu : elle
## laisse voir le plateau.
func in_right_column(width: float) -> void:
	_area.anchor_left = 1.0
	_area.offset_left = -width


## Le rectangle de la fenêtre à l'écran, sans le voile qui assombrit le reste.
func box_rect() -> Rect2:
	return _box.get_global_rect()


func open() -> void:
	visible = true


func close() -> void:
	visible = false


## Un texte à lire, coupé à cette largeur.
func add_text(text: String, width: float = 640) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	content.add_child(label)
	return label


## Une rangée de boutons, de gauche à droite.
func add_buttons(labels: Array[String]) -> Array[Button]:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	var buttons: Array[Button] = []
	for text: String in labels:
		var button := Button.new()
		button.text = text
		button.custom_minimum_size = Vector2(140, 36)
		row.add_child(button)
		buttons.append(button)
	return buttons
