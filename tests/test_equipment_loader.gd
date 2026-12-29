extends GutTest
## EquipmentLoader : chargement des équipements depuis data/ (T47 ; GDD, L'équipement et les maîtrises).

const HEADER: String = "id,name,effect,start_commander,start_line\n"

var loader: EquipmentLoader


func before_each() -> void:
	loader = EquipmentLoader.new()


func test_an_item_to_find_has_no_starting_place() -> void:
	var equipment := loader.parse(HEADER + "arc,Arc,Engager : tirez.,,\n", "test.csv")
	assert_eq_deep(loader.errors, [] as Array[String])
	assert_eq(equipment.size(), 1)
	assert_eq(equipment[0].id, "arc")
	assert_eq(equipment[0].display_name, "Arc")
	assert_eq(equipment[0].effect_text, "Engager : tirez.")
	assert_false(equipment[0].has_starting_place())


func test_a_starting_item_has_its_commander_and_its_line() -> void:
	var csv := HEADER + "epee,Épée,Engager : frappez.,chef,front\nbouclier,Bouclier,Engager : parez.,chef,back\n"
	var equipment := loader.parse(csv, "test.csv")
	assert_eq_deep(loader.errors, [] as Array[String])
	assert_true(equipment[0].has_starting_place())
	assert_eq(equipment[0].starting_commander_id, "chef")
	assert_eq(equipment[0].starting_line, Board.Line.FRONT)
	assert_eq(equipment[1].starting_line, Board.Line.BACK)
	assert_eq(EquipmentLoader.find(equipment, "bouclier"), equipment[1])
	assert_null(EquipmentLoader.find(equipment, "arc"))


func test_a_missing_effect_gives_a_clear_error() -> void:
	assert_eq(loader.parse(HEADER + "arc,Arc,,,\n", "test.csv").size(), 0)
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (arc) : l'effet est vide."])


func test_a_missing_name_gives_a_clear_error() -> void:
	loader.parse(HEADER + "arc,,Engager : tirez.,,\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (arc) : le nom est vide."])


func test_a_duplicate_id_gives_a_clear_error() -> void:
	var row := "arc,Arc,Engager : tirez.,,\n"
	loader.parse(HEADER + row + row, "test.csv")
	assert_eq(loader.errors.size(), 1)
	assert_string_contains(loader.errors[0], "déjà utilisé ligne 2")


func test_a_starting_line_without_a_commander_gives_a_clear_error() -> void:
	loader.parse(HEADER + "arc,Arc,Engager : tirez.,,front\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (arc) : une ligne de départ sans commandant de départ."])


func test_an_unknown_starting_line_gives_a_clear_error() -> void:
	loader.parse(HEADER + "arc,Arc,Engager : tirez.,chef,\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (arc) : un commandant de départ sans ligne de départ."])
	loader.parse(HEADER + "arc,Arc,Engager : tirez.,chef,devant\n", "test.csv")
	assert_string_contains(loader.errors[0], "« devant »")


## Un emplacement ne reçoit qu'un équipement, dès les données.
func test_two_items_cannot_start_in_the_same_place() -> void:
	var csv := HEADER + "epee,Épée,Engager : frappez.,chef,front\narc,Arc,Engager : tirez.,chef,front\n"
	assert_eq(loader.parse(csv, "test.csv").size(), 0)
	assert_eq_deep(
		loader.errors,
		["test.csv, ligne 3 (arc) : l'emplacement de départ est déjà pris par l'équipement de la ligne 2."]
	)


func test_a_missing_column_gives_a_clear_error() -> void:
	loader.parse("id,name,effect\narc,Arc,Engager : tirez.\n", "test.csv")
	assert_eq(loader.errors.size(), 1)
	assert_string_contains(loader.errors[0], "start_commander, start_line")
