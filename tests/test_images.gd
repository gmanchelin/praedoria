extends GutTest
## Les images du jeu (T18a, T18b, T19 ; docs/ART.md) : chaque image d'interface que demande le code existe, à
## sa taille ; chaque image déposée dans data/images/ a la taille de son genre, deux alphas seulement
## (0 et 255) et les seules couleurs de la palette (docs/art/praedoria.gpl). Les illustrations des
## personnages qui manquent encore sont listées en avertissement.

const IMAGES_ROOT: String = "res://data/images/"
const PALETTE_PATH: String = "res://docs/art/praedoria.gpl"
## Les dossiers d'images vérifiés pixel par pixel.
const CHECKED_FOLDERS: Array[String] = ["interface", "decors", "cartes", "portraits", "particules"]
const DECK_PATHS: Array[String] = ["res://data/deck_batrachians.csv", "res://data/deck_birds.csv"]
const TOKENS_PATH: String = "res://data/tokens.csv"
const COMMANDERS_PATH: String = "res://data/commanders.csv"
## Les emblèmes des peuples (16×16) : livrés avec l'interface, pas encore affichés.
const EMBLEM_SIZE: Vector2i = Vector2i(16, 16)
## La taille de chaque genre d'image, par motif de chemin (le premier motif qui correspond l'emporte).
const SIZE_RULES: Array[Array] = [
	["interface/icones/*.png", ScreenLayout.ICON_SIZE],
	["interface/compteurs/*.png", ScreenLayout.COUNTER_SIZE],
	["interface/cellules/mini_*.png", ScreenLayout.MINI_COST.size],
	["interface/cellules/zoom_cout.png", ScreenLayout.BIG_COST.size],
	["interface/cellules/zoom_pv.png", ScreenLayout.BIG_HP.size],
	["interface/cellules/zoom_*.png", ScreenLayout.BIG_BADGE_SIZE],
	["interface/cellules/cartouche_double_*.png", ScreenLayout.BIG_CARTOUCHE_DOUBLE_SIZE],
	["interface/cellules/cartouche_simple_*.png", ScreenLayout.BIG_CARTOUCHE_SINGLE_SIZE],
	["interface/statuts/poison.png", ScreenLayout.STATUS_MARKER_SIZE * Vector2i(4, 1)],
	["interface/statuts/hemorragie.png", ScreenLayout.STATUS_MARKER_SIZE * Vector2i(4, 1)],
	["interface/statuts/*.png", ScreenLayout.STATUS_MARKER_SIZE],
	["interface/carte_zoom_*.png", ScreenLayout.BIG_CARD_SIZE],
	["interface/carte_mini_*.png", ScreenLayout.CARD_SIZE],
	["interface/carte_dos.png", ScreenLayout.CARD_SIZE],
	["interface/emplacement*.png", ScreenLayout.SLOT_SIZE],
	["interface/fenetre_cadre.png", Vector2i(ScreenLayout.WINDOW_FRAME_SIZE, ScreenLayout.WINDOW_FRAME_SIZE)],
	["interface/bouton_*.png", Vector2i(ScreenLayout.BUTTON_FRAME_SIZE, ScreenLayout.BUTTON_FRAME_SIZE)],
	["interface/panneau_texte.png", Vector2i(ScreenLayout.TEXT_PANEL_SIZE, ScreenLayout.TEXT_PANEL_SIZE)],
	["interface/bandeau_phase.png", ScreenLayout.PHASE_BAND_FRAME_SIZE],
	["interface/fond_portrait_*.png", ScreenLayout.ART_SIZE],
	["interface/embleme_*.png", EMBLEM_SIZE],
	["decors/*.png", ScreenLayout.BACKDROP_SIZE],
	["cartes/*_vignette.png", ScreenLayout.THUMBNAIL_SIZE],
	["cartes/*.png", ScreenLayout.ART_SIZE],
	["portraits/*_vignette.png", ScreenLayout.THUMBNAIL_SIZE],
	["portraits/*_illustration.png", ScreenLayout.ART_SIZE],
	["portraits/*.png", ScreenLayout.PORTRAIT_SIZE],
	["particules/" + ParticleSettings.FEATHER_SHEET, ParticleSettings.FEATHER_FRAME_SIZE * Vector2i(ParticleSettings.FEATHER_FRAMES, ParticleSettings.FEATHER_PLUMAGES)],
	["particules/" + ParticleSettings.BUBBLE_SHEET, ParticleSettings.BUBBLE_FRAME_SIZE * Vector2i(ParticleSettings.BUBBLE_FRAMES, 1)],
	["particules/" + ParticleSettings.FIREFLY_SHEET, ParticleSettings.FIREFLY_FRAME_SIZE * Vector2i(ParticleSettings.FIREFLY_FRAMES, 1)],
]
## Une illustration de personnage qui manque n'est qu'un avertissement tant que tous les personnages ne
## sont pas dessinés (T18b). Passer à true pour qu'elle fasse échouer la suite : rien d'autre à changer.
const MISSING_CHARACTER_ART_FAILS: bool = false
const ICON_NAMES: Array[String] = [
	"attaque", "defense", "pv", "portee", "ressource", "ressource_vide", "vol", "poison", "hemorragie", "engage",
	"journal", "reglages", "verrou",
]
const COUNTER_NAMES: Array[String] = ["paix", "conquete"]
const BUTTON_STATES: Array[String] = ["normal", "survol", "appuye", "desactive"]
## Les cases de la mini-carte par peuple, et les pastilles de la carte zoomée (T21).
const MINI_CELLS: Array[String] = ["pv", "attaque", "defense", "portee"]
const ZOOM_BADGES: Array[String] = ["attaque", "defense", "portee"]
## Les genres de cadre de chaque peuple, et le suffixe de leur fichier (le neutre : la carte d'un jeton).
const FRAME_KINDS: Dictionary[String, ScreenLayout.CardKind] = {
	"": ScreenLayout.CardKind.CARD, "_sort": ScreenLayout.CardKind.SPELL, "_commandant": ScreenLayout.CardKind.COMMANDER,
}
## Les groupes brun-roux de la palette (un morceau du titre de leur ligne « # Groupe : ») : le roux, le bois
## et le cuir, les peaux brune et orange des crapauds. Aucun ne va sur les cartes des Oiseaux (T25).
const RUSSET_GROUPS: Array[String] = ["Roux", "bois et cuir", "peau brune", "peau orange"]
## T28 : les teintes, en degrés, d'un violet (Magie 2 : 263°, Violet 4 : 252°, Laque 4 : 272°) et d'un vert
## (Roseau 4 : 61°, PV 2 : 126°) ; une couleur compte si sa saturation et sa clarté atteignent VIVID_MIN.
const VIOLET_HUES: Vector2 = Vector2(240.0, 330.0)
const GREEN_HUES: Vector2 = Vector2(55.0, 170.0)
const VIVID_MIN: float = 0.2
const FULL_TURN_DEGREES: float = 360.0


