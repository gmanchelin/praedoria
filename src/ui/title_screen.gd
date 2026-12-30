class_name TitleScreen
extends Control
## L'écran titre (T31), l'entrée du jeu : sur le décor du Marécage et son ambiance (lucioles, brume), le
## titre « Praedoria » en Jacquard 12, puis quatre boutons : Nouvelle partie (l'avant-combat, contre l'IA),
## À deux joueurs (sur le même écran), Réglages (les volumes et le plein écran, comme le menu Échap) et
## Quitter.
##
## T44 : « Nouvelle partie » ouvre le choix du combat, à la place de la fenêtre du titre : un bouton par
## scénario jouable (l'invasion du Grand-Étang, l'embuscade et l'attaque des bandits ; MatchScreen les lui
## donne, avec leurs noms de data/scenarios.csv), puis Retour. Le clavier s'y pose sur le dernier combat
## choisi : Entrée, deux fois, relance le même. T50 : sous les combats, « Équipement » ouvre l'écran
## d'équipement, pour préparer ses héros hors combat (avant une embuscade, où l'on ne change plus rien).
##
## L'écran du match (MatchScreen) le pose par-dessus ses zones et écoute ses signaux : c'est lui qui monte
## la partie, sous la transition de T19, joue la musique d'avant-combat et quitte le jeu. Les boutons font
## le son des boutons, comme tous ceux de l'écran (SoundPlayer.watch_buttons).
##
## La fenêtre du titre et des boutons est centrée sur la dalle du plateau (ScreenLayout.TITLE_WINDOW) :
## l'ambiance ne dessine jamais sur la dalle, rien ne clignote derrière le titre.

## « Nouvelle partie », puis un combat : l'avant-combat de ce scénario, contre l'IA.
signal new_match_requested(scenario_id: String)
## « À deux joueurs » : une partie à deux sur le même écran, aussitôt lancée.
signal two_players_requested
## T50 : « Équipement », dans le choix du combat : préparer ses héros hors combat.
signal equipment_requested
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
## T44 : la fenêtre du choix du combat.
const SCENARIOS_TITLE: String = "Choisir un combat"
## T50 : sous les combats, le bouton qui ouvre l'écran d'équipement (MatchScreen l'écoute). On y prépare ses
## héros avant de choisir un combat : en embuscade, rien ne se change plus sur l'avant-combat.
const EQUIPMENT_TEXT: String = "Équipement"

var _backdrop: TextureRect
var _ambience: TerrainAmbience
var _window: PanelContainer
var _title_label: Label
var _buttons: Array[Button] = []
var _settings_button: Button
var _back_button: Button
var _settings_panel: ModalPanel
var _volume_controls: VolumeControls
## T44 : le choix du combat : sa fenêtre, ses boutons (un par scénario, dans l'ordre donné), leurs
## scénarios, et le dernier choisi.
var _scenario_panel: ModalPanel
var _scenario_column: VBoxContainer
var _scenario_buttons: Array[Button] = []
var _scenario_ids: Array[String] = []
var _last_scenario: int = 0
var _new_match_button: Button
var _scenario_back_button: Button
var _equipment_button: Button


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
	close_scenarios()
	_ambience.show_terrain(CardIds.SWAMP_TERRAIN)
	visible = true
	if is_inside_tree():
		_buttons[0].grab_focus()


## Cache l'écran titre ; son ambiance ne vit plus.
func close() -> void:
	close_settings()
	close_scenarios()
	_ambience.show_terrain("")
	visible = false


## La fenêtre des réglages : les volumes à jour, puis ouverte à la place de celle du titre. Les boutons
## du titre, cachés, ne gardent pas le clavier (Entrée lancerait une partie ou quitterait le jeu depuis
## les réglages) : il passe sur « Retour ».
func open_settings() -> void:
	close_scenarios()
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


