extends GutTest
## Les polices du jeu (T14, docs/ART.md section 9) : m5x7 pour le texte, monogram extended pour les
## signes qui lui manquent (’ … – — −), Jacquard 12 pour les grands titres. Des polices en pixels :
## importées sans anticrénelage, sans hinting, sans positionnement au sous-pixel, sans police du
## système en secours. Et chaque caractère des textes du jeu existe dans la police qui l'écrit.

const FONT_PATHS: Array[String] = [
	PixelTheme.BODY_FONT_PATH, PixelTheme.FALLBACK_FONT_PATH, PixelTheme.TITLE_FONT_PATH,
]
const DATA_DIR: String = "res://data"
const SOURCE_DIR: String = "res://src"
## Un texte entre guillemets droits dans une ligne de GDScript.
const STRING_LITERAL: String = "\"((?:[^\"\\\\]|\\\\.)*)\""
## Le caractère invisible qui ouvre certains fichiers (BOM) : jamais affiché.
const BYTE_ORDER_MARK: int = 0xFEFF


func test_the_fonts_are_imported_as_pixel_fonts() -> void:
	for path: String in FONT_PATHS:
		var font: FontFile = load(path) as FontFile
		assert_not_null(font, "%s se charge" % path)
		assert_eq(font.antialiasing, TextServer.FONT_ANTIALIASING_NONE, "%s : sans anticrénelage" % path)
		assert_eq(font.hinting, TextServer.HINTING_NONE, "%s : sans hinting" % path)
		assert_eq(font.subpixel_positioning, TextServer.SUBPIXEL_POSITIONING_DISABLED, "%s : au pixel entier" % path)
		assert_false(font.allow_system_fallback, "%s : pas de police du système en secours" % path)


## Les fichiers .import le disent aussi : un réimport ne les change pas.
func test_the_import_settings_are_kept_in_the_import_files() -> void:
	for path: String in FONT_PATHS:
		var settings := ConfigFile.new()
		assert_eq(settings.load(path + ".import"), OK, "%s.import existe" % path)
		assert_eq(settings.get_value("params", "antialiasing"), 0, path)
		assert_eq(settings.get_value("params", "hinting"), 0, path)
		assert_eq(settings.get_value("params", "subpixel_positioning"), 0, path)
		assert_eq(settings.get_value("params", "allow_system_fallback"), false, path)


## Les polices s'écrivent à leur taille native : 16 px pour m5x7 et monogram, 21 px pour Jacquard 12.
## Une ligne de texte fait 11 px.
func test_the_fonts_are_used_at_their_native_size() -> void:
	assert_eq(PixelTheme.BODY_FONT_SIZE, 16)
	assert_eq(PixelTheme.TITLE_FONT_SIZE, 21)
	assert_eq(PixelTheme.BIG_TITLE_FONT_SIZE % PixelTheme.TITLE_FONT_SIZE, 0, "le grand titre : un multiple entier")
	var body: Font = PixelTheme.body_font()
	assert_eq(int(body.get_height(PixelTheme.BODY_FONT_SIZE)), PixelTheme.LINE_HEIGHT)
	var theme: Theme = PixelTheme.theme()
	assert_same(theme.default_font, body)
	assert_eq(theme.default_font_size, PixelTheme.BODY_FONT_SIZE)


func test_the_body_font_falls_back_on_monogram() -> void:
	var body: FontVariation = PixelTheme.body_font() as FontVariation
	assert_eq(body.base_font.resource_path, PixelTheme.BODY_FONT_PATH)
	assert_eq(body.fallbacks.size(), 1)
	var fallback: FontVariation = body.fallbacks[0] as FontVariation
	assert_not_null(fallback, "le secours est serré comme la police du texte")
	if fallback != null:
		assert_eq(fallback.base_font.resource_path, PixelTheme.FALLBACK_FONT_PATH)