func before_each() -> void:
	ImageLibrary.root = ImageLibrary.DEFAULT_ROOT
	ImageLibrary.clear_cache()


func after_each() -> void:
	ImageLibrary.clear_cache()


## Chaque image d'interface que le code demande (cadres, dos, emplacement, fenêtre, boutons, icônes,
## compteurs, cases, décor) est un vrai fichier, pas une image provisoire, à la taille attendue.
func test_every_interface_image_exists_at_its_size() -> void:
	for expected: Array in _interface_conventions():
		var relative_path: String = expected[0]
		var texture: Texture2D = (expected[1] as Callable).call()
		assert_false(ImageLibrary.is_placeholder(texture), "%s manque" % relative_path)
		var image: Image = _load_png(relative_path)
		if image == null:
			fail_test("%s : fichier illisible" % relative_path)
			continue
		assert_eq(image.get_size(), expected[2] as Vector2i, "%s : taille" % relative_path)


## Toute image de data/images/{interface,decors,cartes,portraits,particules} a la taille de son genre, des pixels
## opaques ou transparents (jamais à demi) et les seules couleurs de la palette.
func test_every_image_has_its_size_two_alphas_and_only_palette_colors() -> void:
	var palette: Dictionary[int, bool] = _palette()
	assert_gt(palette.size(), 0, "palette lue : %s" % PALETTE_PATH)
	var checked: int = 0
	for folder: String in CHECKED_FOLDERS:
		for relative_path: String in _png_files(folder):
			assert_eq(_problems(relative_path, palette), [] as Array[String], relative_path)
			checked += 1
	assert_gt(checked, 0, "des images vérifiées")


