extends GutTest
## AllegianceLoader : chargement des allégeances et de leur lore depuis data/allegiances.csv (T08b).

const ALLEGIANCES_PATH: String = "res://data/allegiances.csv"
const HEADER: String = "allegiance,lore\n"

var loader: AllegianceLoader


func before_each() -> void:
	loader = AllegianceLoader.new()


func test_the_allegiances_of_the_poc_have_their_lore() -> void:
	var allegiances := loader.load_file(ALLEGIANCES_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	var names: Array[String] = []
	for allegiance: AllegianceData in allegiances:
		names.append(allegiance.allegiance_name)
		assert_ne(allegiance.lore, "", allegiance.allegiance_name)
	assert_has(names, "Pacifistes")
	assert_has(names, "Armée des prédateurs")


func test_the_lore_keeps_its_commas() -> void:
	var allegiances := loader.parse(HEADER + "Pacifistes,\"Des proies, pas des esclaves.\"\n", "test.csv")
	assert_eq(allegiances[0].lore, "Des proies, pas des esclaves.")


func test_an_allegiance_without_lore_gives_a_clear_error() -> void:
	var allegiances := loader.parse(HEADER + "Pacifistes,\n", "test.csv")
	assert_eq(allegiances.size(), 0)
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (Pacifistes) : le lore est vide."])


func test_an_allegiance_described_twice_gives_a_clear_error() -> void:
	loader.parse(HEADER + "Pacifistes,a\nPacifistes,b\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 3 (Pacifistes) : « Pacifistes » est déjà décrit ligne 2."])


func test_an_allegiance_without_name_gives_a_clear_error() -> void:
	loader.parse(HEADER + ",Un lore sans nom.\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (sans nom) : le nom est vide."])
