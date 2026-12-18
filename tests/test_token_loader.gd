extends GutTest
## TokenLoader : chargement des jetons depuis data/tokens.csv.

const TOKENS_PATH: String = "res://data/tokens.csv"
const HEADER: String = "id,name,attack,defense,hp,range,race,allegiance,keywords,effect\n"

var loader: TokenLoader


func before_each() -> void:
	loader = TokenLoader.new()


func test_the_tadpole_is_a_creature_0_0_with_1_hp_and_range_1() -> void:
	var tadpole := _tadpole()
	assert_true(tadpole.is_creature())
	assert_eq(tadpole.display_name, "Têtard")
	assert_eq(tadpole.attack, 0)
	assert_eq(tadpole.defense, 0)
	assert_eq(tadpole.hp, 1)
	assert_eq(tadpole.attack_range, 1)
	assert_eq(tadpole.allegiance, "", "un Têtard n'a pas d'allégeance")
	assert_eq(tadpole.cost, 0)


func test_a_tadpole_is_a_baby_batrachian_not_a_batrachian() -> void:
	var tadpole := _tadpole()
	assert_eq(tadpole.race, "Bébé Batracien")
	assert_ne(tadpole.race, "Batracien", "les bonus des Batraciens ne s'appliquent pas aux Têtards")


func test_a_token_without_race_gives_a_clear_error() -> void:
	var tokens := loader.parse(HEADER + "oeuf,Œuf,0,0,1,1,,,,\n", "test.csv")
	assert_eq(tokens.size(), 0)
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (oeuf) : un jeton a une race."])


func test_a_token_with_zero_hp_gives_a_clear_error() -> void:
	loader.parse(HEADER + "oeuf,Œuf,0,0,0,1,Bébé Batracien,,,\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (oeuf) : PV : 0, alors que le minimum est 1."])


func _tadpole() -> CardData:
	var tokens := loader.load_file(TOKENS_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	for token: CardData in tokens:
		if token.id == CardIds.TADPOLE_TOKEN:
			return token
	fail_test("le jeton « %s » est absent de %s" % [CardIds.TADPOLE_TOKEN, TOKENS_PATH])
	return CardData.new()
