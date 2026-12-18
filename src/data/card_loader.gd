class_name CardLoader
extends CsvDataLoader
## Charge les cartes d'un deck depuis un CSV de data/ : une ligne par carte, avec son nombre
## d'exemplaires. Vérifie que chaque carte a les caractéristiques de son type (GDD, « Types de cartes »).

const COLUMNS: Array[String] = [
	"id", "name", "copies", "type", "cost", "attack", "defense", "hp", "range",
	"race", "allegiance", "keywords", "effect",
]

const TYPE_CREATURE: String = "Créature"
## Suivi d'un espace et du sous-type : « Artéfact biologique ».
const TYPE_ARTIFACT: String = "Artéfact"
const TYPE_SPELL_NORMAL: String = "Sort normal"
const TYPE_SPELL_FAST: String = "Sort rapide"
const KEYWORD_SEPARATOR: String = ","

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
}
## Même chose, précédé de « de », pour « un sort n'a pas de PV ».
const COLUMN_LABELS_AFTER_DE: Dictionary[String, String] = {
	"attack": "d'attaque",
	"defense": "de défense",
	"hp": "de PV",
	"range": "de portée",
	"race": "de race",
	"allegiance": "d'allégeance",
}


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
	var cards: Array[CardData] = []
	var seen_ids: Dictionary[String, int] = {}
	for index: int in table.rows.size():
		var card := _parse_card(table.rows[index], table.line_numbers[index], source_name, seen_ids)
		if card != null:
			cards.append(card)
	if has_errors():
		return []
	return cards


func _parse_card(row: Dictionary, line: int, source_name: String, seen_ids: Dictionary) -> CardData:
	var problems: Array[String] = []
	var card := CardData.new()
	card.id = row["id"]
	_check_id(card.id, line, seen_ids, problems)
	card.display_name = _read_required_text(row, "name", "le nom est vide.", problems)
	card.copies = _read_int(row, "copies", 1, problems)
	if card.copies > RulesConfig.MAX_COPIES_PER_CARD:
		problems.append(
			"exemplaires : %d, alors que le maximum est %d par deck."
			% [card.copies, RulesConfig.MAX_COPIES_PER_CARD]
		)
	card.cost = _read_int(row, "cost", 0, problems)
	card.keywords = _split_keywords(row["keywords"])
	card.effect_text = row["effect"]
	if _read_type(row["type"], card, problems):
		_read_fields_of_type(row, card, problems)
	if not problems.is_empty():
		_report_row(source_name, line, card.id, problems)
		return null
	return card


## Remplit card_type (et le sous-type) depuis la colonne type. Renvoie false si le type est inconnu.
func _read_type(type_text: String, card: CardData, problems: Array[String]) -> bool:
	if type_text == TYPE_CREATURE:
		card.card_type = CardData.CardType.CREATURE
	elif type_text == TYPE_SPELL_NORMAL:
		card.card_type = CardData.CardType.SPELL
		card.spell_speed = CardData.SpellSpeed.NORMAL
	elif type_text == TYPE_SPELL_FAST:
		card.card_type = CardData.CardType.SPELL
		card.spell_speed = CardData.SpellSpeed.FAST
	elif type_text == TYPE_ARTIFACT:
		card.card_type = CardData.CardType.ARTIFACT
		problems.append("un artéfact doit préciser son type (ex. « Artéfact biologique »).")
	elif type_text.begins_with(TYPE_ARTIFACT + " "):
		card.card_type = CardData.CardType.ARTIFACT
		card.artifact_kind = type_text.trim_prefix(TYPE_ARTIFACT + " ").strip_edges()
	else:
		problems.append(
			"type « %s » inconnu (attendu : %s, %s <type>, %s ou %s)."
			% [type_text, TYPE_CREATURE, TYPE_ARTIFACT, TYPE_SPELL_NORMAL, TYPE_SPELL_FAST]
		)
		return false
	return true


func _read_fields_of_type(row: Dictionary, card: CardData, problems: Array[String]) -> void:
	match card.card_type:
		CardData.CardType.CREATURE:
			card.attack = _read_int(row, "attack", 0, problems)
			card.defense = _read_int(row, "defense", 0, problems)
			card.hp = _read_int(row, "hp", 1, problems)
			card.attack_range = _read_int(row, "range", 1, problems)
			card.race = _read_required_text(row, "race", "une créature a une race.", problems)
			card.allegiance = _read_required_text(
				row, "allegiance", "une créature a une allégeance.", problems
			)
		CardData.CardType.ARTIFACT:
			_expect_empty(row, ["attack", "range", "race", "allegiance"], "un artéfact", problems)
			card.defense = _read_int(row, "defense", 0, problems)
			card.hp = _read_int(row, "hp", 1, problems)
		CardData.CardType.SPELL:
			_expect_empty(row, ["attack", "defense", "hp", "range"], "un sort", problems)
			card.race = row["race"]
			card.allegiance = row["allegiance"]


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


func _expect_empty(
	row: Dictionary, columns: Array[String], card_kind: String, problems: Array[String]
) -> void:
	for column: String in columns:
		var value: String = row[column]
		if not value.is_empty():
			problems.append(
				"%s n'a pas %s (valeur « %s »)." % [card_kind, COLUMN_LABELS_AFTER_DE[column], value]
			)


static func _split_keywords(text: String) -> Array[String]:
	var keywords: Array[String] = []
	for part: String in text.split(KEYWORD_SEPARATOR):
		var keyword := part.strip_edges()
		if not keyword.is_empty():
			keywords.append(keyword)
	return keywords