## Dans chaque cadre zoomé, la zone du texte du nom (ScreenLayout.big_name_text du genre du cadre) est
## unie, ligne par ligne, des capitales au bas du bandeau : le nom qui défile ne passe jamais sur un lien,
## un rivet ou le coin de métal. Seuls les accents des capitales montent au-dessus. Le genre se lit dans
## le nom du fichier : _sort, _commandant, et le cadre neutre est celui des jetons.
func test_the_name_text_area_is_plain_in_every_zoomed_frame() -> void:
	var frames: Array[String] = []
	for relative_path: String in _png_files("interface"):
		if relative_path.get_file().begins_with("carte_zoom_"):
			frames.append(relative_path)
	assert_eq(frames.size(), 14, "les cadres zoomés : 3 genres par peuple et le neutre, sur une ligne ou deux")
	for relative_path: String in frames:
		var area: Rect2i = ScreenLayout.big_name_text(_frame_kind(relative_path))
		var image: Image = _load_png(relative_path)
		for y: int in range(area.position.y + PixelTheme.CAPITAL_TOP, area.end.y):
			var row: Color = image.get_pixel(area.position.x, y)
			for x: int in range(area.position.x, area.end.x):
				if image.get_pixel(x, y) != row:
					fail_test("%s : le nom passerait sur un détail du cadre en (%d, %d)" % [relative_path, x, y])
					break


## Dans chaque cadre zoomé, les lignes du type (une ou deux selon la variante) sont unies elles aussi :
## le type et la race s'y lisent sans rien croiser.
func test_the_type_lines_are_plain_in_every_zoomed_frame() -> void:
	var checked: int = 0
	for relative_path: String in _png_files("interface"):
		var file: String = relative_path.get_file()
		if not file.begins_with("carte_zoom_"):
			continue
		var two_lines: bool = file.ends_with("_2lignes.png")
		var image: Image = _load_png(relative_path)
		for index: int in (2 if two_lines else 1):
			var area: Rect2i = ScreenLayout.big_type_line(index, two_lines)
			var reference: Color = image.get_pixel(area.position.x, area.position.y + PixelTheme.CAPITAL_TOP)
			for y: int in range(area.position.y + PixelTheme.CAPITAL_TOP, area.position.y + PixelTheme.CAPITAL_TOP + PixelTheme.CAPITAL_HEIGHT):
				for x: int in range(area.position.x, area.end.x):
					if image.get_pixel(x, y) != reference:
						fail_test("%s : la ligne %d du type passerait sur un détail en (%d, %d)" % [relative_path, index, x, y])
						return
			checked += 1
	assert_eq(checked, 7 * 3, "les lignes du type des 14 cadres zoomés : une ou deux")


## Un seul dos de carte (bible, section 6) : les deux peuples montrent le même, qui existe vraiment.
func test_both_peoples_share_the_same_card_back() -> void:
	assert_true(FileAccess.file_exists(IMAGES_ROOT + "interface/carte_dos.png"), "le dos unique existe")
	for people: String in [ImageLibrary.BATRACHIANS, ImageLibrary.BIRDS]:
		assert_false(FileAccess.file_exists(IMAGES_ROOT + "interface/carte_dos_%s.png" % people), "plus de dos par peuple")
	var back: Texture2D = ImageLibrary.card_back()
	assert_false(ImageLibrary.is_placeholder(back))
	var image: Image = _load_png("interface/carte_dos.png")
	assert_eq(image.get_size(), ScreenLayout.CARD_SIZE)


