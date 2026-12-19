class_name TokenLoader
extends CsvDataLoader
## Charge les jetons depuis data/tokens.csv. Un jeton est une créature créée par un effet, hors deck
## (GDD, Vocabulaire) : il n'a ni coût ni nombre d'exemplaires.

const COLUMNS: Array[String] = [
	"id", "name", "attack", "defense", "hp", "range", "race", "allegiance", "traits", "effect",
]


func load_file(path: String) -> Array[CardData]:
	errors.clear()
	var text := _read_file(path)
	if has_errors():
		return []
	return parse(text, path.get_file())


func parse(csv_text: String, source_name: String) -> Array[CardData]:
	errors.clear()
	var table := _parse_table(csv_text, source_name, COLUMNS)
	if table == null:
		return []
	var tokens: Array[CardData] = []
	var seen_ids: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var token := _parse_token(table.rows[index], table.line_numbers[index], source_name, seen_ids)
		if token != null:
			tokens.append(token)
	if has_errors():
		return []
	return tokens


func _parse_token(row: Dictionary, line: int, source_name: String, seen_ids: Dictionary) -> CardData:
	var problems: Array[String] = []
	var token := CardData.new()
	token.card_type = CardData.CardType.CREATURE
	token.id = row["id"]
	_check_id(token.id, line, seen_ids, problems)
	token.display_name = _read_required_text(row, "name", "le nom est vide.", problems)
	token.attack = _read_int(row, "attack", 0, problems)
	token.defense = _read_int(row, "defense", 0, problems)
	token.hp = _read_int(row, "hp", 1, problems)
	token.attack_range = _read_int(row, "range", RulesConfig.MIN_ATTACK_RANGE, problems)
	token.race = _read_required_text(row, "race", "un jeton a une race.", problems)
	token.allegiance = row["allegiance"]
	token.traits = _split_traits(row["traits"])
	token.effect_text = row["effect"]
	if not problems.is_empty():
		_report_row(source_name, line, token.id, problems)
		return null
	return token
