extends GutTest
## ImageLibrary : les images du jeu sont des données, retrouvées par leur nom dans data/images/ (T14,
## docs/ART.md). Une image qui manque est remplacée par une image provisoire de la bonne taille, sans
## erreur ; une image déposée, même pas encore importée par Godot, est lue telle quelle.

## Un dossier d'images à part, vide au départ : les tests y déposent leurs fichiers.
const TEST_ROOT: String = "user://test_image_library/"
## La couleur des images déposées par les tests : on reconnaît le fichier lu.
const DROPPED_COLOR: Color = Color8(250, 220, 118)
const ORACLE_PORTRAIT: String = "res://data/images/praedoria-art/portrait_crapaud_oracle.png"


func before_each() -> void:
	_remove_test_root()
	DirAccess.make_dir_recursive_absolute(TEST_ROOT)
	ImageLibrary.root = TEST_ROOT
	ImageLibrary.clear_cache()


func after_each() -> void:
	_remove_test_root()
	ImageLibrary.root = ImageLibrary.DEFAULT_ROOT
	ImageLibrary.clear_cache()


func test_each_player_has_the_frames_of_their_people() -> void:
	assert_eq(ImageLibrary.people_of_player(0), ImageLibrary.BATRACHIANS)
	assert_eq(ImageLibrary.people_of_player(1), ImageLibrary.BIRDS)
	assert_eq(ImageLibrary.people_of_player(-1), ImageLibrary.NEUTRAL, "une carte sans joueur : neutre")


## Le dossier est vide : chaque image est provisoire, à la taille de l'image attendue, et son fichier
## est noté comme manquant.
func test_a_missing_image_is_replaced_by_a_placeholder_of_the_right_size() -> void:
	for expected: Array in _conventions():
		var path: String = expected[0]
		var texture: Texture2D = (expected[1] as Callable).call()
		var size: Vector2i = expected[2]
		assert_true(ImageLibrary.is_placeholder(texture), "%s manque : image provisoire" % path)
		assert_eq(Vector2i(texture.get_size()), size, "%s : la taille de l'image attendue" % path)
		assert_has(ImageLibrary.missing_paths(), TEST_ROOT + path)


## Déposer le fichier suffit : il est retrouvé par son nom, sans être importé par Godot.
func test_an_image_dropped_in_the_folder_is_found_by_its_name() -> void:
	for expected: Array in _conventions():
		_drop_png(expected[0], expected[2])
	ImageLibrary.clear_cache()
	for expected: Array in _conventions():
		var path: String = expected[0]
		var texture: Texture2D = (expected[1] as Callable).call()
		assert_false(ImageLibrary.is_placeholder(texture), "%s est lu" % path)
		assert_eq(texture.get_image().get_pixel(0, 0), DROPPED_COLOR, "%s : l'image déposée" % path)
	assert_eq(ImageLibrary.missing_paths().size(), 0)


## Une image importée par Godot (un .import à côté) se charge comme une ressource.
func test_an_imported_image_is_loaded_as_a_resource() -> void:
	var texture: Texture2D = ImageLibrary.load_or_placeholder(
		ORACLE_PORTRAIT, ScreenLayout.PORTRAIT_SIZE, PlaceholderArt.portrait.bind(ImageLibrary.BATRACHIANS)
	)
	assert_false(ImageLibrary.is_placeholder(texture))
	assert_eq(Vector2i(texture.get_size()), ScreenLayout.PORTRAIT_SIZE)


