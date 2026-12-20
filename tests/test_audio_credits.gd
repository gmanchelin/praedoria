extends GutTest
## T16 : chaque fichier de data/audio/ (sous-dossiers compris) a sa ligne dans les crédits, avec sa
## source, son auteur et sa licence ; chaque son se charge comme un flux audio ; seules les musiques
## de fond bouclent.
## Les crédits sont un tableau Markdown : une ligne par fichier, son chemin relatif à data/audio/
## dans la première colonne (ex. `sfx/poison.wav`).

const AUDIO_DIR: String = "res://data/audio"
const CREDITS_FILE_NAME: String = "CREDITS.md"
const IGNORED_EXTENSIONS: Array[String] = ["import", "uid"]
const SOUND_EXTENSIONS: Array[String] = ["wav", "ogg", "mp3"]
## Fichier, source, auteur, licence, modifications.
const CREDIT_COLUMN_COUNT: int = 5


func test_every_audio_file_is_listed_in_the_credits() -> void:
	var credited: Array[String] = _credited_files()
	var files: Array[String] = _audio_files(AUDIO_DIR, "")
	assert_gt(files.size(), 0, "aucun fichier trouvé dans %s." % AUDIO_DIR)
	for file: String in files:
		assert_has(credited, file, "%s n'a pas de ligne dans %s." % [file, _credits_path()])


func test_every_credit_line_names_an_existing_file() -> void:
	var credited: Array[String] = _credited_files()
	assert_gt(credited.size(), 0, "aucune ligne de crédit lue dans %s." % _credits_path())
	for file: String in credited:
		assert_true(FileAccess.file_exists(AUDIO_DIR.path_join(file)),
			"%s : crédit d'un fichier absent de %s." % [file, AUDIO_DIR])


func test_every_credit_line_gives_a_source_an_author_and_a_licence() -> void:
	for row: PackedStringArray in _credit_rows():
		assert_eq(row.size(), CREDIT_COLUMN_COUNT, "ligne de crédit mal formée : %s" % " | ".join(row))
		for cell: String in row:
			assert_ne(cell, "", "colonne vide dans la ligne de crédit : %s" % " | ".join(row))


func test_every_sound_loads_as_an_audio_stream() -> void:
	for file: String in _audio_files(AUDIO_DIR, ""):
		if not SOUND_EXTENSIONS.has(file.get_extension()):
			continue
		var stream := load(AUDIO_DIR.path_join(file)) as AudioStream
		assert_not_null(stream, "%s ne se charge pas comme un flux audio." % file)
		if stream != null:
			assert_gt(stream.get_length(), 0.0, "%s : durée nulle." % file)


## Les musiques de fond bouclent (c'est réglé dans l'import de leur fichier) ; les jingles et les
## effets jouent une fois.
func test_only_the_background_music_loops() -> void:
	var library := SoundLibrary.new()
	var looping: Array[String] = []
	for background: SoundTable.Sound in [SoundTable.Sound.PRE_COMBAT_MUSIC, SoundTable.Sound.BATTLE_MUSIC]:
		looping.append(library.path_of(background))
	for file: String in _audio_files(AUDIO_DIR, ""):
		if not SOUND_EXTENSIONS.has(file.get_extension()):
			continue
		var path: String = AUDIO_DIR.path_join(file)
		var stream := load(path) as AudioStream
		if stream != null:
			assert_eq(_loops(stream), looping.has(path), "%s : %s" % [file, "boucle" if _loops(stream) else "ne boucle pas"])


static func _loops(stream: AudioStream) -> bool:
	var ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
	if ogg != null:
		return ogg.loop
	var wav: AudioStreamWAV = stream as AudioStreamWAV
	if wav != null:
		return wav.loop_mode != AudioStreamWAV.LOOP_DISABLED
	return false


func _credits_path() -> String:
	return AUDIO_DIR.path_join(CREDITS_FILE_NAME)


## Chemins relatifs à data/audio/ de tous ses fichiers, sous-dossiers compris, hors fichiers
## générés par Godot et hors crédits.
func _audio_files(dir_path: String, relative: String) -> Array[String]:
	var files: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir_path):
		if IGNORED_EXTENSIONS.has(file_name.get_extension()):
			continue
		if relative == "" and file_name == CREDITS_FILE_NAME:
			continue
		files.append(relative.path_join(file_name) if relative != "" else file_name)
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		var sub_relative: String = relative.path_join(sub_dir) if relative != "" else sub_dir
		files.append_array(_audio_files(dir_path.path_join(sub_dir), sub_relative))
	return files


func _credited_files() -> Array[String]:
	var files: Array[String] = []
	for row: PackedStringArray in _credit_rows():
		files.append(row[0].trim_prefix("`").trim_suffix("`"))
	return files


## Lignes du tableau des crédits (en-tête et séparateur exclus), découpées en colonnes.
func _credit_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var text: String = FileAccess.get_file_as_string(_credits_path())
	assert_ne(text, "", "crédits introuvables ou vides : %s" % _credits_path())
	for line: String in text.split("\n"):
		var stripped: String = line.strip_edges()
		if not stripped.begins_with("|"):
			continue
		var cells := PackedStringArray()
		for cell: String in stripped.trim_prefix("|").trim_suffix("|").split("|"):
			cells.append(cell.strip_edges())
		if cells[0] == "Fichier" or cells[0].replace("-", "").replace(":", "") == "":
			continue
		rows.append(cells)
	return rows