## T25 : les cartes des Oiseaux sont d'acier clair liseré de rouge, en noir et blanc (bible, sections 1 et 6),
## sans aucun brun-roux : ni leurs cadres, ni leurs cartouches, ni leur emblème, ni leur fond de portrait, ni
## leurs images provisoires. Les cases des stats suivent le code couleur commun aux deux peuples (le coût
## orange clair, l'éclat de l'attaque) : elles ne comptent pas.
func test_the_birds_cards_have_no_russet() -> void:
	var russet: Dictionary[int, bool] = _palette_groups(RUSSET_GROUPS)
	assert_gt(russet.size(), 0, "les couleurs brun-roux de la palette")
	var checked: int = 0
	for relative_path: String in _png_files("interface"):
		var file: String = relative_path.get_file()
		if not file.contains("_" + ImageLibrary.BIRDS):
			continue
		if relative_path.begins_with("interface/cellules/") and not file.begins_with("cartouche_"):
			continue
		assert_eq(_colors_among(_load_png(relative_path), russet), 0, "%s : du brun-roux" % relative_path)
		checked += 1
	assert_eq(checked, 13, "les 9 cadres (3 mini-cartes, 6 zoomés), les 2 cartouches, l'emblème et le fond de portrait")
	var art: Image = PlaceholderArt.illustration(ScreenLayout.ART_SIZE, ImageLibrary.BIRDS, CardData.CardType.CREATURE, "")
	assert_eq(_colors_among(art, russet), 0, "l'illustration provisoire d'un Oiseau")
	assert_eq(_colors_among(PlaceholderArt.portrait(ImageLibrary.BIRDS), russet), 0, "le portrait provisoire d'un Oiseau")


## Les marqueurs de statut animés : chaque image de leur planche a des pixels opaques, deux images qui se
## suivent diffèrent (l'animation se voit), et le cycle de AnimationSettings ne demande que des images
## qui existent.
func test_the_status_sheets_hold_every_frame_of_their_cycle() -> void:
	for status_name: String in ImageLibrary.STATUS_FRAMES:
		var frames: int = ImageLibrary.STATUS_FRAMES[status_name]
		var image: Image = _load_png("interface/statuts/%s.png" % status_name)
		assert_eq(image.get_size(), ScreenLayout.STATUS_MARKER_SIZE * Vector2i(frames, 1), status_name)
		var cycle: Array = AnimationSettings.STATUS_CYCLES.get(status_name, [0])
		for frame: Variant in cycle:
			assert_lt(int(frame), frames, "%s : l'image %d existe" % [status_name, frame])
		var previous: Image = null
		for index: int in frames:
			var marker: Image = image.get_region(Rect2i(Vector2i(index * ScreenLayout.STATUS_MARKER_SIZE.x, 0), ScreenLayout.STATUS_MARKER_SIZE))
			assert_false(marker.is_invisible(), "%s : image %d" % [status_name, index])
			if previous != null:
				assert_ne(marker.get_data(), previous.get_data(), "%s : l'image %d change" % [status_name, index])
			previous = marker
	assert_true(AnimationSettings.STATUS_CYCLES.has(CardFace.POISON_ICON), "le poison s'anime")
	assert_true(AnimationSettings.STATUS_CYCLES.has(CardFace.HEMORRHAGE_ICON), "l'hémorragie s'anime")


## Critère T28 : le poison est vert partout, comme son icône et ses bulles de particules. Aucun pixel
## violet dans son icône (mini-carte), dans chaque image de son marqueur animé (carte zoomée), dans ses
## bulles, ni dans leurs images provisoires ; chacune a du vert. L'éclair et le chiffre du poison ne sont
## pas violets non plus.
func test_the_poison_is_green_everywhere() -> void:
	var images: Dictionary[String, Image] = {
		"interface/icones/poison.png": _load_png("interface/icones/poison.png"),
		"interface/statuts/poison.png": _load_png("interface/statuts/poison.png"),
		ParticleSettings.SHEETS_FOLDER + ParticleSettings.BUBBLE_SHEET: _load_png(ParticleSettings.SHEETS_FOLDER + ParticleSettings.BUBBLE_SHEET),
		"icône provisoire": PlaceholderArt.icon(CardFace.POISON_ICON),
		"marqueur provisoire": PlaceholderArt.status_sheet(CardFace.POISON_ICON, ImageLibrary.STATUS_FRAMES[CardFace.POISON_ICON]),
	}
	for image_name: String in images:
		var image: Image = images[image_name]
		assert_not_null(image, image_name)
		if image == null:
			continue
		var violet: Array[Vector2i] = []
		var green: int = 0
		for y: int in image.get_height():
			for x: int in image.get_width():
				var color: Color = image.get_pixel(x, y)
				if color.a == 0.0:
					continue
				if _is_violet(color):
					violet.append(Vector2i(x, y))
				elif _is_green(color):
					green += 1
		assert_eq(violet, [] as Array[Vector2i], "%s : aucun pixel violet" % image_name)
		assert_gt(green, 0, "%s : du vert" % image_name)
	for color: Color in [AnimationSettings.POISON_COLOR, AnimationSettings.POISON_TEXT_COLOR]:
		assert_false(_is_violet(color), "la teinte du poison %s" % color)
		assert_true(_is_green(color), "la teinte du poison %s" % color)


