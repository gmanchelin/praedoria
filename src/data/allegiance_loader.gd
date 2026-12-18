class_name AllegianceLoader
extends CsvDataLoader
## Charge les allégeances depuis data/allegiances.csv : une ligne par allégeance, avec son lore.

const COLUMNS: Array[String] = ["allegiance", "lore"]


func load_file(path: String) -> Array[AllegianceData]:
	errors.clear()
	var text := _read_file(path)
	if has_errors():
		return []
	return parse(text, path.get_file())


func parse(csv_text: String, source_name: String) -> Array[AllegianceData]:
	errors.clear()
	var table := _parse_table(csv_text, source_name, COLUMNS)
	if table == null:
		return []
	var allegiances: Array[AllegianceData] = []
	var seen_names: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var row: Dictionary = table.rows[index]
		var line: int = table.line_numbers[index]
		var problems: Array[String] = []
		var allegiance := AllegianceData.new()
		allegiance.allegiance_name = _read_unique_name(row, "allegiance", line, seen_names, problems)
		allegiance.lore = _read_required_text(row, "lore", "le lore est vide.", problems)
		if problems.is_empty():
			allegiances.append(allegiance)
		else:
			_report_row(source_name, line, allegiance.allegiance_name, problems, "sans nom")
	if has_errors():
		return []
	return allegiances
