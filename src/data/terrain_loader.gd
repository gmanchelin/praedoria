class_name TerrainLoader
extends CsvDataLoader
## Charge les terrains depuis data/terrains.csv : une ligne par terrain, avec le bonus qu'il donne aux
## créatures d'une race, et le jeton qu'il propose au début de chaque phase principale (GDD, Terrain).
## La race et le jeton sont facultatifs : un terrain neutre n'en a pas.

const COLUMNS: Array[String] = ["id", "name", "race", "attack", "defense", "hp", "token"]


## Le terrain de cet id, ou null.
static func find(terrains: Array[TerrainData], terrain_id: String) -> TerrainData:
	for terrain: TerrainData in terrains:
		if terrain.id == terrain_id:
			return terrain
	return null


func load_file(path: String) -> Array[TerrainData]:
	errors.clear()
	var text := _read_file(path)
	if has_errors():
		return []
	return parse(text, path.get_file())


func parse(csv_text: String, source_name: String) -> Array[TerrainData]:
	errors.clear()
	var table := _parse_table(csv_text, source_name, COLUMNS)
	if table == null:
		return []
	var terrains: Array[TerrainData] = []
	var seen_ids: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var terrain := _parse_terrain(table.rows[index], table.line_numbers[index], source_name, seen_ids)
		if terrain != null:
			terrains.append(terrain)
	if has_errors():
		return []
	return terrains


func _parse_terrain(row: Dictionary, line: int, source_name: String, seen_ids: Dictionary) -> TerrainData:
	var problems: Array[String] = []
	var terrain := TerrainData.new()
	terrain.id = row["id"]
	_check_id(terrain.id, line, seen_ids, problems)
	terrain.display_name = _read_required_text(row, "name", "le nom est vide.", problems)
	terrain.bonus_race = row["race"]
	terrain.bonus_attack = _read_int(row, "attack", 0, problems)
	terrain.bonus_defense = _read_int(row, "defense", 0, problems)
	terrain.bonus_hp = _read_int(row, "hp", 0, problems)
	terrain.main_phase_token_id = row["token"]
	var has_bonus: bool = terrain.bonus_attack != 0 or terrain.bonus_defense != 0 or terrain.bonus_hp != 0
	if terrain.bonus_race == "" and has_bonus:
		problems.append("un bonus sans race : il ne s'appliquerait à aucune créature.")
	if not problems.is_empty():
		_report_row(source_name, line, terrain.id, problems)
		return null
	return terrain
