class_name AudioSettings
extends RefCounted
## Les volumes de la musique et des effets, réglables séparément (T16), de 0 (muet) à MAX_LEVEL, et
## gardés d'une partie à l'autre dans un fichier de réglages (user://reglages.cfg ; sous Windows,
## %APPDATA%\Godot\app_userdata\Praedoria\reglages.cfg). Sans chemin, rien n'est lu ni écrit (les
## tests).
##
## Un cran est perçu comme un pas égal : le gain suit le carré du niveau (7/10 ≈ −6 dB, 5/10 ≈ −12 dB).
## Par défaut, la musique est à 7/10, environ 6 dB sous les effets à 10/10 : la musique de combat est
## mixée fort, les effets restent audibles par-dessus.

const DEFAULT_PATH: String = "user://reglages.cfg"
const SECTION: String = "audio"
const MUSIC_KEY: String = "musique"
const EFFECTS_KEY: String = "effets"
const MAX_LEVEL: int = 10
const DEFAULT_MUSIC_LEVEL: int = 7
const DEFAULT_EFFECTS_LEVEL: int = 10

## Le fichier des réglages ; vide, aucun.
var path: String = ""
var music_level: int = DEFAULT_MUSIC_LEVEL
var effects_level: int = DEFAULT_EFFECTS_LEVEL


func _init(file_path: String = "") -> void:
	path = file_path


static func clamp_level(level: int) -> int:
	return clampi(level, 0, MAX_LEVEL)


## Le gain d'un niveau, en dB. Le niveau 0 est muet (le bus est coupé).
static func level_to_db(level: int) -> float:
	var ratio: float = float(clamp_level(level)) / float(MAX_LEVEL)
	return linear_to_db(ratio * ratio)


## Lit les réglages du fichier, s'il existe ; une valeur absente ou hors bornes garde ou borne le
## réglage.
func load_file() -> void:
	if path == "" or not FileAccess.file_exists(path):
		return
	var config := ConfigFile.new()
	var error: Error = config.load(path)
	if error != OK:
		push_warning("Réglages illisibles (%s) : %s." % [path, error_string(error)])
		return
	music_level = clamp_level(int(config.get_value(SECTION, MUSIC_KEY, music_level)))
	effects_level = clamp_level(int(config.get_value(SECTION, EFFECTS_KEY, effects_level)))


## Écrit les réglages dans le fichier, en gardant ses autres sections.
func save_file() -> void:
	if path == "":
		return
	var config := ConfigFile.new()
	if FileAccess.file_exists(path):
		config.load(path)
	config.set_value(SECTION, MUSIC_KEY, music_level)
	config.set_value(SECTION, EFFECTS_KEY, effects_level)
	var error: Error = config.save(path)
	if error != OK:
		push_warning("Réglages impossibles à écrire (%s) : %s." % [path, error_string(error)])