## Une ligne qui contient un signe du secours (’ – — … −) fait 11 px comme les autres : les lignes d'une
## boîte de texte restent sur leur grille, la dernière n'est pas rognée.
func test_a_line_with_a_fallback_sign_is_as_tall_as_the_others() -> void:
	for text: String in ["l’étang", "Oiseau – Armée", "a — b", "Il réfléchit…", "−1"]:
		assert_eq(PixelTheme.wrapped_height(text, 300.0), PixelTheme.LINE_HEIGHT, text)
	assert_eq(PixelTheme.wrapped_height("Batracien –\nPacifistes\nArmée", 300.0), 3 * PixelTheme.LINE_HEIGHT)


## Chaque caractère des données (cartes, scénarios, commandants…) et des textes du code existe dans
## m5x7 ou dans monogram : aucun carré vide à l'écran.
func test_every_character_of_the_game_texts_is_in_the_body_fonts() -> void:
	var body: FontFile = load(PixelTheme.BODY_FONT_PATH) as FontFile
	var fallback: FontFile = load(PixelTheme.FALLBACK_FONT_PATH) as FontFile
	var characters: Dictionary[int, String] = {}
	for path: String in _files(DATA_DIR, "csv"):
		_collect(FileAccess.get_file_as_string(path), path, characters)
	for path: String in _files(SOURCE_DIR, "gd"):
		for literal: String in _string_literals(FileAccess.get_file_as_string(path)):
			_collect(literal, path, characters)
	assert_gt(characters.size(), 60, "les textes du jeu sont lus")
	var missing: Array[String] = []
	for code: int in characters:
		if not body.has_char(code) and not fallback.has_char(code):
			missing.append("« %s » (U+%04X, %s)" % [char(code), code, characters[code]])
	assert_eq(missing, [] as Array[String], "caractères absents des polices du texte")


## Jacquard 12 écrit les grands titres : le scénario et son terrain, la fin du match.
func test_every_character_of_the_titles_is_in_the_title_font() -> void:
	var title: FontFile = load(PixelTheme.TITLE_FONT_PATH) as FontFile
	var titles: Array[String] = [MatchScreen.VICTORY_TITLE, MatchScreen.DEFEAT_TITLE, MatchScreen.DRAW_TITLE, " — "]
	titles.append_array(_column("res://data/scenarios.csv", "name"))
	titles.append_array(_column("res://data/terrains.csv", "name"))
	var missing: Array[String] = []
	for text: String in titles:
		for index: int in text.length():
			var code: int = text.unicode_at(index)
			if not title.has_char(code):
				missing.append("« %s » dans « %s »" % [char(code), text])
	assert_eq(missing, [] as Array[String], "caractères absents de Jacquard 12")


# --- Outils -------------------------------------------------------------------------------------------


## Les fichiers de ce dossier et de ses sous-dossiers, avec cette extension.
func _files(directory: String, extension: String) -> Array[String]:
	var found: Array[String] = []
	for file_name: String in DirAccess.get_files_at(directory):
		if file_name.get_extension() == extension:
			found.append(directory.path_join(file_name))
	for sub: String in DirAccess.get_directories_at(directory):
		found.append_array(_files(directory.path_join(sub), extension))
	return found


## Les textes entre guillemets d'un script, hors des lignes de commentaire.
func _string_literals(source: String) -> Array[String]:
	var regex := RegEx.create_from_string(STRING_LITERAL)
	var literals: Array[String] = []
	for line: String in source.split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		for found: RegExMatch in regex.search_all(line):
			literals.append(found.get_string(1).c_unescape())
	return literals


## Note chaque caractère affichable du texte, et le premier fichier où il apparaît.
func _collect(text: String, source: String, characters: Dictionary[int, String]) -> void:
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		if code < 0x20 or code == BYTE_ORDER_MARK or characters.has(code):
			continue
		characters[code] = source


func _column(path: String, column: String) -> Array[String]:
	var values: Array[String] = []
	for row: Dictionary in CsvParser.parse(FileAccess.get_file_as_string(path)).rows:
		values.append(str(row[column]))
	return values
