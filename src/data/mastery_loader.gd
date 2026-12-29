class_name MasteryLoader
extends CsvDataLoader
## Charge les maîtrises depuis data/masteries.csv : leur sorte, leur texte, qui peut les apprendre, et
## pour une amélioration les équipements qu'elle renforce.

const COLUMNS: Array[String] = ["id", "name", "kind", "effect", "learners", "improves", "mentor"]
## La sorte d'une maîtrise, telle que l'écrit le fichier.
const KINDS: Dictionary[String, MasteryData.Kind] = {
	"Amélioration": MasteryData.Kind.IMPROVEMENT,
	"Technique": MasteryData.Kind.TECHNIQUE,
}
## Sépare les ids d'une même cellule : « heros_guerrier;heros_lettre ».
const ID_SEPARATOR: String = ";"


## La maîtrise de cet id, ou null.
static func find(masteries: Array[MasteryData], mastery_id: String) -> MasteryData:
	for mastery: MasteryData in masteries:
		if mastery.id == mastery_id:
			return mastery
	return null


func load_file(path: String) -> Array[MasteryData]:
	errors.clear()
	var text := _read_file(path)
	if has_errors():
		return []
	return parse(text, path.get_file())


func parse(csv_text: String, source_name: String) -> Array[MasteryData]:
	errors.clear()
	var table := _parse_table(csv_text, source_name, COLUMNS)
	if table == null:
		return []
	var masteries: Array[MasteryData] = []
	var seen_ids: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var mastery := _parse_mastery(table.rows[index], table.line_numbers[index], source_name, seen_ids)
		if mastery != null:
			masteries.append(mastery)
	if has_errors():
		return []
	return masteries


func _parse_mastery(row: Dictionary, line: int, source_name: String, seen_ids: Dictionary) -> MasteryData:
	var problems: Array[String] = []
	var mastery := MasteryData.new()
	mastery.id = row["id"]
	_check_id(mastery.id, line, seen_ids, problems)
	mastery.display_name = _read_required_text(row, "name", "le nom est vide.", problems)
	var kind_text: String = row["kind"]
	if KINDS.has(kind_text):
		mastery.kind = KINDS[kind_text]
	else:
		problems.append(
			"sorte « %s » inconnue : attendu %s." % [kind_text, " ou ".join(PackedStringArray(KINDS.keys()))]
		)
	mastery.effect_text = _read_required_text(row, "effect", "le texte de l'effet est vide.", problems)
	mastery.learner_ids = _read_ids(row, "learners", problems)
	if mastery.learner_ids.is_empty():
		problems.append("personne ne peut l'apprendre.")
	mastery.improved_equipment_ids = _read_ids(row, "improves", problems)
	if KINDS.has(kind_text):
		if mastery.is_technique() and not mastery.improved_equipment_ids.is_empty():
			problems.append("une technique n'améliore aucun équipement.")
		if not mastery.is_technique() and mastery.improved_equipment_ids.is_empty():
			problems.append("une amélioration dit quel équipement elle améliore.")
	mastery.mentor_id = _read_required_text(row, "mentor", "le mentor est vide.", problems)
	if not problems.is_empty():
		_report_row(source_name, line, mastery.id, problems)
		return null
	return mastery


## Les ids d'une cellule, séparés par ID_SEPARATOR : chacun en snake_case.
func _read_ids(row: Dictionary, column: String, problems: Array[String]) -> Array[String]:
	var ids: Array[String] = []
	var text: String = row[column]
	for part: String in text.split(ID_SEPARATOR, false):
		var id: String = part.strip_edges()
		if _id_regex.search(id) == null:
			problems.append("l'id « %s » n'est pas en snake_case (minuscules, chiffres et _)." % id)
		elif ids.has(id):
			problems.append("l'id « %s » est cité deux fois." % id)
		else:
			ids.append(id)
	return ids
