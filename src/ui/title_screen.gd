class_name TitleScreen
extends Control
## L'écran titre (T31), l'entrée du jeu : sur le décor du Marécage et son ambiance (lucioles, brume), le
## titre « Praedoria » en Jacquard 12, puis quatre boutons : Nouvelle partie (l'avant-combat, contre l'IA),
## À deux joueurs (sur le même écran), Réglages (les volumes et le plein écran, comme le menu Échap) et
## Quitter.
##
## L'écran du match (MatchScreen) le pose par-dessus ses zones et écoute ses signaux : c'est lui qui monte
## la partie, sous la transition de T19, joue la musique d'avant-combat et quitte le jeu. Les boutons font
## le son des boutons, comme tous ceux de l'écran (SoundPlayer.watch_buttons).
##
## La fenêtre du titre et des boutons est centrée sur la dalle du plateau (ScreenLayout.TITLE_WINDOW) :
## l'ambiance ne dessine jamais sur la dalle, rien ne clignote derrière le titre.

## « Nouvelle partie » : l'avant-combat d'une partie contre l'IA.
signal new_match_requested
## « À deux joueurs » : une partie à deux sur le même écran, aussitôt lancée.
signal two_players_requested
## « Quitter ».
signal quit_requested

const TITLE: String = "Praedoria"
const NEW_MATCH_TEXT: String = "Nouvelle partie"
const TWO_PLAYERS_TEXT: String = "À deux joueurs"
const SETTINGS_TEXT: String = "Réglages"
const QUIT_TEXT: String = "Quitter"
## La fenêtre des réglages : les mêmes que ceux du menu Échap (MatchScreen.MENU_ITEMS).
const FULL_SCREEN_TEXT: String = "Plein écran ou fenêtre (F11)"
const BACK_TEXT: String = "Retour"

var _backdrop: TextureRect
var _ambience: TerrainAmbience
var _window: PanelContainer
var _title_label: Label
var _buttons: Array[Button] = []
var _settings_button: Button
var _back_button: Button
var _settings_panel: ModalPanel
var _volume_controls: VolumeControls


## `sound` : le lecteur des sons de l'écran (ses volumes, réglés ici) ; `terrain_ambience` : l'ambiance du
## terrain, posée sur le décor (TerrainAmbience suit l'échelle de temps de l'écran qui la crée).
func _init(sound: SoundPlayer, terrain_ambience: TerrainAmbience) -> void:
	theme = PixelTheme.theme()
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_ambience = terrain_ambience
	_build(sound)


## Montre l'écran titre, son ambiance repartie du début ; le clavier est sur « Nouvelle partie » (Entrée
## la lance).
func open() -> void:
	close_settings()
	_ambience.show_terrain(CardIds.SWAMP_TERRAIN)
	visible = true
	if is_inside_tree():
		_buttons[0].grab_focus()


## Cache l'écran titre ; son ambiance ne vit plus.
func close() -> void:
	close_settings()
	_ambience.show_terrain("")
	visible = false


## La fenêtre des réglages : les volumes à jour, puis ouverte à la place de celle du titre. Les boutons
## du titre, cachés, ne gardent pas le clavier (Entrée lancerait une partie ou quitterait le jeu depuis
## les réglages) : il passe sur « Retour ».
func open_settings() -> void:
	_volume_controls.refresh()
	_window.visible = false
	_settings_panel.open()
	if is_inside_tree():
		_back_button.grab_focus()


## Referme les réglages : la fenêtre du titre revient, le clavier sur « Réglages ».
func close_settings() -> void:
	if not _settings_panel.visible:
		return
	_settings_panel.close()
	_window.visible = true
	if is_inside_tree():
		_settings_button.grab_focus()


func is_settings_open() -> bool:
	return _settings_panel.visible


## Les quatre boutons, de haut en bas : Nouvelle partie, À deux joueurs, Réglages, Quitter.
func buttons() -> Array[Button]:
	return _buttons.duplicate()


