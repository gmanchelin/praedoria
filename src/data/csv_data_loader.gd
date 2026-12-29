class_name CsvDataLoader
extends RefCounted
## Base des chargeurs de data/ : lecture du fichier, vérification des colonnes, messages d'erreur.
##
## Les erreurs s'accumulent dans errors, chacune avec le fichier, la ligne et l'id concernés.
## Un chargement qui a rencontré une erreur ne renvoie aucune donnée : jamais de deck à moitié lu.

const ID_PATTERN: String = "^[a-z0-9]+(_[a-z0-9]+)*$"
## Sépare les traits d'une même cellule : « Peau toxique, Contre-attaque ».
const TRAIT_SEPARATOR: String = ","

## Nom des colonnes dans les messages d'erreur.
const COLUMN_LABELS: Dictionary[String, String] = {
	"copies": "exemplaires",
	"cost": "coût",
	"attack": "attaque",
	"defense": "défense",
	"hp": "PV",
	"range": "portée",
	"race": "race",
	"allegiance": "allégeance",
	"threshold": "seuil",
	"from_opponent_turn": "tour adverse de départ",
	"from_own_turn": "tour de départ",
	"starting_resources": "ressources de départ",
}

var errors: Array[String] = []

var _id_regex: RegEx = RegEx.create_from_string(ID_PATTERN)


func has_errors() -> bool:
	return not errors.is_empty()


func _read_file(path: String) -> String:
	if not FileAccess.file_exists(path):
		errors.append("%s : fichier introuvable." % path)
		return ""
	return FileAccess.get_file_as_string(path)


## Lit le texte en table et vérifie que l'en-tête contient les colonnes attendues.
## Renvoie null si le texte ne peut pas être lu comme un CSV valide.
func _parse_table(csv_text: String, source_name: String, required_columns: Array[String]) -> CsvTable:
	var table := CsvParser.parse(csv_text)
	for problem: String in table.errors:
		errors.append("%s, %s" % [source_name, problem])
	var missing_columns: Array[String] = []
	for column: String in required_columns:
		if not table.headers.has(column):
			missing_columns.append(column)
	if not table.headers.is_empty() and not missing_columns.is_empty():
		errors.append(
			"%s : colonne(s) manquante(s) dans l'en-tête : %s."
			% [source_name, ", ".join(PackedStringArray(missing_columns))]
		)
	if has_errors():
		return null
	return table


## Vérifie qu'un id est présent, en snake_case et pas déjà pris par une ligne précédente.
func _check_id(id: String, line: int, seen_ids: Dictionary, problems: Array[String]) -> void:
	if id.is_empty():
		problems.append("l'id est vide.")
		return
	if _id_regex.search(id) == null:
		problems.append("l'id « %s » n'est pas en snake_case (minuscules, chiffres et _)." % id)
	if seen_ids.has(id):
		problems.append("l'id « %s » est déjà utilisé ligne %d." % [id, seen_ids[id]])
	else:
		seen_ids[id] = line


func _read_required_text(
	row: Dictionary, column: String, missing_message: String, problems: Array[String]
) -> String:
	var value: String = row[column]
	if value.is_empty():
		problems.append(missing_message)
	return value


## `id` est l'identifiant de la ligne (un id, ou le nom d'une race ou d'un trait) ; `missing_label`
## le remplace s'il est vide.
func _report_row(
	source_name: String, line: int, id: String, problems: Array[String], missing_label: String = "sans id"
) -> void:
	var shown_id := id if not id.is_empty() else missing_label
	for problem: String in problems:
		errors.append("%s, ligne %d (%s) : %s" % [source_name, line, shown_id, problem])


func _read_int(row: Dictionary, column: String, minimum: int, problems: Array[String]) -> int:
	var text: String = row[column]
	var label: String = COLUMN_LABELS[column]
	if text.is_empty():
		problems.append("%s : valeur manquante." % label)
		return 0
	if not text.is_valid_int():
		problems.append("%s : « %s » n'est pas un nombre entier." % [label, text])
		return 0
	var value := text.to_int()
	if value < minimum:
		problems.append("%s : %d, alors que le minimum est %d." % [label, value, minimum])
	return value


## Lit un nom qui sert d'identifiant (une race, un trait) : obligatoire, et unique dans le fichier.
func _read_unique_name(
	row: Dictionary, column: String, line: int, seen_names: Dictionary, problems: Array[String]
) -> String:
	var value: String = row[column]
	if value.is_empty():
		problems.append("le nom est vide.")
	elif seen_names.has(value):
		problems.append("« %s » est déjà décrit ligne %d." % [value, seen_names[value]])
	else:
		seen_names[value] = line
	return value


static func _split_traits(text: String) -> Array[String]:
	var traits: Array[String] = []
	for part: String in text.split(TRAIT_SEPARATOR):
		var trait_name := part.strip_edges()
		if not trait_name.is_empty():
			traits.append(trait_name)
	return traits
