extends GutTest
## L'écran titre (T31) : le jeu lancé sans option s'ouvre sur lui, sur le décor du Marécage et son
## ambiance, avec le titre en Jacquard 12 et quatre boutons. Critères : chaque bouton mène où il faut
## (Nouvelle partie à l'avant-combat contre l'IA, À deux joueurs à une partie à deux aussitôt lancée,
## Réglages aux volumes et au plein écran, Quitter hors du jeu) ; les options de la ligne de commande
## sautent l'écran titre, comme les tests et les outils.
##
## Les écrans demandent l'écran titre (opens_on_title) : posés par les tests, ils ne sont pas la scène
## principale. Les animations durent zéro, sauf pour l'ambiance et les transitions.

const SEED: int = 7
const TWO_PLAYERS: String = "--deux-joueurs"

var screen: MatchScreen
var title: TitleScreen
var sound: SoundPlayer
var quits: int = 0


func before_each() -> void:
	quits = 0
	screen = _new_screen(true, 0.0)
	title = screen.title_screen()
	sound = screen.sound_player()


# --- Au lancement ---------------------------------------------------------------------------------


## Le jeu lancé normalement (l'écran est la scène principale) s'ouvre sur l'écran titre, même avec une
## option qui ne demande pas de partie (la trace des sons).
func test_the_game_launched_without_options_opens_on_the_title() -> void:
	assert_true(MatchScreen.launches_on_title(true, PackedStringArray()))
	assert_true(MatchScreen.launches_on_title(true, PackedStringArray([AudioSettings.TRACE_ARGUMENT])))


## Critère : --deux-joueurs et --seed= demandent une partie, qui commence aussitôt.
func test_command_line_options_skip_the_title() -> void:
	assert_false(MatchScreen.launches_on_title(true, PackedStringArray([TWO_PLAYERS])), "à deux")
	assert_false(MatchScreen.launches_on_title(true, PackedStringArray(["--seed=1234"])), "une graine")
	assert_false(
		MatchScreen.launches_on_title(true, PackedStringArray([AudioSettings.TRACE_ARGUMENT, "--seed=5"])), "parmi d'autres"
	)
	assert_eq(MatchScreen.TWO_PLAYERS_ARGUMENT, TWO_PLAYERS)


## Les tests et les outils posent l'écran eux-mêmes, hors de la scène principale : sans écran titre, ils
## arrivent sur l'avant-combat, comme avant T31.
func test_tests_and_tools_skip_the_title() -> void:
	assert_false(MatchScreen.launches_on_title(false, PackedStringArray()))
	var plain: MatchScreen = _new_screen(false, 0.0)
	assert_false(plain.is_title_open())
	assert_true(plain.pre_combat_screen().visible, "l'avant-combat, contre l'IA")


# --- L'écran ----------------------------------------------------------------------------------------


## Le titre « Praedoria » en Jacquard 12 (à un multiple entier de sa taille), puis les quatre boutons ; pas
## encore de partie, ni d'avant-combat.
func test_the_title_screen_shows_the_title_and_four_buttons() -> void:
	assert_true(screen.is_title_open())
	var label: Label = title.title_label()
	assert_eq(label.text, "Praedoria")
	assert_same(label.get_theme_font("font"), PixelTheme.title_font(), "Jacquard 12")
	assert_eq(label.get_theme_font_size("font_size") % PixelTheme.TITLE_FONT_SIZE, 0, "taille native ou multiple")
	var texts: Array[String] = []
	for button: Button in title.buttons():
		texts.append(button.text)
	assert_eq(texts, ["Nouvelle partie", "À deux joueurs", "Réglages", "Quitter"] as Array[String])
	assert_null(screen.game, "pas de partie")
	assert_false(screen.pre_combat_screen().visible)
	assert_true(title.buttons()[0].has_focus(), "Entrée lance une nouvelle partie")


## Le décor du Marécage, à sa taille (640×400), sous l'ambiance, sous la fenêtre du titre.
func test_the_title_is_on_the_swamp_backdrop_under_its_ambience() -> void:
	var backdrop: TextureRect = title.backdrop()
	assert_same(backdrop.texture, ImageLibrary.backdrop(CardIds.SWAMP_TERRAIN))
	assert_eq(Vector2i(backdrop.size), ScreenLayout.BACKDROP_SIZE)
	assert_eq(backdrop.get_index(), 0, "tout au fond")
	assert_eq(title.ambience().get_parent(), title)
	assert_gt(title.ambience().get_index(), backdrop.get_index(), "l'ambiance sur le décor")


