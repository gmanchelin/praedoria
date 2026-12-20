extends GutTest
## L'affichage du jeu en pixel art (T14) : un écran de 640×360 pixels natifs, agrandi d'un facteur
## entier (×3 en 1080p, des bandes noires sinon), sans filtrage, dans une fenêtre de 1280×720 au
## lancement ; F11 bascule vers le plein écran. Les réglages vivent dans project.godot : ces tests les
## lisent.

## Le réglage du filtre : 0 « Nearest », 1 « Linear » (celui de Godot par défaut).
const NEAREST_FILTER_SETTING: int = 0
## Le réglage de la position de la fenêtre au lancement : 1 « Center of Primary Screen » (le défaut).
const CENTRE_OF_PRIMARY_SCREEN: int = 1


func test_the_screen_is_640_by_360_native_pixels() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), ScreenLayout.SCREEN_SIZE.x)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), ScreenLayout.SCREEN_SIZE.y)


## L'écran est agrandi d'un facteur entier, en gardant ses proportions : des bandes noires plutôt
## que des pixels de tailles inégales.
func test_the_screen_is_scaled_by_whole_factors_only() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "viewport")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "keep")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")


func test_pixels_stay_sharp_and_on_the_grid() -> void:
	assert_eq(
		ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"),
		NEAREST_FILTER_SETTING, "pas de flou : chaque pixel reste un carré net"
	)
	assert_true(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"))
	assert_true(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel"))


## Le jeu s'ouvre en fenêtre (demande de Gabriel, le 20 décembre), centrée sur l'écran.
func test_the_game_starts_in_a_centred_1280_by_720_window() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/mode"), DisplayServer.WINDOW_MODE_WINDOWED)
	assert_eq(ProjectSettings.get_setting("display/window/size/window_width_override"), WindowMode.WINDOWED_SIZE.x)
	assert_eq(ProjectSettings.get_setting("display/window/size/window_height_override"), WindowMode.WINDOWED_SIZE.y)
	assert_eq(
		ProjectSettings.get_setting("display/window/size/initial_position_type"), CENTRE_OF_PRIMARY_SCREEN,
		"la fenêtre s'ouvre au centre de l'écran principal"
	)


## La fenêtre fait deux fois l'écran natif : l'agrandissement entier reste net.
func test_the_window_is_a_whole_multiple_of_the_screen() -> void:
	assert_eq(WindowMode.WINDOWED_SIZE, ScreenLayout.SCREEN_SIZE * 2)


## Sans écran (les tests, les simulations), F11 ne fait rien et ne plante pas.
func test_toggling_the_window_does_nothing_without_a_display() -> void:
	if DisplayServer.get_name() != "headless":
		pass_test("lancé avec un écran : rien à vérifier ici")
		return
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	WindowMode.toggle()
	assert_eq(DisplayServer.window_get_mode(), mode)