## Un PNG reçu avec son .import (un git pull), mais pas encore importé sur cette machine : Godot ne
## trouve pas le fichier importé, l'image se lit quand même depuis le PNG au lieu de l'image provisoire.
func test_an_image_whose_import_is_missing_is_read_from_its_file() -> void:
	var relative_path: String = "interface/emplacement.png"
	_drop_png(relative_path, ScreenLayout.SLOT_SIZE)
	var path: String = TEST_ROOT + relative_path
	var import_file := ConfigFile.new()
	import_file.set_value("remap", "importer", "texture")
	import_file.set_value("remap", "type", "CompressedTexture2D")
	import_file.set_value("remap", "path", "res://.godot/imported/absent_du_test_image_library.ctex")
	import_file.set_value("deps", "source_file", path)
	assert_eq(import_file.save(path + ".import"), OK)
	assert_true(ResourceLoader.exists(path, "Texture2D"), "Godot croit l'image importée")
	var texture: Texture2D = ImageLibrary.slot()
	# Godot signale le fichier importé absent (plusieurs lignes d'erreur) : c'est attendu.
	var load_errors: int = 0
	for error: GutTrackedError in get_errors():
		if error.is_engine_error() and (error.contains_text("Failed loading") or error.contains_text("Unable to open")):
			error.handled = true
			load_errors += 1
	assert_gt(load_errors, 0, "Godot a tenté de charger l'image importée")
	assert_false(ImageLibrary.is_placeholder(texture), "le PNG est lu")
	assert_eq(texture.get_image().get_pixel(0, 0), DROPPED_COLOR)


## T26 : l'illustration en scène d'un commandant (112×96) est facultative. Absente, la fonction rend null
## sans la compter parmi les images manquantes (la carte garde alors le portrait sur le fond du peuple) ;
## déposée, elle est lue par son nom.
func test_a_commander_scene_illustration_is_optional_and_found_by_its_name() -> void:
	assert_null(ImageLibrary.commander_illustration("general_batracien"), "pas encore dessinée : null")
	assert_eq(ImageLibrary.missing_paths().size(), 0, "son absence n'est pas une image manquante")
	_drop_png("portraits/general_batracien_illustration.png", ScreenLayout.ART_SIZE)
	assert_null(ImageLibrary.commander_illustration("general_batracien"), "son absence est retenue jusqu'au clear_cache")
	ImageLibrary.clear_cache()
	var texture: Texture2D = ImageLibrary.commander_illustration("general_batracien")
	assert_not_null(texture, "l'illustration déposée est lue")
	assert_eq(Vector2i(texture.get_size()), ScreenLayout.ART_SIZE)
	assert_eq(texture.get_image().get_pixel(0, 0), DROPPED_COLOR)
	assert_same(ImageLibrary.commander_illustration("general_batracien"), texture, "lue une seule fois")


## Une image se lit une fois ; un fichier déposé ensuite est lu après clear_cache.
func test_images_are_read_once_until_the_cache_is_cleared() -> void:
	var first: Texture2D = ImageLibrary.slot()
	assert_same(ImageLibrary.slot(), first, "la même texture")
	assert_eq(ImageLibrary.missing_paths().size(), 1, "un fichier manquant n'est noté qu'une fois")
	_drop_png("interface/emplacement.png", ScreenLayout.SLOT_SIZE)
	assert_true(ImageLibrary.is_placeholder(ImageLibrary.slot()), "pas relu tant que le cache le garde")
	ImageLibrary.clear_cache()
	assert_false(ImageLibrary.is_placeholder(ImageLibrary.slot()))


## Les jetons ont le cadre neutre, quel que soit leur joueur ; les sorts et les commandants des peuples ont
## le leur ; la carte zoomée dont le type tient sur deux lignes, sa variante (T21).
func test_tokens_use_the_neutral_frame_and_spells_and_commanders_their_own() -> void:
	ImageLibrary.card_frame(ImageLibrary.BATRACHIANS, ScreenLayout.CardKind.TOKEN, false)
	ImageLibrary.card_frame(ImageLibrary.BIRDS, ScreenLayout.CardKind.SPELL, true)
	ImageLibrary.card_frame(ImageLibrary.BIRDS, ScreenLayout.CardKind.COMMANDER, false)
	ImageLibrary.card_frame(ImageLibrary.BATRACHIANS, ScreenLayout.CardKind.CARD, true, true)
	ImageLibrary.card_frame(ImageLibrary.BATRACHIANS, ScreenLayout.CardKind.CARD, false, true)
	assert_has(ImageLibrary.missing_paths(), TEST_ROOT + "interface/carte_mini_neutre.png")
	assert_has(ImageLibrary.missing_paths(), TEST_ROOT + "interface/carte_zoom_oiseaux_sort.png")
	assert_has(ImageLibrary.missing_paths(), TEST_ROOT + "interface/carte_mini_oiseaux_commandant.png")
	assert_has(ImageLibrary.missing_paths(), TEST_ROOT + "interface/carte_zoom_batraciens_2lignes.png")
	assert_has(ImageLibrary.missing_paths(), TEST_ROOT + "interface/carte_mini_batraciens.png", "la mini-carte n'a qu'une variante")