## Les illustrations (grande et vignette) de chaque carte des deux decks et du jeton, les portraits
## (et vignettes) des quatre commandants : celles qui manquent sont listées, sans faire échouer la suite
## (voir MISSING_CHARACTER_ART_FAILS).
func test_missing_character_art_is_listed() -> void:
	var expected: Array[String] = _character_art_paths()
	assert_gt(expected.size(), 0, "des personnages à dessiner")
	var missing: Array[String] = []
	for relative_path: String in expected:
		if not FileAccess.file_exists(IMAGES_ROOT + relative_path):
			missing.append(relative_path)
	_report_missing_character_art(missing)


## Les planches des particules (T19) existent, et chacune de leurs images a au moins un pixel opaque : une
## particule n'est jamais invisible.
func test_every_particle_sheet_exists_and_no_frame_is_empty() -> void:
	ParticleSprites.clear_cache()
	var sheets: Array[Array] = [
		[ParticleSettings.FEATHER_SHEET, ParticleSettings.FEATHER_FRAME_SIZE, ParticleSettings.FEATHER_FRAMES, ParticleSettings.FEATHER_PLUMAGES],
		[ParticleSettings.BUBBLE_SHEET, ParticleSettings.BUBBLE_FRAME_SIZE, ParticleSettings.BUBBLE_FRAMES, 1],
		[ParticleSettings.FIREFLY_SHEET, ParticleSettings.FIREFLY_FRAME_SIZE, ParticleSettings.FIREFLY_FRAMES, 1],
	]
	for sheet: Array in sheets:
		var relative_path: String = ParticleSettings.SHEETS_FOLDER + sheet[0]
		assert_true(FileAccess.file_exists(IMAGES_ROOT + relative_path), "%s existe" % relative_path)
		for row: int in sheet[3]:
			for index: int in sheet[2]:
				var frame: ParticleSprites.Frame = ParticleSprites.frame(sheet[0], sheet[1], index, row)
				assert_gt(frame.offsets.size(), 0, "%s : image %d de la rangée %d" % [relative_path, index, row])
	ParticleSprites.clear_cache()


## L'écran du match, une fois dessiné, ne demande aucune image d'interface ni de décor provisoire.
func test_the_match_screen_uses_no_placeholder_for_the_interface() -> void:
	var screen: MatchScreen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.settings_path = ""
	screen.animation_time_scale = 0.0
	add_child_autofree(screen)
	screen.start_new_match(7)
	await get_tree().process_frame
	await get_tree().process_frame
	var requested: Array[String] = ImageLibrary.requested_in("interface")
	assert_has(requested, IMAGES_ROOT + "interface/emplacement.png", "l'écran s'est dessiné")
	assert_has(requested, IMAGES_ROOT + "interface/carte_dos.png", "les cartes se sont dessinées")
	assert_eq(ImageLibrary.missing_in("interface"), [] as Array[String], "aucune image d'interface provisoire")
	assert_eq(ImageLibrary.missing_in("decors"), [] as Array[String], "aucun décor provisoire")


# --- Outils -------------------------------------------------------------------------------------------


## Les illustrations de personnages manquantes : un avertissement listé dans la sortie des tests, ou un
## échec si MISSING_CHARACTER_ART_FAILS.
func _report_missing_character_art(missing: Array[String]) -> void:
	if missing.is_empty():
		return
	var message: String = "%d illustration(s) de personnage manquante(s), remplacée(s) par des images provisoires :\n    %s" % [
		missing.size(), "\n    ".join(missing),
	]
	if MISSING_CHARACTER_ART_FAILS:
		fail_test(message)
	else:
		gut.get_logger().warn(message)


