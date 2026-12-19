class_name RaceLoader
extends CsvDataLoader
## Charge les races depuis data/races.csv : une ligne par race, avec ses traits.

const COLUMNS: Array[String] = ["race", "traits"]


func load_file(path: String) -> Array[RaceData]:
	errors.clear()
	var text := _read_file(path)
	if has_errors():
		return []
	return parse(text, path.get_file())


func parse(csv_text: String, source_name: String) -> Array[RaceData]:
	errors.clear()
	var table := _parse_table(csv_text, source_name, COLUMNS)
	if table == null:
		return []
	var races: Array[RaceData] = []
	var seen_names: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var row: Dictionary = table.rows[index]
		var line: int = table.line_numbers[index]
		var problems: Array[String] = []
		var race := RaceData.new()
		race.race_name = _read_unique_name(row, "race", line, seen_names, problems)
		race.traits = _split_traits(row["traits"])
		if problems.is_empty():
			races.append(race)
		else:
			_report_row(source_name, line, race.race_name, problems, "sans nom")
	if has_errors():
		return []
	return races
