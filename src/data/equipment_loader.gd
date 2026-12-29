class_name EquipmentLoader
extends CsvDataLoader
## Charge les équipements depuis data/equipment.csv : une ligne par objet, avec le texte de son effet
## et, pour un équipement de départ, le commandant qui le porte et sa ligne (`start_commander`,
## `start_line` : « front » ou « back »). Les deux colonnes sont vides pour un objet à trouver.

const COLUMNS: Array[String] = ["id", "name", "effect", "start_commander", "start_line"]
const LINES: Dictionary[String, Board.Line] = {"front": Board.Line.FRONT, "back": Board.Line.BACK}


## L'équipement de cet id, ou null.
static func find(equipment: Array[EquipmentData], equipment_id: String) -> EquipmentData:
	for item: EquipmentData in equipment:
		if item.id == equipment_id:
			return item
	return null


func load_file(path: String) -> Array[EquipmentData]:
	errors.clear()
	var text := _read_file(path)
	if has_errors():
		return []
	return parse(text, path.get_file())


func parse(csv_text: String, source_name: String) -> Array[EquipmentData]:
	errors.clear()
	var table := _parse_table(csv_text, source_name, COLUMNS)
	if table == null:
		return []
	var equipment: Array[EquipmentData] = []
	var seen_ids: Dictionary[String, int] = {}
	# Le premier objet de chaque emplacement de départ : « commandant/ligne » → sa ligne du fichier.
	var seen_places: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var item := _parse_item(table.rows[index], table.line_numbers[index], source_name, seen_ids, seen_places)
		if item != null:
			equipment.append(item)
	if has_errors():
		return []
	return equipment


func _parse_item(
	row: Dictionary, line: int, source_name: String, seen_ids: Dictionary, seen_places: Dictionary
) -> EquipmentData:
	var problems: Array[String] = []
	var item := EquipmentData.new()
	item.id = row["id"]
	_check_id(item.id, line, seen_ids, problems)
	item.display_name = _read_required_text(row, "name", "le nom est vide.", problems)
	item.effect_text = _read_required_text(row, "effect", "l'effet est vide.", problems)
	_read_starting_place(item, row, line, seen_places, problems)
	if not problems.is_empty():
		_report_row(source_name, line, item.id, problems)
		return null
	return item


## Un équipement de départ a son commandant et sa ligne ; un objet à trouver, ni l'un ni l'autre. Deux
## objets ne commencent pas au même emplacement.
func _read_starting_place(
	item: EquipmentData, row: Dictionary, line: int, seen_places: Dictionary, problems: Array[String]
) -> void:
	var commander_id: String = row["start_commander"]
	var line_text: String = row["start_line"]
	if commander_id == "" and line_text == "":
		return
	if commander_id == "":
		problems.append("une ligne de départ sans commandant de départ.")
		return
	if line_text == "":
		problems.append("un commandant de départ sans ligne de départ.")
		return
	if not LINES.has(line_text):
		problems.append("ligne de départ : « %s », au lieu de « front » ou « back »." % line_text)
		return
	var place: String = "%s/%s" % [commander_id, line_text]
	if seen_places.has(place):
		problems.append("l'emplacement de départ est déjà pris par l'équipement de la ligne %d." % seen_places[place])
		return
	seen_places[place] = line
	item.starting_commander_id = commander_id
	item.starting_line = LINES[line_text]