## Chaque image d'interface que demande le code : son chemin sous data/images/, l'appel qui la demande,
## sa taille.
func _interface_conventions() -> Array[Array]:
	var conventions: Array[Array] = []
	var peoples: Array[String] = [ImageLibrary.BATRACHIANS, ImageLibrary.BIRDS]
	var two_lines_suffix: Dictionary[bool, String] = {false: "", true: "_2lignes"}
	for people: String in peoples + [ImageLibrary.NEUTRAL]:
		for suffix: String in FRAME_KINDS:
			if people == ImageLibrary.NEUTRAL and suffix != "":
				continue
			var kind: ScreenLayout.CardKind = FRAME_KINDS[suffix]
			if people == ImageLibrary.NEUTRAL:
				kind = ScreenLayout.CardKind.TOKEN
			var mini_path: String = "interface/carte_mini_%s%s.png" % [people, suffix]
			conventions.append([mini_path, ImageLibrary.card_frame.bind(people, kind, false), ScreenLayout.CARD_SIZE])
			for two_lines: bool in [false, true]:
				var zoom_path: String = "interface/carte_zoom_%s%s%s.png" % [people, suffix, two_lines_suffix[two_lines]]
				conventions.append([zoom_path, ImageLibrary.card_frame.bind(people, kind, true, two_lines), ScreenLayout.BIG_CARD_SIZE])
		for cell: String in MINI_CELLS:
			conventions.append(["interface/cellules/mini_%s_%s.png" % [cell, people], ImageLibrary.mini_cell.bind(cell, people), ScreenLayout.MINI_HP.size])
		for badge: String in ZOOM_BADGES:
			conventions.append(["interface/cellules/zoom_%s_%s.png" % [badge, people], ImageLibrary.zoom_badge.bind(badge, people), ScreenLayout.BIG_BADGE_SIZE])
		conventions.append(["interface/cellules/cartouche_double_%s.png" % people, ImageLibrary.cartouche.bind(people, true), ScreenLayout.BIG_CARTOUCHE_DOUBLE_SIZE])
		conventions.append(["interface/cellules/cartouche_simple_%s.png" % people, ImageLibrary.cartouche.bind(people, false), ScreenLayout.BIG_CARTOUCHE_SINGLE_SIZE])
	for people: String in peoples:
		conventions.append(["interface/fond_portrait_%s.png" % people, ImageLibrary.portrait_backdrop.bind(people), ScreenLayout.ART_SIZE])
	conventions.append(["interface/carte_dos.png", ImageLibrary.card_back, ScreenLayout.CARD_SIZE])
	conventions.append(["interface/cellules/mini_cout.png", ImageLibrary.cost_cell.bind(false), ScreenLayout.MINI_COST.size])
	conventions.append(["interface/cellules/zoom_cout.png", ImageLibrary.cost_cell.bind(true), ScreenLayout.BIG_COST.size])
	conventions.append(["interface/cellules/zoom_pv.png", ImageLibrary.zoom_hp_cell, ScreenLayout.BIG_HP.size])
	for status_name: String in ImageLibrary.STATUS_FRAMES:
		var sheet_size: Vector2i = ScreenLayout.STATUS_MARKER_SIZE * Vector2i(ImageLibrary.STATUS_FRAMES[status_name], 1)
		conventions.append(["interface/statuts/%s.png" % status_name, ImageLibrary.status_sheet.bind(status_name), sheet_size])
	conventions.append(["interface/emplacement.png", ImageLibrary.slot, ScreenLayout.SLOT_SIZE])
	conventions.append(["interface/emplacement_surbrillance.png", ImageLibrary.slot_highlight, ScreenLayout.SLOT_SIZE])
	var window := Vector2i(ScreenLayout.WINDOW_FRAME_SIZE, ScreenLayout.WINDOW_FRAME_SIZE)
	conventions.append(["interface/fenetre_cadre.png", ImageLibrary.window_frame, window])
	var button := Vector2i(ScreenLayout.BUTTON_FRAME_SIZE, ScreenLayout.BUTTON_FRAME_SIZE)
	for state: String in BUTTON_STATES:
		conventions.append(["interface/bouton_%s.png" % state, ImageLibrary.button.bind(state), button])
	var panel := Vector2i(ScreenLayout.TEXT_PANEL_SIZE, ScreenLayout.TEXT_PANEL_SIZE)
	conventions.append(["interface/panneau_texte.png", ImageLibrary.text_panel, panel])
	conventions.append(["interface/bandeau_phase.png", ImageLibrary.phase_band, ScreenLayout.PHASE_BAND_FRAME_SIZE])
	for icon_name: String in ICON_NAMES:
		conventions.append(["interface/icones/%s.png" % icon_name, ImageLibrary.icon.bind(icon_name), ScreenLayout.ICON_SIZE])
	for counter_name: String in COUNTER_NAMES:
		for lit: bool in [false, true]:
			var path: String = "interface/compteurs/%s_%s.png" % [counter_name, "allume" if lit else "eteint"]
			conventions.append([path, ImageLibrary.counter.bind(counter_name, lit), ScreenLayout.COUNTER_SIZE])
	conventions.append(["decors/%s.png" % CardIds.SWAMP_TERRAIN, ImageLibrary.backdrop.bind(CardIds.SWAMP_TERRAIN), ScreenLayout.BACKDROP_SIZE])
	return conventions