## L'ambiance vit sur l'écran titre (lucioles, brume), jamais derrière la fenêtre du titre : elle est
## centrée sur la dalle du plateau, où l'ambiance ne dessine pas.
func test_the_ambience_lives_around_the_title_window() -> void:
	var animated: MatchScreen = _new_screen(true, AnimationSettings.TIME_SCALE)
	var ambience: TerrainAmbience = animated.title_screen().ambience()
	ambience.advance(1.0)
	assert_gt(ambience.fireflies().size(), 0, "des lucioles")
	assert_gt(ambience.mist_sheets().size(), 0, "de la brume")
	var behind: Array[Vector2i] = []
	for pixel: Vector2i in ambience.drawn_pixels():
		if ScreenLayout.TITLE_WINDOW.has_point(pixel):
			behind.append(pixel)
	assert_eq(behind, [] as Array[Vector2i], "rien derrière la fenêtre du titre")


## La fenêtre est centrée sur la dalle du plateau, et posée à son rectangle de ScreenLayout ; ses boutons
## tiennent dedans.
func test_the_window_is_centered_on_the_board_slab() -> void:
	var window: Rect2i = ScreenLayout.TITLE_WINDOW
	assert_true(ScreenLayout.BOARD.encloses(window), "sur la dalle")
	assert_eq(window.get_center(), ScreenLayout.BOARD.get_center(), "centrée")
	await wait_physics_frames(2)
	assert_eq(Rect2i(title.window_rect()), window)
	for button: Button in title.buttons():
		assert_true(Rect2(window).encloses(button.get_global_rect()), button.text)
		assert_eq(Vector2i(button.size), ScreenLayout.TITLE_BUTTON_SIZE, button.text)
	assert_true(Rect2(window).encloses(title.title_label().get_global_rect()), "le titre")


