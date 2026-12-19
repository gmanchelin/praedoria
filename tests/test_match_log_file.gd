extends GutTest
## MatchLogFile : le journal d'une partie, écrit dans un fichier au fil du match. L'écran l'ouvre à
## chaque partie (essayé dans test_match_screen_ai.gd).

const DIRECTORY: String = "user://test_journaux/sous_dossier"
const PARENT_DIRECTORY: String = "user://test_journaux"
const SEED: int = 176047
const STARTED_AT: Dictionary = {"year": 2026, "month": 12, "day": 9, "hour": 8, "minute": 5, "second": 3}

var _log_file: MatchLogFile = null


func after_each() -> void:
	if _log_file != null:
		_log_file.close()
	_log_file = null
	remove_directory(PARENT_DIRECTORY)


func test_the_file_name_tells_the_date_then_the_seed() -> void:
	assert_eq(MatchLogFile.file_name(SEED, STARTED_AT), "partie_2026-12-09_08-05-03_graine-176047.txt")


func test_the_date_is_written_in_french() -> void:
	assert_eq(MatchLogFile.date_text(STARTED_AT), "09/12/2026 à 08:05:03")


## Le dossier est créé au besoin. L'en-tête est suivi d'une ligne vide.
func test_the_file_starts_with_its_header() -> void:
	_log_file = MatchLogFile.create(DIRECTORY, SEED, STARTED_AT, ["Praedoria — journal de partie", "Graine : 176047"])
	assert_not_null(_log_file)
	assert_eq(_log_file.path, DIRECTORY.path_join("partie_2026-12-09_08-05-03_graine-176047.txt"))
	assert_eq_deep(lines_of(_log_file.path), ["Praedoria — journal de partie", "Graine : 176047", ""])


## Chaque ligne est écrite aussitôt : le fichier est complet même si le jeu se ferme en pleine partie.
func test_each_line_is_written_at_once() -> void:
	_log_file = MatchLogFile.create(DIRECTORY, SEED, STARTED_AT, [])
	_log_file.write_line("— Tour 1 : Peuple des Prédateurs Aériens —")
	assert_eq_deep(lines_of(_log_file.path), ["", "— Tour 1 : Peuple des Prédateurs Aériens —"])


func test_nothing_is_written_once_the_file_is_closed() -> void:
	_log_file = MatchLogFile.create(DIRECTORY, SEED, STARTED_AT, [])
	_log_file.close()
	_log_file.write_line("Pioche.")
	assert_eq_deep(lines_of(_log_file.path), [""])


## Les lignes du fichier, sans la fin de ligne qui suit la dernière.
static func lines_of(path: String) -> Array[String]:
	var lines: Array[String] = []
	lines.assign(FileAccess.get_file_as_string(path).split("\n"))
	if not lines.is_empty() and lines[-1] == "":
		lines.pop_back()
	return lines


## Efface ce dossier et tout ce qu'il contient.
static func remove_directory(path: String) -> void:
	var directory: DirAccess = DirAccess.open(path)
	if directory == null:
		return
	for sub_directory: String in directory.get_directories():
		remove_directory(path.path_join(sub_directory))
	for file_name: String in directory.get_files():
		directory.remove(file_name)
	DirAccess.remove_absolute(path)
