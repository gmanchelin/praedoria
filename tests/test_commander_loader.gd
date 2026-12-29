extends GutTest
## CommanderLoader : chargement des commandants depuis data/.

const COMMANDERS_PATH: String = "res://data/commanders.csv"

var loader: CommanderLoader


func before_each() -> void:
	loader = CommanderLoader.new()


## Deux commandants par peuple pour le POC ; le Peuple du Grand-Étang a aussi les deux héros
## provisoires d'une escarmouche (T42).
func test_poc_commanders_load_two_per_people_and_the_two_heroes() -> void:
	var commanders := loader.load_file(COMMANDERS_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	assert_eq(commanders.size(), 6)
	var count_by_people: Dictionary[String, int] = {}
	var ids: Array[String] = []
	for commander: CommanderData in commanders:
		count_by_people[commander.people] = count_by_people.get(commander.people, 0) + 1
		ids.append(commander.id)
	assert_eq_deep(count_by_people, {
		"Peuple du Grand-Étang": 4,
		"Peuple des Prédateurs Aériens": 2,
	})
	assert_eq_deep(ids, [
		"general_batracien", "pretresse_du_grand_etang", "seigneur_des_serres", "grand_duc_stratege",
		"heros_guerrier", "heros_lettre",
	])


func test_commander_fields_are_read() -> void:
	var commanders := loader.load_file(COMMANDERS_PATH)
	var general := commanders[0]
	assert_eq(general.id, "general_batracien")
	assert_eq(general.display_name, "Torita, Shogun Kaeru")
	assert_string_contains(general.front_effect_text, "invoquez un jeton Têtard")
	assert_string_contains(general.back_effect_text, "+1/+1")


func test_missing_back_effect_gives_a_clear_error() -> void:
	var csv := "id,people,name,front_effect,back_effect\nchef,Peuple du Grand-Étang,Chef,Engager : piochez.,\n"
	var commanders := loader.parse(csv, "test.csv")
	assert_eq(commanders.size(), 0)
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (chef) : l'effet d'arrière est vide."])


func test_duplicate_id_gives_a_clear_error() -> void:
	var row := "chef,Peuple du Grand-Étang,Chef,Engager : piochez.,Engager : soignez.\n"
	loader.parse("id,people,name,front_effect,back_effect\n" + row + row, "test.csv")
	assert_eq(loader.errors.size(), 1)
	assert_string_contains(loader.errors[0], "déjà utilisé ligne 2")