## Chaque image provisoire d'une carte a la taille de son image : les planches des statuts selon leur
## nombre d'images, les cases et les cartouches.
func test_card_placeholders_have_their_sizes() -> void:
	for status_name: String in ImageLibrary.STATUS_FRAMES:
		var sheet: Texture2D = ImageLibrary.status_sheet(status_name)
		assert_true(ImageLibrary.is_placeholder(sheet))
		assert_eq(Vector2i(sheet.get_size()), Vector2i(16 * ImageLibrary.STATUS_FRAMES[status_name], 16), status_name)
	assert_eq(Vector2i(ImageLibrary.cost_cell(false).get_size()), Vector2i(10, 10))
	assert_eq(Vector2i(ImageLibrary.cost_cell(true).get_size()), Vector2i(14, 14))
	assert_eq(Vector2i(ImageLibrary.zoom_hp_cell().get_size()), Vector2i(14, 14))
	assert_eq(Vector2i(ImageLibrary.cartouche(ImageLibrary.BIRDS, true).get_size()), Vector2i(59, 20))
	assert_eq(Vector2i(ImageLibrary.cartouche(ImageLibrary.BIRDS, false).get_size()), Vector2i(31, 20))


## Les images provisoires n'ont que deux alphas, 0 et 255 (docs/ART.md) : pas de demi-transparence.
func test_placeholders_have_no_partial_transparency() -> void:
	for expected: Array in _conventions():
		var image: Image = ((expected[1] as Callable).call() as Texture2D).get_image()
		var partial: bool = false
		for y: int in image.get_height():
			for x: int in image.get_width():
				var alpha: float = image.get_pixel(x, y).a
				if alpha > 0.0 and alpha < 1.0:
					partial = true
		assert_false(partial, "%s : alpha 0 ou 255" % expected[0])


# --- Outils -------------------------------------------------------------------------------------------


