extends GutTest
## RaceLoader : chargement des races et de leurs traits depuis data/races.csv.

const RACES_PATH: String = "res://data/races.csv"
const HEADER: String = "race,traits\n"

var loader: RaceLoader


func before_each() -> void:
	loader = RaceLoader.new()


func test_the_races_of_the_poc_are_loaded_with_their_traits() -> void:
	var races := loader.load_file(RACES_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	assert_eq_deep(_find(races, "Batracien").traits, [CardIds.BATRAMORPHOSIS_TRAIT])
	assert_eq_deep(_find(races, "Oiseau").traits, [CardIds.FLYING_TRAIT])
	assert_eq(_find(races, "Bébé Batracien").traits.size(), 0, "les Têtards n'ont aucun trait")


func test_several_traits_are_parsed_into_a_list() -> void:
	var races := loader.parse(HEADER + "Oiseau,\"Vol, Contre-attaque\"\n", "test.csv")
	assert_eq_deep(races[0].traits, ["Vol", "Contre-attaque"])


func test_a_race_without_name_gives_a_clear_error() -> void:
	var races := loader.parse(HEADER + ",Vol\n", "test.csv")
	assert_eq(races.size(), 0)
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (sans nom) : le nom est vide."])


func test_a_race_described_twice_gives_a_clear_error() -> void:
	loader.parse(HEADER + "Oiseau,Vol\nOiseau,\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 3 (Oiseau) : « Oiseau » est déjà décrit ligne 2."])


func test_a_missing_column_gives_a_clear_error() -> void:
	loader.parse("race\nOiseau\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv : colonne(s) manquante(s) dans l'en-tête : traits."])


func _find(races: Array[RaceData], race_name: String) -> RaceData:
	for race: RaceData in races:
		if race.race_name == race_name:
			return race
	fail_test("race « %s » introuvable dans %s" % [race_name, RACES_PATH])
	return RaceData.new()
