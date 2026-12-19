extends GutTest
## TerrainLoader : chargement des terrains depuis data/terrains.csv.

const TERRAINS_PATH: String = "res://data/terrains.csv"
const HEADER: String = "id,name,race,attack,defense,hp,token\n"

var loader: TerrainLoader


func before_each() -> void:
	loader = TerrainLoader.new()


func test_the_swamp_is_loaded_with_its_bonus_and_its_token() -> void:
	var terrains := loader.load_file(TERRAINS_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	var swamp: TerrainData = TerrainLoader.find(terrains, CardIds.SWAMP_TERRAIN)
	assert_not_null(swamp)
	assert_eq(swamp.display_name, "Marécage")
	assert_eq(swamp.bonus_race, "Batracien")
	assert_eq(swamp.bonus_attack, 0)
	assert_eq(swamp.bonus_defense, 0)
	assert_eq(swamp.bonus_hp, 1)
	assert_eq(swamp.main_phase_token_id, CardIds.TADPOLE_TOKEN)


func test_a_neutral_terrain_has_no_race_and_no_token() -> void:
	var terrains := loader.parse(HEADER + "plaine,Plaine,,0,0,0,\n", "test.csv")
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	assert_eq(terrains[0].bonus_race, "")
	assert_eq(terrains[0].main_phase_token_id, "")


func test_an_unknown_terrain_is_not_found() -> void:
	assert_null(TerrainLoader.find(loader.load_file(TERRAINS_PATH), "desert"))


func test_a_terrain_without_name_gives_a_clear_error() -> void:
	var terrains := loader.parse(HEADER + "plaine,,,0,0,0,\n", "test.csv")
	assert_eq(terrains.size(), 0)
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (plaine) : le nom est vide."])


func test_a_negative_bonus_gives_a_clear_error() -> void:
	loader.parse(HEADER + "plaine,Plaine,Oiseau,-1,0,0,\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (plaine) : attaque : -1, alors que le minimum est 0."])


func test_a_bonus_without_race_gives_a_clear_error() -> void:
	loader.parse(HEADER + "plaine,Plaine,,1,0,0,\n", "test.csv")
	assert_eq_deep(
		loader.errors, ["test.csv, ligne 2 (plaine) : un bonus sans race : il ne s'appliquerait à aucune créature."]
	)


func test_a_terrain_described_twice_gives_a_clear_error() -> void:
	loader.parse(HEADER + "plaine,Plaine,,0,0,0,\nplaine,Plaine,,0,0,0,\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 3 (plaine) : l'id « plaine » est déjà utilisé ligne 2."])


func test_a_missing_column_gives_a_clear_error() -> void:
	loader.parse("id,name\nplaine,Plaine\n", "test.csv")
	assert_eq_deep(
		loader.errors,
		["test.csv : colonne(s) manquante(s) dans l'en-tête : race, attack, defense, hp, token."]
	)