## Chaque convention de nom (docs/ART.md section 7) : le fichier, l'appel qui le demande, sa taille.
func _conventions() -> Array[Array]:
	var creature: CardData.CardType = CardData.CardType.CREATURE
	var icon := Vector2i(ScreenLayout.ICON_SIZE)
	var window := Vector2i(ScreenLayout.WINDOW_FRAME_SIZE, ScreenLayout.WINDOW_FRAME_SIZE)
	var button := Vector2i(ScreenLayout.BUTTON_FRAME_SIZE, ScreenLayout.BUTTON_FRAME_SIZE)
	return [
		["interface/carte_mini_batraciens.png", ImageLibrary.card_frame.bind(ImageLibrary.BATRACHIANS, ScreenLayout.CardKind.CARD, false), ScreenLayout.CARD_SIZE],
		["interface/carte_zoom_oiseaux.png", ImageLibrary.card_frame.bind(ImageLibrary.BIRDS, ScreenLayout.CardKind.CARD, true), ScreenLayout.BIG_CARD_SIZE],
		["interface/carte_zoom_oiseaux_2lignes.png", ImageLibrary.card_frame.bind(ImageLibrary.BIRDS, ScreenLayout.CardKind.CARD, true, true), ScreenLayout.BIG_CARD_SIZE],
		["interface/carte_mini_batraciens_sort.png", ImageLibrary.card_frame.bind(ImageLibrary.BATRACHIANS, ScreenLayout.CardKind.SPELL, false), ScreenLayout.CARD_SIZE],
		["interface/carte_zoom_batraciens_commandant.png", ImageLibrary.card_frame.bind(ImageLibrary.BATRACHIANS, ScreenLayout.CardKind.COMMANDER, true), ScreenLayout.BIG_CARD_SIZE],
		["interface/carte_zoom_neutre.png", ImageLibrary.card_frame.bind(ImageLibrary.NEUTRAL, ScreenLayout.CardKind.TOKEN, true), ScreenLayout.BIG_CARD_SIZE],
		["interface/carte_dos.png", ImageLibrary.card_back, ScreenLayout.CARD_SIZE],
		["interface/cellules/mini_cout.png", ImageLibrary.cost_cell.bind(false), ScreenLayout.MINI_COST.size],
		["interface/cellules/zoom_pv.png", ImageLibrary.zoom_hp_cell, ScreenLayout.BIG_HP.size],
		["interface/cellules/mini_pv_oiseaux.png", ImageLibrary.mini_cell.bind("pv", ImageLibrary.BIRDS), ScreenLayout.MINI_HP.size],
		["interface/cellules/zoom_portee_neutre.png", ImageLibrary.zoom_badge.bind("portee", ImageLibrary.NEUTRAL), ScreenLayout.BIG_BADGE_SIZE],
		["interface/cellules/cartouche_double_batraciens.png", ImageLibrary.cartouche.bind(ImageLibrary.BATRACHIANS, true), ScreenLayout.BIG_CARTOUCHE_DOUBLE_SIZE],
		["interface/statuts/poison.png", ImageLibrary.status_sheet.bind("poison"), Vector2i(64, 16)],
		["interface/emplacement.png", ImageLibrary.slot, ScreenLayout.SLOT_SIZE],
		["interface/fenetre_cadre.png", ImageLibrary.window_frame, window],
		["interface/bouton_survol.png", ImageLibrary.button.bind("survol"), button],
		["interface/fond_portrait_batraciens.png", ImageLibrary.portrait_backdrop.bind(ImageLibrary.BATRACHIANS), ScreenLayout.ART_SIZE],
		["interface/icones/poison.png", ImageLibrary.icon.bind("poison"), icon],
		["interface/icones/ressource_vide.png", ImageLibrary.icon.bind("ressource_vide"), icon],
		["interface/compteurs/paix_allume.png", ImageLibrary.counter.bind("paix", true), ScreenLayout.COUNTER_SIZE],
		["interface/compteurs/conquete_eteint.png", ImageLibrary.counter.bind("conquete", false), ScreenLayout.COUNTER_SIZE],
		["decors/marecage.png", ImageLibrary.backdrop.bind("marecage"), ScreenLayout.BACKDROP_SIZE],
		["cartes/grenouille_venimeuse.png", ImageLibrary.card_art.bind("grenouille_venimeuse", ImageLibrary.BATRACHIANS, creature), ScreenLayout.ART_SIZE],
		["cartes/grenouille_venimeuse_vignette.png", ImageLibrary.card_thumbnail.bind("grenouille_venimeuse", ImageLibrary.BATRACHIANS, creature), ScreenLayout.THUMBNAIL_SIZE],
		["portraits/general_batracien.png", ImageLibrary.portrait.bind("general_batracien", ImageLibrary.BATRACHIANS), ScreenLayout.PORTRAIT_SIZE],
		["portraits/general_batracien_vignette.png", ImageLibrary.portrait_thumbnail.bind("general_batracien", ImageLibrary.BATRACHIANS), ScreenLayout.THUMBNAIL_SIZE],
	]


## Dépose un PNG uni de cette taille dans le dossier des tests, sans passer par l'import de Godot.
func _drop_png(relative_path: String, size: Vector2i) -> void:
	var path: String = TEST_ROOT + relative_path
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(DROPPED_COLOR)
	assert_eq(image.save_png(ProjectSettings.globalize_path(path)), OK, "PNG écrit : %s" % path)


func _remove_test_root() -> void:
	if DirAccess.dir_exists_absolute(TEST_ROOT):
		_remove_dir(ProjectSettings.globalize_path(TEST_ROOT))


func _remove_dir(path: String) -> void:
	for directory: String in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(directory))
	for file_name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file_name))
	DirAccess.remove_absolute(path)
