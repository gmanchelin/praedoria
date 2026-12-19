class_name TraitLoader
extends CsvDataLoader
## Charge les traits depuis data/traits.csv : une ligne par trait, avec le texte de son effet.

const COLUMNS: Array[String] = ["trait", "effect"]


func load_file(path: String) -> Array[TraitData]:
	errors.clear()
	var text := _read_file(path)
	if has_errors():
		return []
	return parse(text, path.get_file())


func parse(csv_text: String, source_name: String) -> Array[TraitData]:
	errors.clear()
	var table := _parse_table(csv_text, source_name, COLUMNS)
	if table == null:
		return []
	var traits: Array[TraitData] = []
	var seen_names: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var row: Dictionary = table.rows[index]
		var line: int = table.line_numbers[index]
		var problems: Array[String] = []
		var trait_data := TraitData.new()
		trait_data.trait_name = _read_unique_name(row, "trait", line, seen_names, problems)
		trait_data.effect_text = _read_required_text(row, "effect", "l'effet est vide.", problems)
		if problems.is_empty():
			traits.append(trait_data)
		else:
			_report_row(source_name, line, trait_data.trait_name, problems, "sans nom")
	if has_errors():
		return []
	return traits
