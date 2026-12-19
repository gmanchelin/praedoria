class_name ScenarioLoader
extends CsvDataLoader
## Charge les scénarios depuis data/scenarios.csv : une ligne par camp. Les lignes d'un même scénario
## partagent son id, son nom et son terrain ; chacune donne le peuple, l'allégeance, l'objectif et les
## commandants de départ d'un camp, et dit s'il joue en premier. L'ordre des lignes est celui des
## joueurs du match. Changer un seuil dans ce fichier change la condition de victoire, sans toucher au
## code.
##
## Chaque camp a aussi sa condition de victoire en clair (obligatoire) et ce qu'en prédit l'Oracle au
## camp adverse (facultatif), que montre l'écran d'avant-combat. Leurs chiffres s'écrivent {threshold},
## {from_opponent_turn} et {from_own_turn}.

const COLUMNS: Array[String] = [
	"scenario", "name", "terrain", "people", "allegiance", "plays_first", "objective", "threshold",
	"from_opponent_turn", "from_own_turn", "front_commander", "back_commander", "objective_text",
	"oracle_text",
]
## Une marque qui reste après remplacement des chiffres : « {mot} ».
const MARK_PATTERN: String = "\\{[^}]*\\}"
const YES: String = "oui"
const NO: String = "non"

var _mark_regex: RegEx = RegEx.create_from_string(MARK_PATTERN)


## Le scénario de cet id, ou null.
static func find(scenarios: Array[ScenarioData], scenario_id: String) -> ScenarioData:
	for scenario: ScenarioData in scenarios:
		if scenario.id == scenario_id:
			return scenario
	return null


func load_file(path: String) -> Array[ScenarioData]:
	errors.clear()
	var text := _read_file(path)
	if has_errors():
		return []
	return parse(text, path.get_file())


func parse(csv_text: String, source_name: String) -> Array[ScenarioData]:
	errors.clear()
	var table := _parse_table(csv_text, source_name, COLUMNS)
	if table == null:
		return []
	var scenarios: Array[ScenarioData] = []
	var first_lines: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var row: Dictionary = table.rows[index]
		var line: int = table.line_numbers[index]
		var problems: Array[String] = []
		var scenario: ScenarioData = _scenario_of_row(row, line, scenarios, first_lines, problems)
		var side: ScenarioSide = _parse_side(row, problems)
		if problems.is_empty():
			scenario.sides.append(side)
		else:
			_report_row(source_name, line, row["scenario"], problems)
	if has_errors():
		return []
	for scenario: ScenarioData in scenarios:
		_check_sides(scenario, source_name)
	if has_errors():
		return []
	return scenarios


## Le scénario de la ligne : créé à sa première ligne, retrouvé aux suivantes, dont le nom et le
## terrain doivent être les mêmes.
func _scenario_of_row(
	row: Dictionary, line: int, scenarios: Array[ScenarioData], first_lines: Dictionary, problems: Array[String]
) -> ScenarioData:
	var scenario_id: String = row["scenario"]
	if scenario_id.is_empty():
		problems.append("l'id du scénario est vide.")
	elif _id_regex.search(scenario_id) == null:
		problems.append("l'id « %s » n'est pas en snake_case (minuscules, chiffres et _)." % scenario_id)
	var scenario: ScenarioData = find(scenarios, scenario_id)
	if scenario == null:
		scenario = ScenarioData.new()
		scenario.id = scenario_id
		scenario.display_name = _read_required_text(row, "name", "le nom est vide.", problems)
		scenario.terrain_id = _read_required_text(row, "terrain", "le terrain est vide.", problems)
		scenarios.append(scenario)
		first_lines[scenario_id] = line
		return scenario
	if row["name"] != scenario.display_name:
		problems.append("le nom diffère de celui de la ligne %d." % first_lines[scenario_id])
	if row["terrain"] != scenario.terrain_id:
		problems.append("le terrain diffère de celui de la ligne %d." % first_lines[scenario_id])
	return scenario


