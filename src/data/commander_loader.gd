class_name CommanderLoader
extends CsvDataLoader
## Charge les commandants depuis data/commanders.csv : un effet de front et un effet d'arrière chacun.
## Un commandant dont les deux effets sont vides porte des équipements (CommanderData.carries_equipment) :
## ses effets viennent de data/equipment.csv. Un seul effet vide est une erreur.

const COLUMNS: Array[String] = ["id", "people", "name", "front_effect", "back_effect"]


## Le commandant de cet id, ou null.
static func find(commanders: Array[CommanderData], commander_id: String) -> CommanderData:
	for commander: CommanderData in commanders:
		if commander.id == commander_id:
			return commander
	return null


func load_file(path: String) -> Array[CommanderData]:
	errors.clear()
	var text := _read_file(path)
	if has_errors():
		return []
	return parse(text, path.get_file())


func parse(csv_text: String, source_name: String) -> Array[CommanderData]:
	errors.clear()
	var table := _parse_table(csv_text, source_name, COLUMNS)
	if table == null:
		return []
	var commanders: Array[CommanderData] = []
	var seen_ids: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var commander := _parse_commander(
			table.rows[index], table.line_numbers[index], source_name, seen_ids
		)
		if commander != null:
			commanders.append(commander)
	if has_errors():
		return []
	return commanders


func _parse_commander(
	row: Dictionary, line: int, source_name: String, seen_ids: Dictionary
) -> CommanderData:
	var problems: Array[String] = []
	var commander := CommanderData.new()
	commander.id = row["id"]
	_check_id(commander.id, line, seen_ids, problems)
	commander.people = _read_required_text(row, "people", "le peuple est vide.", problems)
	commander.display_name = _read_required_text(row, "name", "le nom est vide.", problems)
	commander.carries_equipment = row["front_effect"] == "" and row["back_effect"] == ""
	if not commander.carries_equipment:
		commander.front_effect_text = _read_required_text(
			row, "front_effect", "l'effet de front est vide.", problems
		)
		commander.back_effect_text = _read_required_text(
			row, "back_effect", "l'effet d'arrière est vide.", problems
		)
	if not problems.is_empty():
		_report_row(source_name, line, commander.id, problems)
		return null
	return commander
