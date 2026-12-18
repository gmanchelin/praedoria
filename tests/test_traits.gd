extends GutTest
## Match.has_trait : une carte a les traits écrits sur elle et ceux de sa race (T04b).

const RACES_PATH: String = "res://data/races.csv"
const TOKENS_PATH: String = "res://data/tokens.csv"
const GRAND_ETANG_DECK_PATH: String = "res://data/deck_batrachians.csv"
const AERIAL_PREDATORS_DECK_PATH: String = "res://data/deck_birds.csv"

var game: Match


func before_each() -> void:
	var setup := MatchSetup.new()
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var filler := _creature("Batracien")
		filler.copies = RulesConfig.DECK_SIZE
		setup.decks.append(DeckBuilder.build([filler]))
	setup.races = RaceLoader.new().load_file(RACES_PATH)
	game = Match.new(setup)


func test_a_card_has_the_traits_written_on_it() -> void:
	var data := _creature("")
	data.traits = ["Peau toxique"]
	assert_true(game.has_trait(CardInstance.new(data), "Peau toxique"))
	assert_false(game.has_trait(CardInstance.new(data), CardIds.FLYING_TRAIT))


func test_a_creature_has_the_traits_of_its_race() -> void:
	var frog := CardInstance.new(_creature("Batracien"))
	assert_true(game.has_trait(frog, CardIds.BATRAMORPHOSE_TRAIT))
	assert_false(game.has_trait(frog, CardIds.FLYING_TRAIT))
	assert_true(game.has_trait(CardInstance.new(_creature("Oiseau")), CardIds.FLYING_TRAIT))


func test_race_and_card_traits_add_up() -> void:
	var data := _creature("Batracien")
	data.traits = ["Peau toxique"]
	var toad := CardInstance.new(data)
	assert_true(game.has_trait(toad, "Peau toxique"))
	assert_true(game.has_trait(toad, CardIds.BATRAMORPHOSE_TRAIT))


func test_a_tadpole_does_not_get_the_traits_of_the_batrachians() -> void:
	var tadpole_data: CardData = TokenLoader.new().load_file(TOKENS_PATH)[0]
	assert_eq(tadpole_data.id, CardIds.TADPOLE_TOKEN)
	assert_false(game.has_trait(CardInstance.new(tadpole_data), CardIds.BATRAMORPHOSE_TRAIT))


func test_race_traits_need_the_exact_race_name() -> void:
	assert_false(game.has_trait(CardInstance.new(_creature("Oiseau Charognard")), CardIds.FLYING_TRAIT))
	assert_false(game.has_trait(CardInstance.new(_creature("oiseau")), CardIds.FLYING_TRAIT))


func test_a_card_without_race_gets_no_race_trait() -> void:
	assert_false(game.has_trait(CardInstance.new(_creature("")), CardIds.FLYING_TRAIT))


## Critère T04b : les decks n'écrivent plus les traits de race, et les créatures les ont quand même.
func test_the_creatures_of_the_poc_decks_get_their_race_traits() -> void:
	for card: CardData in CardLoader.new().load_file(GRAND_ETANG_DECK_PATH):
		if card.is_creature():
			assert_true(game.has_trait(CardInstance.new(card), CardIds.BATRAMORPHOSE_TRAIT), card.id)
	for card: CardData in CardLoader.new().load_file(AERIAL_PREDATORS_DECK_PATH):
		if card.is_creature():
			assert_true(game.has_trait(CardInstance.new(card), CardIds.FLYING_TRAIT), card.id)


func _creature(race: String) -> CardData:
	var data := CardData.new()
	data.id = "creature_testee"
	data.card_type = CardData.CardType.CREATURE
	data.copies = 1
	data.hp = 1
	data.race = race
	return data