## L'écran titre couvre tout l'écran, le menu compris, et arrête la souris ; seuls l'écran d'équipement (T50)
## et la transition passent devant lui.
func test_the_title_covers_everything_but_the_transition() -> void:
	assert_eq(Vector2i(title.size), ScreenLayout.SCREEN_SIZE)
	assert_eq(title.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_same(title.get_parent(), screen)
	for child: Node in screen.get_children():
		if child is CanvasItem and child != title and child != screen.screen_transition() and child != screen.equipment_screen():
			assert_true(title.is_greater_than(child), "devant %s" % child.name)
	assert_true(screen.equipment_screen().is_greater_than(title), "l'écran d'équipement (T50) s'ouvre devant lui")
	assert_true(screen.screen_transition().is_greater_than(title), "la transition devant lui")


## La musique d'avant-combat, dès l'écran titre.
func test_the_title_plays_the_pre_combat_music() -> void:
	assert_eq(sound.current_music(), SoundTable.Sound.PRE_COMBAT_MUSIC)


# --- Les boutons ------------------------------------------------------------------------------------


## Critère : « Nouvelle partie », puis le premier combat (T44 : l'invasion du Grand-Étang), mène à
## l'avant-combat d'une partie contre l'IA ; la musique d'avant-combat continue, sans repartir du début.
func test_new_match_leads_to_the_pre_combat_against_the_ai() -> void:
	var before: int = sound.played.count(SoundTable.Sound.PRE_COMBAT_MUSIC)
	title.buttons()[0].pressed.emit()
	assert_true(title.is_scenario_choice_open(), "le choix du combat")
	assert_null(screen.game)
	title.scenario_buttons()[0].pressed.emit()
	assert_eq(screen.scenario_id, MatchFactory.POC_SCENARIO)
	assert_false(screen.is_title_open())
	assert_true(screen.pre_combat_screen().visible, "l'avant-combat")
	assert_not_null(screen.ai, "contre l'IA")
	assert_eq(screen.ai_player_index, MatchScreen.TOP_PLAYER, "l'IA joue les Oiseaux")
	assert_null(screen.game, "le joueur lance le combat")
	assert_eq(sound.current_music(), SoundTable.Sound.PRE_COMBAT_MUSIC)
	assert_eq(sound.played.count(SoundTable.Sound.PRE_COMBAT_MUSIC), before, "la même musique continue")
	screen.pre_combat_screen().launch()
	assert_not_null(screen.game, "le combat se lance")
	assert_eq(sound.current_music(), SoundTable.Sound.BATTLE_MUSIC)


## Critère : « À deux joueurs » lance aussitôt une partie à deux sur le même écran, sans avant-combat.
func test_two_players_launches_a_two_player_match_at_once() -> void:
	title.buttons()[1].pressed.emit()
	assert_false(screen.is_title_open())
	assert_false(screen.pre_combat_screen().visible)
	assert_null(screen.ai, "pas d'IA")
	assert_eq(screen.ai_player_index, MatchScreen.NO_AI)
	assert_not_null(screen.game)
	assert_ne(screen.game.state.phase, MatchState.Phase.NOT_STARTED, "le match a commencé")
	assert_eq(sound.current_music(), SoundTable.Sound.BATTLE_MUSIC)
	for button: Button in title.buttons():
		assert_false(button.has_focus(), "Entrée ne presse plus %s pendant la partie" % button.text)


## Critère : « Réglages » ouvre les volumes et le plein écran du menu Échap ; un cran change le volume
## aussitôt ; « Retour » referme.
func test_settings_open_the_volumes_and_the_full_screen() -> void:
	title.buttons()[2].pressed.emit()
	assert_true(title.is_settings_open())
	assert_true(screen.is_title_open(), "toujours sur l'écran titre")
	var controls: VolumeControls = title.volume_controls()
	assert_true(controls.is_visible_in_tree())
	var full_screen: Button = title.button(TitleScreen.FULL_SCREEN_TEXT)
	assert_not_null(full_screen)
	assert_true(full_screen.is_visible_in_tree())
	assert_has(MatchScreen.MENU_ITEMS, TitleScreen.FULL_SCREEN_TEXT, "le même bouton que le menu")
	# Sans affichage, le plein écran ne change rien (WindowMode) : le bouton ne casse rien.
	full_screen.pressed.emit()
	controls.down_button(SoundPlayer.Bus.MUSIC).pressed.emit()
	assert_eq(sound.volume_level(SoundPlayer.Bus.MUSIC), AudioSettings.DEFAULT_MUSIC_LEVEL - 1)
	assert_eq(controls.level_text(SoundPlayer.Bus.MUSIC), "%d/%d" % [AudioSettings.DEFAULT_MUSIC_LEVEL - 1, AudioSettings.MAX_LEVEL])
	title.button(TitleScreen.BACK_TEXT).pressed.emit()
	assert_false(title.is_settings_open())
	assert_true(title.buttons()[2].is_visible_in_tree(), "les boutons du titre reviennent")


## La fenêtre des réglages prend la place de celle du titre, sans voile sur le décor, et arrête la souris
## sur tout l'écran ; ses boutons y tiennent.
func test_the_settings_window_takes_the_place_of_the_title_window() -> void:
	title.open_settings()
	await wait_physics_frames(2)
	var panel: ModalPanel = title.settings_panel()
	assert_eq(Rect2i(panel.box_rect()), ScreenLayout.TITLE_WINDOW)
	assert_false(panel.is_dimmed())
	assert_eq(Vector2i(panel.size), ScreenLayout.SCREEN_SIZE)
	assert_eq(panel.mouse_filter, Control.MOUSE_FILTER_STOP)
	for text: String in [TitleScreen.FULL_SCREEN_TEXT, TitleScreen.BACK_TEXT]:
		assert_true(panel.box_rect().encloses(title.button(text).get_global_rect()), text)
	assert_true(panel.box_rect().encloses(title.volume_controls().get_global_rect()), "les volumes")


## Sous les réglages, les boutons du titre sont cachés et n'ont plus le clavier : Entrée n'y lance pas une
## partie et n'y quitte pas le jeu. Le clavier est sur « Retour », puis revient sur « Réglages ».
func test_the_title_buttons_are_out_of_reach_under_the_settings() -> void:
	title.buttons()[2].pressed.emit()
	for button: Button in title.buttons():
		assert_false(button.is_visible_in_tree(), "%s caché sous les réglages" % button.text)
		assert_false(button.has_focus(), button.text)
	assert_true(title.button(TitleScreen.BACK_TEXT).has_focus(), "le clavier sur Retour")
	_press_escape()
	assert_true(title.buttons()[2].is_visible_in_tree(), "les boutons du titre reviennent")
	assert_true(title.buttons()[2].has_focus(), "le clavier sur Réglages")
	_press_escape()
	assert_true(title.buttons()[2].has_focus(), "Échap, réglages fermés, ne déplace pas le clavier")


## Rouvert depuis une partie avec ses réglages restés ouverts, l'écran titre montre sa fenêtre, le
## clavier sur « Nouvelle partie ».
func test_the_title_reopens_on_its_own_window() -> void:
	title.open_settings()
	title.choose_scenario(MatchFactory.POC_SCENARIO)
	screen.open_title()
	assert_false(title.is_settings_open())
	assert_true(title.buttons()[0].is_visible_in_tree())
	assert_true(title.buttons()[0].has_focus())


## Les réglages montrent les volumes du moment, même changés ailleurs (le menu Échap).
func test_settings_show_the_current_volumes() -> void:
	sound.step_volume(SoundPlayer.Bus.EFFECTS, -3)
	title.buttons()[2].pressed.emit()
	assert_eq(title.volume_controls().level_text(SoundPlayer.Bus.EFFECTS), "7/10")


## Critère : « Quitter » ferme le jeu.
func test_quit_quits_the_game() -> void:
	title.buttons()[3].pressed.emit()
	assert_eq(quits, 1)


## Les boutons de l'écran titre font le son des boutons.
func test_the_title_buttons_make_the_button_sound() -> void:
	sound.played.clear()
	title.buttons()[2].pressed.emit()
	assert_has(sound.played, SoundTable.Sound.BUTTON)


# --- Le clavier ---------------------------------------------------------------------------------------


## Échap ferme les réglages ; sur l'écran titre, il n'ouvre jamais le menu du match.
func test_escape_closes_the_settings_and_never_opens_the_menu() -> void:
	title.open_settings()
	_press_escape()
	assert_false(title.is_settings_open(), "Échap ferme les réglages")
	_press_escape()
	assert_false(screen.is_menu_open(), "pas de menu sur l'écran titre")
	assert_true(screen.is_title_open())


# --- Le retour à l'écran titre ----------------------------------------------------------------------------


## Le menu (Échap) ramène à l'écran titre : la partie s'arrête, la musique d'avant-combat repart ;
## « Nouvelle partie » y joue de nouveau contre l'IA, même après une partie à deux.
func test_the_menu_leads_back_to_the_title() -> void:
	title.buttons()[1].pressed.emit()
	assert_null(screen.ai, "une partie à deux")
	screen.open_menu()
	_menu_button("Écran titre").pressed.emit()
	assert_true(screen.is_title_open())
	assert_false(screen.is_menu_open())
	assert_null(screen.game, "la partie s'est arrêtée")
	assert_eq(sound.current_music(), SoundTable.Sound.PRE_COMBAT_MUSIC)
	title.buttons()[0].pressed.emit()
	title.scenario_buttons()[0].pressed.emit()
	assert_not_null(screen.ai, "de nouveau contre l'IA")
	assert_true(screen.pre_combat_screen().visible)


## Le menu garde « Quitter le jeu » en dernier, les volumes juste avant ; « Écran titre » suit
## « Nouvelle partie ».
func test_the_menu_has_the_title_after_new_match() -> void:
	var items: Array[String] = MatchScreen.MENU_ITEMS
	assert_eq(items.find("Écran titre"), items.find("Nouvelle partie") + 1)
	assert_eq(items[items.size() - 1], "Quitter le jeu")


# --- Les transitions ----------------------------------------------------------------------------------


## Les transitions de T19 : l'écran titre se défait sur l'avant-combat, monté aussitôt dessous.
func test_new_match_dissolves_the_title_over_the_pre_combat() -> void:
	var animated: MatchScreen = _new_screen(true, AnimationSettings.TIME_SCALE)
	animated.screen_transition().snapshot_source = _snapshot
	assert_false(animated.screen_transition().is_active(), "rien avant le clic")
	animated.title_screen().buttons()[0].pressed.emit()
	assert_false(animated.screen_transition().is_active(), "le choix du combat s'ouvre sans transition")
	animated.title_screen().scenario_buttons()[0].pressed.emit()
	assert_true(animated.screen_transition().is_active(), "l'écran titre se défait")
	assert_false(animated.is_title_open())
	assert_true(animated.pre_combat_screen().visible, "l'avant-combat est déjà dessous")


## « À deux joueurs » et le retour à l'écran titre passent aussi par la transition.
func test_two_players_and_the_way_back_dissolve_too() -> void:
	var animated: MatchScreen = _new_screen(true, AnimationSettings.TIME_SCALE)
	var transition: ScreenTransition = animated.screen_transition()
	transition.snapshot_source = _snapshot
	animated.title_screen().buttons()[1].pressed.emit()
	assert_true(transition.is_active(), "vers la partie à deux")
	assert_not_null(animated.game)
	transition.clear()
	animated.open_menu()
	for button: Button in animated.find_children("*", "Button", true, false):
		if button.text == "Écran titre":
			button.pressed.emit()
	assert_true(transition.is_active(), "vers l'écran titre")
	assert_true(animated.is_title_open())


# --- Outils -------------------------------------------------------------------------------------------


func _new_screen(on_title: bool, time_scale: float) -> MatchScreen:
	var created: MatchScreen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	created.log_directory = ""
	created.settings_path = ""
	created.animation_time_scale = time_scale
	created.opens_on_title = on_title
	created.quit_game = func() -> void: quits += 1
	add_child_autofree(created)
	return created


func _menu_button(text: String) -> Button:
	for found: Node in screen.find_children("*", "Button", true, false):
		var button: Button = found as Button
		if button.text == text and button.is_visible_in_tree():
			return button
	return null


## Une capture de l'écran : une image unie, à la taille de l'écran.
func _snapshot() -> Image:
	var image := Image.create(ScreenLayout.SCREEN_SIZE.x, ScreenLayout.SCREEN_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(PixelTheme.OUTLINE)
	return image


func _press_escape() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)