func _parse_side(row: Dictionary, problems: Array[String]) -> ScenarioSide:
	var side := ScenarioSide.new()
	side.people = _read_required_text(row, "people", "le peuple est vide.", problems)
	side.allegiance = _read_required_text(row, "allegiance", "l'allégeance est vide.", problems)
	var plays_first: String = row["plays_first"]
	if plays_first != YES and plays_first != NO:
		problems.append("joue en premier : « %s », au lieu de « %s » ou « %s »." % [plays_first, YES, NO])
	side.plays_first = plays_first == YES
	side.objective = _parse_objective(row, problems)
	side.front_commander_id = _read_commander_id(row, "front_commander", "de front", problems)
	side.back_commander_id = _read_commander_id(row, "back_commander", "d'arrière", problems)
	if side.front_commander_id != "" and side.front_commander_id == side.back_commander_id:
		problems.append("le même commandant ne peut pas commander les deux lignes.")
	side.objective_text = _read_required_text(
		row, "objective_text", "la condition de victoire en clair est vide.", problems
	)
	side.oracle_text = row["oracle_text"]
	_check_marks(side, "objective_text", side.objective_text, problems)
	_check_marks(side, "oracle_text", side.oracle_text, problems)
	return side


## Une marque inconnue resterait telle quelle à l'écran : c'est une erreur de données.
func _check_marks(side: ScenarioSide, column: String, text: String, problems: Array[String]) -> void:
	var unknown: RegExMatch = _mark_regex.search(side.with_numbers(text))
	if unknown != null:
		problems.append(
			"%s : marque inconnue « %s » (connues : {%s}, {%s}, {%s})."
			% [
				column, unknown.get_string(), ScenarioSide.THRESHOLD_MARK, ScenarioSide.OPPONENT_START_TURN_MARK,
				ScenarioSide.OWN_START_TURN_MARK,
			]
		)


func _read_commander_id(row: Dictionary, column: String, line_name: String, problems: Array[String]) -> String:
	var commander_id: String = row[column]
	if commander_id.is_empty():
		problems.append("le commandant %s est vide." % line_name)
	elif _id_regex.search(commander_id) == null:
		problems.append(
			"commandant %s : l'id « %s » n'est pas en snake_case (minuscules, chiffres et _)."
			% [line_name, commander_id]
		)
	return commander_id


func _parse_objective(row: Dictionary, problems: Array[String]) -> ObjectiveData:
	var objective := ObjectiveData.new()
	objective.type = row["objective"]
	var known := ObjectiveFactory.is_known(objective.type)
	if not known:
		problems.append(
			"objectif inconnu : « %s » (connus : %s)."
			% [objective.type, ", ".join(PackedStringArray(ObjectiveFactory.TYPES))]
		)
	objective.threshold = _read_int(row, "threshold", 1, problems)
	if not known:
		return objective  # On ne sait pas de quels tours de départ il aurait besoin.
	objective.from_opponent_turn = _read_start_turn(
		row, "from_opponent_turn", ObjectiveFactory.needs_opponent_start_turn(objective.type), objective.type,
		problems
	)
	objective.from_own_turn = _read_start_turn(
		row, "from_own_turn", ObjectiveFactory.needs_own_start_turn(objective.type), objective.type, problems
	)
	return objective


## Le tour de départ de cette colonne, si l'objectif en a besoin ; sinon la cellule reste vide (0).
func _read_start_turn(
	row: Dictionary, column: String, needed: bool, objective_type: String, problems: Array[String]
) -> int:
	if needed:
		return _read_int(row, column, 1, problems)
	if row[column] != "":
		problems.append("%s : inutile pour l'objectif « %s »." % [COLUMN_LABELS[column], objective_type])
	return 0


## Un camp par joueur, et un seul qui joue en premier.
func _check_sides(scenario: ScenarioData, source_name: String) -> void:
	if scenario.sides.size() != RulesConfig.PLAYER_COUNT:
		errors.append(
			"%s (%s) : %d camp(s), il en faut %d."
			% [source_name, scenario.id, scenario.sides.size(), RulesConfig.PLAYER_COUNT]
		)
		return
	var first_count: int = scenario.sides.filter(func(side: ScenarioSide) -> bool: return side.plays_first).size()
	if first_count != 1:
		errors.append("%s (%s) : un seul camp joue en premier, pas %d." % [source_name, scenario.id, first_count])
