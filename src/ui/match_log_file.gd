class_name MatchLogFile
extends RefCounted
## Le journal d'une partie, écrit dans un fichier au fil du match : on le relit après coup pour
## retrouver une situation de jeu non voulue (une règle mal appliquée, un coup étrange de l'IA). Un
## fichier par partie, nommé avec sa date et sa graine. Chaque ligne est écrite aussitôt : le fichier
## reste complet même si le jeu est fermé en pleine partie.

## Le chemin du fichier (user://…).
var path: String
var _file: FileAccess


func _init(file_path: String, file: FileAccess) -> void:
	path = file_path
	_file = file


## Crée le fichier de la partie dans `directory`, créé au besoin, et y écrit `header` suivi d'une ligne
## vide. Renvoie null si c'est impossible : la partie se joue alors sans fichier.
static func create(
	directory: String, seed_value: int, started_at: Dictionary, header: Array[String]
) -> MatchLogFile:
	var error: Error = DirAccess.make_dir_recursive_absolute(directory)
	if error != OK:
		push_warning("Dossier des journaux impossible à créer (%s) : %s." % [directory, error_string(error)])
		return null
	var file_path: String = directory.path_join(file_name(seed_value, started_at))
	var file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_warning(
			"Journal impossible à créer (%s) : %s." % [file_path, error_string(FileAccess.get_open_error())]
		)
		return null
	var log_file := MatchLogFile.new(file_path, file)
	for line: String in header:
		log_file.write_line(line)
	log_file.write_line("")
	return log_file


## « partie_2026-12-19_16-43-05_graine-176047.txt » : les fichiers se rangent par date.
static func file_name(seed_value: int, started_at: Dictionary) -> String:
	return "partie_%04d-%02d-%02d_%02d-%02d-%02d_graine-%d.txt" % [
		started_at["year"], started_at["month"], started_at["day"],
		started_at["hour"], started_at["minute"], started_at["second"], seed_value,
	]


## « 19/12/2026 à 16:43:05 ».
static func date_text(started_at: Dictionary) -> String:
	return "%02d/%02d/%04d à %02d:%02d:%02d" % [
		started_at["day"], started_at["month"], started_at["year"],
		started_at["hour"], started_at["minute"], started_at["second"],
	]


## Une fois le fichier fermé, les lignes ne s'écrivent plus.
func write_line(text: String) -> void:
	if _file == null:
		return
	_file.store_line(text)
	_file.flush()


func close() -> void:
	if _file != null:
		_file.close()
		_file = null