## T44 : les combats que propose « Nouvelle partie » : leurs scénarios et leurs noms, dans l'ordre.
func set_scenarios(scenario_ids: Array[String], scenario_names: Array[String]) -> void:
	for button: Button in _scenario_buttons:
		_scenario_column.remove_child(button)
		button.queue_free()
	_scenario_buttons.clear()
	_scenario_ids = scenario_ids.duplicate()
	_last_scenario = 0
	for index: int in scenario_ids.size():
		var added: Button = _add_button(_scenario_column, scenario_names[index], _choose_scenario.bind(index))
		_scenario_buttons.append(added)


## T44 : le choix du combat, ouvert à la place de la fenêtre du titre ; le clavier passe sur le dernier
## combat choisi.
func open_scenarios() -> void:
	close_settings()
	_window.visible = false
	_scenario_panel.open()
	if is_inside_tree() and not _scenario_buttons.is_empty():
		_scenario_buttons[_last_scenario].grab_focus()


## Referme le choix du combat : la fenêtre du titre revient, le clavier sur « Nouvelle partie ».
func close_scenarios() -> void:
	if not _scenario_panel.visible:
		return
	_scenario_panel.close()
	_window.visible = true
	if is_inside_tree():
		_new_match_button.grab_focus()


func is_scenario_choice_open() -> bool:
	return _scenario_panel.visible


## Les boutons du choix du combat, un par scénario, dans l'ordre.
func scenario_buttons() -> Array[Button]:
	return _scenario_buttons.duplicate()


func scenario_panel() -> ModalPanel:
	return _scenario_panel


## T50 : « Équipement », dans le choix du combat.
func equipment_button() -> Button:
	return _equipment_button


## T50 : l'écran d'équipement s'est refermé : le clavier revient sur son bouton.
func focus_equipment() -> void:
	if is_inside_tree() and _scenario_panel.visible:
		_equipment_button.grab_focus()


## « Retour », dans le choix du combat.
func scenario_back_button() -> Button:
	return _scenario_back_button


## Lance le combat de ce scénario, comme son bouton.
## Le combat sur lequel le clavier se posera à l'ouverture du choix (celui que joue l'écran).
func remember_scenario(scenario_id: String) -> void:
	var index: int = _scenario_ids.find(scenario_id)
	if index >= 0:
		_last_scenario = index


func choose_scenario(scenario_id: String) -> void:
	var index: int = _scenario_ids.find(scenario_id)
	if index >= 0:
		_choose_scenario(index)


func _choose_scenario(index: int) -> void:
	_last_scenario = index
	new_match_requested.emit(_scenario_ids[index])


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
		open_scenarios, two_players_requested.emit, open_settings, quit_requested.emit,
	]
	var texts: Array[String] = [NEW_MATCH_TEXT, TWO_PLAYERS_TEXT, SETTINGS_TEXT, QUIT_TEXT]
	for index: int in texts.size():
		_buttons.append(_add_button(column, texts[index], actions[index]))
	_settings_button = _buttons[texts.find(SETTINGS_TEXT)]
	_new_match_button = _buttons[texts.find(NEW_MATCH_TEXT)]
	_build_settings(sound)
	_build_scenarios()


## T44 : le choix du combat, bâti comme les réglages : à la place de la fenêtre du titre, sans voile ; un
## bouton par scénario (set_scenarios), puis Retour en bas.
func _build_scenarios() -> void:
	_scenario_panel = ModalPanel.new(SCENARIOS_TITLE, Rect2i(Vector2i.ZERO, ScreenLayout.SCREEN_SIZE))
	_scenario_panel.place_at(ScreenLayout.TITLE_WINDOW, ScreenLayout.WINDOW_FRAME_CORNER)
	_scenario_panel.set_dimmed(false)
	_scenario_column = VBoxContainer.new()
	_scenario_column.add_theme_constant_override("separation", ScreenLayout.TITLE_BUTTON_GAP)
	_scenario_panel.content.add_child(_scenario_column)
	_scenario_panel.add_spacer()
	_equipment_button = _add_button(_scenario_panel.content, EQUIPMENT_TEXT, equipment_requested.emit)
	_scenario_back_button = _add_button(_scenario_panel.content, BACK_TEXT, close_scenarios)
	add_child(_scenario_panel)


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