## Le bouton de ce texte, dans la fenêtre du titre ou dans celle des réglages ; null s'il n'y en a pas.
func button(text: String) -> Button:
	for found: Node in find_children("*", "Button", true, false):
		var candidate: Button = found as Button
		if candidate.text == text:
			return candidate
	return null


func title_label() -> Label:
	return _title_label


## La fenêtre du titre et des boutons, à l'écran.
func window_rect() -> Rect2:
	return _window.get_global_rect()


func settings_panel() -> ModalPanel:
	return _settings_panel


func volume_controls() -> VolumeControls:
	return _volume_controls


func ambience() -> TerrainAmbience:
	return _ambience


func backdrop() -> TextureRect:
	return _backdrop


# --- Construction ---------------------------------------------------------------------------------


## De l'arrière vers l'avant : le décor, son ambiance, la fenêtre du titre et des boutons, puis celle
## des réglages, fermée.
func _build(sound: SoundPlayer) -> void:
	_backdrop = TextureRect.new()
	_backdrop.position = Vector2(ScreenLayout.BACKDROP_POSITION)
	_backdrop.size = Vector2(ScreenLayout.BACKDROP_SIZE)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.texture = ImageLibrary.backdrop(CardIds.SWAMP_TERRAIN)
	add_child(_backdrop)
	add_child(_ambience)
	_window = PanelContainer.new()
	_window.add_theme_stylebox_override("panel", PixelTheme.window_box(ScreenLayout.WINDOW_FRAME_CORNER))
	PixelTheme.place(_window, ScreenLayout.TITLE_WINDOW)
	add_child(_window)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", ScreenLayout.TITLE_BUTTON_GAP)
	_window.add_child(column)
	_title_label = Label.new()
	_title_label.text = TITLE
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", PixelTheme.title_font())
	_title_label.add_theme_font_size_override("font_size", PixelTheme.BIG_TITLE_FONT_SIZE)
	_title_label.add_theme_color_override("font_color", PixelTheme.GOLD)
	column.add_child(_title_label)
	var actions: Array[Callable] = [
		new_match_requested.emit, two_players_requested.emit, open_settings, quit_requested.emit,
	]
	var texts: Array[String] = [NEW_MATCH_TEXT, TWO_PLAYERS_TEXT, SETTINGS_TEXT, QUIT_TEXT]
	for index: int in texts.size():
		_buttons.append(_add_button(column, texts[index], actions[index]))
	_settings_button = _buttons[texts.find(SETTINGS_TEXT)]
	_build_settings(sound)


## Les réglages, comme dans le menu Échap : le plein écran, les volumes (VolumeControls), puis Retour en
## bas. Leur fenêtre prend la place de celle du titre, sans voile : le décor reste aussi clair, et elle
## arrête la souris sur tout l'écran.
func _build_settings(sound: SoundPlayer) -> void:
	_settings_panel = ModalPanel.new(SETTINGS_TEXT, Rect2i(Vector2i.ZERO, ScreenLayout.SCREEN_SIZE))
	_settings_panel.place_at(ScreenLayout.TITLE_WINDOW, ScreenLayout.WINDOW_FRAME_CORNER)
	_settings_panel.set_dimmed(false)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ScreenLayout.TITLE_BUTTON_GAP)
	_settings_panel.content.add_child(column)
	_add_button(column, FULL_SCREEN_TEXT, WindowMode.toggle)
	_volume_controls = VolumeControls.new(sound)
	column.add_child(_volume_controls)
	_settings_panel.add_spacer()
	_back_button = _add_button(_settings_panel.content, BACK_TEXT, close_settings)
	add_child(_settings_panel)


static func _add_button(column: VBoxContainer, text: String, action: Callable) -> Button:
	var added := Button.new()
	added.text = text
	added.custom_minimum_size = Vector2(ScreenLayout.TITLE_BUTTON_SIZE)
	added.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	added.pressed.connect(action)
	column.add_child(added)
	return added