## Les illustrations attendues des personnages : cartes/<id>.png et cartes/<id>_vignette.png pour chaque
## carte et le jeton, portraits/<id>.png et portraits/<id>_vignette.png pour chaque commandant.
func _character_art_paths() -> Array[String]:
	var cards: Array[CardData] = []
	for path: String in DECK_PATHS:
		cards.append_array(CardLoader.new().load_file(path))
	cards.append_array(TokenLoader.new().load_file(TOKENS_PATH))
	var paths: Array[String] = []
	for card: CardData in cards:
		paths.append("cartes/%s.png" % card.id)
		paths.append("cartes/%s_vignette.png" % card.id)
	for commander: CommanderData in CommanderLoader.new().load_file(COMMANDERS_PATH):
		paths.append("portraits/%s.png" % commander.id)
		paths.append("portraits/%s_vignette.png" % commander.id)
	return paths


## Le genre d'un cadre zoomé, d'après le nom de son fichier.
func _frame_kind(relative_path: String) -> ScreenLayout.CardKind:
	var file: String = relative_path.get_file()
	if file.contains("_sort"):
		return ScreenLayout.CardKind.SPELL
	if file.contains("_commandant"):
		return ScreenLayout.CardKind.COMMANDER
	if file.contains("_neutre"):
		return ScreenLayout.CardKind.TOKEN
	return ScreenLayout.CardKind.CARD


## Ce qui ne va pas dans cette image : sa taille, ses pixels à demi transparents, ses couleurs hors de la
## palette ; vide si tout va bien.
func _problems(relative_path: String, palette: Dictionary[int, bool]) -> Array[String]:
	var problems: Array[String] = []
	var expected: Vector2i = _expected_size(relative_path)
	var image: Image = _load_png(relative_path)
	if image == null:
		return ["fichier illisible"]
	if expected == Vector2i.ZERO:
		problems.append("genre d'image inconnu (aucune taille prévue pour ce chemin)")
	elif image.get_size() != expected:
		problems.append("taille %s au lieu de %s" % [image.get_size(), expected])
	image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	var partial: int = 0
	var off_palette: Dictionary[int, bool] = {}
	for index: int in range(0, data.size(), 4):
		var alpha: int = data[index + 3]
		if alpha == 0:
			continue
		if alpha != 255:
			partial += 1
			continue
		var key: int = (data[index] << 16) | (data[index + 1] << 8) | data[index + 2]
		if not palette.has(key):
			off_palette[key] = true
	if partial > 0:
		problems.append("%d pixel(s) à demi transparent(s)" % partial)
	if not off_palette.is_empty():
		var samples: Array[String] = []
		for key: int in off_palette.keys().slice(0, 4):
			samples.append("#%06x" % key)
		problems.append("%d couleur(s) hors palette, dont %s" % [off_palette.size(), ", ".join(samples)])
	return problems


## La taille du genre de cette image (SIZE_RULES), ou (0, 0) pour un chemin inconnu.
static func _expected_size(relative_path: String) -> Vector2i:
	for rule: Array in SIZE_RULES:
		if relative_path.match(rule[0]):
			return rule[1]
	return Vector2i.ZERO


