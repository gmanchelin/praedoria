extends GutTest
## Cohérence entre les fichiers de data/ : une race ou un trait mal orthographié dans un deck
## passerait sinon inaperçu (la créature perdrait ses traits sans erreur).

const DECK_PATHS: Array[String] = ["res://data/deck_batrachians.csv", "res://data/deck_birds.csv"]
const TOKENS_PATH: String = "res://data/tokens.csv"
const RACES_PATH: String = "res://data/races.csv"
const TRAITS_PATH: String = "res://data/traits.csv"


func test_every_race_used_by_a_card_or_a_token_is_described_in_races_csv() -> void:
	var described: Array[String] = []
	for race: RaceData in _load_races():
		described.append(race.race_name)
	for card: CardData in _load_cards_and_tokens():
		if card.race != "":
			assert_has(described, card.race, "%s : race absente de %s" % [card.id, RACES_PATH])


func test_every_trait_of_a_card_a_token_or_a_race_is_described_in_traits_csv() -> void:
	var loader := TraitLoader.new()
	var described: Array[String] = []
	for trait_data: TraitData in loader.load_file(TRAITS_PATH):
		described.append(trait_data.trait_name)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	for card: CardData in _load_cards_and_tokens():
		for trait_name: String in card.traits:
			assert_has(described, trait_name, "%s : trait absent de %s" % [card.id, TRAITS_PATH])
	for race: RaceData in _load_races():
		for trait_name: String in race.traits:
			assert_has(described, trait_name, "race %s : trait absent de %s" % [race.race_name, TRAITS_PATH])


func _load_races() -> Array[RaceData]:
	var loader := RaceLoader.new()
	var races := loader.load_file(RACES_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	return races


func _load_cards_and_tokens() -> Array[CardData]:
	var cards: Array[CardData] = []
	var card_loader := CardLoader.new()
	for path: String in DECK_PATHS:
		cards.append_array(card_loader.load_file(path))
		assert_false(card_loader.has_errors(), "\n".join(PackedStringArray(card_loader.errors)))
	var token_loader := TokenLoader.new()
	cards.append_array(token_loader.load_file(TOKENS_PATH))
	assert_false(token_loader.has_errors(), "\n".join(PackedStringArray(token_loader.errors)))
	return cards
