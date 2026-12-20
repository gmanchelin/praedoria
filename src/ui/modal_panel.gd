class_name ModalPanel
extends Control
## Une fenêtre au-dessus du plateau, qui bloque les clics derrière elle : la question de la réponse, le
## Têtard du terrain, le journal du combat, la défausse, le choix d'une action, la fin du match, le menu. Elle a le cadre extensible des fenêtres
## (24×24, coins 8×8), un bandeau de titre, et son contenu va dans `content`.
##
## Son voile assombrit et bloque une zone de l'écran, le plateau par défaut (ScreenLayout.BOARD_AREA) :
## le panneau de droite reste lisible, avec la carte survolée et son texte. La fenêtre se centre dans
## cette zone, ou se pose à un rectangle du gabarit (place_at).

## La marge entre les éléments de la fenêtre.
const SEPARATION: int = 6
## Le bandeau du titre, plus clair que la fenêtre.
const TITLE_HEIGHT: int = 16

var title_label: Label
var content: VBoxContainer
var _dim: ColorRect
var _area: CenterContainer
var _box: PanelContainer
var _title_strip: PanelContainer


## `title` vide : pas de bandeau de titre. `area` : la zone que le voile couvre, où la fenêtre se centre.
func _init(title: String = "", area: Rect2i = ScreenLayout.BOARD_AREA) -> void:
	theme = PixelTheme.theme()
	position = Vector2(area.position)
	size = Vector2(area.size)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dim = ColorRect.new()
	_dim.color = PixelTheme.DIM
	_dim.size = size
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_area = CenterContainer.new()
	_area.size = size
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_area)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", PixelTheme.window_box())
	_area.add_child(_box)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", SEPARATION)
	_box.add_child(content)
	_title_strip = PanelContainer.new()
	_title_strip.custom_minimum_size = Vector2(0, TITLE_HEIGHT)
	_title_strip.add_theme_stylebox_override("panel", PixelTheme.flat_box(PixelTheme.PANEL_LIGHT, PixelTheme.PANEL_BORDER, 2))
	_title_strip.visible = title != ""
	content.add_child(_title_strip)
	title_label = Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_color", PixelTheme.GOLD)
	_title_strip.add_child(title_label)


## La fenêtre se pose à ce rectangle de l'écran (un rectangle du gabarit), au lieu de se centrer ; son
## contenu commence à `margin` pixels du bord (le titre des fenêtres du gabarit, à 12 px).
func place_at(rect: Rect2i, margin: int = ScreenLayout.WINDOW_MARGIN) -> void:
	_area.remove_child(_box)
	add_child(_box)
	_box.add_theme_stylebox_override("panel", PixelTheme.window_box(margin))
	PixelTheme.place(_box, Rect2i(rect.position - Vector2i(position), rect.size))


## La fenêtre posée (place_at) prend ce nouveau rectangle de l'écran. PixelTheme.place la reposait à son
## premier rectangle à chaque changement de thème (le premier arrive une image après l'entrée dans
## l'arbre) : ce rappel-là est remplacé par celui du nouveau rectangle.
func move_box(rect: Rect2i) -> void:
	for connection: Dictionary in _box.theme_changed.get_connections():
		var callable: Callable = connection["callable"]
		if callable.get_object() == _box and callable.get_method() in [&"set_position", &"set_size"]:
			_box.theme_changed.disconnect(callable)
	PixelTheme.place(_box, Rect2i(rect.position - Vector2i(position), rect.size))


## Une fenêtre de décision, au milieu du plateau (T20), laisse passer la souris autour de sa boîte : on
## survole encore les cartes pour les lire. L'écran qui l'ouvre ignore alors les clics sur le plateau.
func let_mouse_through() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Avec un voile (par défaut), le plateau s'assombrit derrière la fenêtre ; sans, il reste lisible, et
## ses clics restent bloqués.
func set_dimmed(dimmed: bool) -> void:
	_dim.visible = dimmed


func is_dimmed() -> bool:
	return _dim.visible


## Change le titre ; vide, le bandeau disparaît.
func set_title(text: String) -> void:
	title_label.text = text
	_title_strip.visible = text != ""


## Le rectangle de la fenêtre à l'écran, sans le voile qui assombrit le reste.
func box_rect() -> Rect2:
	return _box.get_global_rect()


func open() -> void:
	visible = true


func close() -> void:
	visible = false


## Un texte à lire, coupé à cette largeur.
func add_text(text: String, width: float = ScreenLayout.DIALOG_TEXT_WIDTH) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	content.add_child(label)
	return label


## Un espace qui prend la hauteur libre : dans une fenêtre de taille fixe (place_at), ce qui le suit
## descend au bas de la fenêtre.
func add_spacer() -> Control:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(spacer)
	return spacer


## Une rangée de boutons, centrée.
func add_buttons(labels: Array[String], button_size: Vector2i = ScreenLayout.DIALOG_BUTTON_SIZE) -> Array[Button]:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", SEPARATION)
	content.add_child(row)
	var buttons: Array[Button] = []
	for text: String in labels:
		var button := Button.new()
		button.text = text
		button.custom_minimum_size = Vector2(button_size)
		row.add_child(button)
		buttons.append(button)
	return buttons