## Les couleurs de la palette GIMP (une couleur par ligne : « R G B<tab>nom »), en entiers 0xRRGGBB. Le
## fichier est lu à chaque fois : des groupes de couleurs peuvent s'ajouter à sa fin.
static func _palette() -> Dictionary[int, bool]:
	var colors: Dictionary[int, bool] = {}
	for line: String in FileAccess.get_file_as_string(PALETTE_PATH).split("\n"):
		var fields: PackedStringArray = line.replace("\t", " ").strip_edges().split(" ", false)
		if fields.size() < 3 or not (fields[0].is_valid_int() and fields[1].is_valid_int() and fields[2].is_valid_int()):
			continue
		colors[(fields[0].to_int() << 16) | (fields[1].to_int() << 8) | fields[2].to_int()] = true
	return colors


## Les couleurs des groupes de la palette dont le titre contient l'un de ces morceaux, en entiers 0xRRGGBB.
static func _palette_groups(title_parts: Array[String]) -> Dictionary[int, bool]:
	var colors: Dictionary[int, bool] = {}
	var inside: bool = false
	for line: String in FileAccess.get_file_as_string(PALETTE_PATH).split("\n"):
		if line.begins_with("#"):
			if line.contains("Groupe :"):
				inside = title_parts.any(func(part: String) -> bool: return line.contains(part))
			continue
		var fields: PackedStringArray = line.replace("\t", " ").strip_edges().split(" ", false)
		if inside and fields.size() >= 3 and fields[0].is_valid_int() and fields[1].is_valid_int() and fields[2].is_valid_int():
			colors[(fields[0].to_int() << 16) | (fields[1].to_int() << 8) | fields[2].to_int()] = true
	return colors


## Le nombre de pixels opaques de cette image qui ont l'une de ces couleurs (entiers 0xRRGGBB).
static func _colors_among(image: Image, colors: Dictionary[int, bool]) -> int:
	var rgba: Image = image.duplicate() as Image
	rgba.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = rgba.get_data()
	var found: int = 0
	for index: int in range(0, data.size(), 4):
		if data[index + 3] == 255 and colors.has((data[index] << 16) | (data[index + 1] << 8) | data[index + 2]):
			found += 1
	return found


## Les PNG d'un dossier de data/images/ et de ses sous-dossiers, en chemins relatifs à data/images/.
static func _png_files(folder: String) -> Array[String]:
	var found: Array[String] = []
	var directory: String = IMAGES_ROOT + folder
	if not DirAccess.dir_exists_absolute(directory):
		return found
	for file_name: String in DirAccess.get_files_at(directory):
		if file_name.ends_with(".png"):
			found.append(folder.path_join(file_name))
	for subfolder: String in DirAccess.get_directories_at(directory):
		found.append_array(_png_files(folder.path_join(subfolder)))
	return found


## Un violet (la Magie, le Violet de la palette) : une teinte entre le bleu-violet et le magenta, assez
## saturée et claire pour se voir ; les contours presque noirs et les gris n'en sont pas.
static func _is_violet(color: Color) -> bool:
	return _hue_degrees(color) >= VIOLET_HUES.x and _hue_degrees(color) <= VIOLET_HUES.y and _is_vivid(color)


## Un vert, du vert-jaune des roseaux au vert d'eau.
static func _is_green(color: Color) -> bool:
	return _hue_degrees(color) >= GREEN_HUES.x and _hue_degrees(color) <= GREEN_HUES.y and _is_vivid(color)


static func _is_vivid(color: Color) -> bool:
	return color.s >= VIVID_MIN and color.v >= VIVID_MIN


static func _hue_degrees(color: Color) -> float:
	return color.h * FULL_TURN_DEGREES


## Le PNG lui-même (pas sa version importée par Godot), ou null.
static func _load_png(relative_path: String) -> Image:
	var path: String = ProjectSettings.globalize_path(IMAGES_ROOT + relative_path)
	if not FileAccess.file_exists(IMAGES_ROOT + relative_path):
		return null
	var image := Image.load_from_file(path)
	return null if image == null or image.is_empty() else image
