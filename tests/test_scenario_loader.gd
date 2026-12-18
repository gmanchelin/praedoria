extends GutTest
## ScenarioLoader : chargement des scénarios depuis data/scenarios.csv, une ligne par camp.

const SCENARIOS_PATH: String = "res://data/scenarios.csv"
const POC_SCENARIO: String = "invasion_du_grand_etang"
const HEADER: String = (
	"scenario,name,terrain,people,allegiance,plays_first,objective,threshold,from_opponent_turn,"
	+ "front_commander,back_commander\n"
)
const PEACE_ROW: String = "duel,Duel,marecage,Peuple A,Pacifistes,non,contenir_l_invasion,3,2,general,pretresse\n"
const CONQUEST_ROW: String = (
	"duel,Duel,marecage,Peuple B,Armée des prédateurs,oui,decimer_l_ennemi,7,,seigneur,grand_duc\n"
)

var loader: ScenarioLoader


func before_each() -> void:
	loader = ScenarioLoader.new()


func test_the_poc_scenario_is_loaded() -> void:
	var scenarios := loader.load_file(SCENARIOS_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	var scenario: ScenarioData = ScenarioLoader.find(scenarios, POC_SCENARIO)
	assert_not_null(scenario)
	assert_eq(scenario.display_name, "L'invasion du Grand-Étang")
	assert_eq(scenario.terrain_id, CardIds.SWAMP_TERRAIN)
	assert_eq(scenario.sides.size(), 2)
	var frogs: ScenarioSide = scenario.sides[0]
	var birds: ScenarioSide = scenario.sides[1]
	assert_eq(frogs.people, "Peuple du Grand-Étang")
	assert_eq(frogs.allegiance, "Pacifistes")
	assert_eq(frogs.objective.type, CardIds.CONTAIN_INVASION_OBJECTIVE)
	assert_eq(frogs.objective.threshold, 3)
	assert_eq(frogs.objective.from_opponent_turn, 2)
	assert_eq(birds.people, "Peuple des Prédateurs Aériens")
	assert_eq(birds.allegiance, "Armée des prédateurs")
	assert_eq(birds.objective.type, CardIds.DECIMATE_OBJECTIVE)
	assert_eq(birds.objective.threshold, 7)
	assert_eq(scenario.first_player_index(), 1, "les Prédateurs Aériens jouent en premier")
	assert_eq(frogs.front_commander_id, "general_batracien")
	assert_eq(frogs.back_commander_id, "pretresse_du_grand_etang")
	assert_eq(birds.front_commander_id, "seigneur_des_serres")
	assert_eq(birds.back_commander_id, "grand_duc_stratege")


func test_a_scenario_sets_up_the_match() -> void:
	var scenario: ScenarioData = loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW, "test.csv")[0]
	var swamp := TerrainData.new()
	swamp.id = CardIds.SWAMP_TERRAIN
	var commanders: Array[CommanderData] = _commanders(["grand_duc", "seigneur", "pretresse", "general"])
	var setup := MatchSetup.new()
	setup.apply_scenario(scenario, swamp, commanders)
	assert_eq(setup.terrain, swamp)
	assert_eq(setup.first_player_index, 1)
	assert_eq(setup.objectives.size(), 2)
	assert_eq(setup.objectives[0].type, CardIds.CONTAIN_INVASION_OBJECTIVE)
	assert_eq(setup.objectives[1].type, CardIds.DECIMATE_OBJECTIVE)
	assert_eq_deep(_ids(setup.front_commanders), ["general", "seigneur"])
	assert_eq_deep(_ids(setup.back_commanders), ["pretresse", "grand_duc"])


func test_before_the_match_a_player_can_swap_their_commanders() -> void:
	var scenario: ScenarioData = loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW, "test.csv")[0]
	var swamp := TerrainData.new()
	swamp.id = CardIds.SWAMP_TERRAIN
	var setup := MatchSetup.new()
	setup.apply_scenario(scenario, swamp, _commanders(["general", "pretresse", "seigneur", "grand_duc"]))
	setup.swap_starting_commanders(0)
	assert_eq_deep(_ids(setup.front_commanders), ["pretresse", "seigneur"])
	assert_eq_deep(_ids(setup.back_commanders), ["general", "grand_duc"])


func test_each_side_needs_both_commanders() -> void:
	loader.parse(HEADER + PEACE_ROW.replace(",general,", ",,") + CONQUEST_ROW, "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (duel) : le commandant de front est vide."])


func test_a_commander_cannot_command_both_lines() -> void:
	loader.parse(HEADER + PEACE_ROW.replace(",pretresse", ",general") + CONQUEST_ROW, "test.csv")
	assert_eq_deep(
		loader.errors, ["test.csv, ligne 2 (duel) : le même commandant ne peut pas commander les deux lignes."]
	)


func test_a_commander_id_is_in_snake_case() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace(",grand_duc", ",Grand-Duc"), "test.csv")
	assert_eq_deep(
		loader.errors,
		[
			"test.csv, ligne 3 (duel) : commandant d'arrière : l'id « Grand-Duc » n'est pas en snake_case"
			+ " (minuscules, chiffres et _)."
		]
	)


func test_an_unknown_objective_gives_a_clear_error() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace("decimer_l_ennemi", "tenir"), "test.csv")
	assert_eq_deep(
		loader.errors,
		["test.csv, ligne 3 (duel) : objectif inconnu : « tenir » (connus : contenir_l_invasion, decimer_l_ennemi)."]
	)


func test_plays_first_is_yes_or_no() -> void:
	loader.parse(HEADER + PEACE_ROW.replace(",non,", ",peut-être,") + CONQUEST_ROW, "test.csv")
	assert_eq_deep(
		loader.errors, ["test.csv, ligne 2 (duel) : joue en premier : « peut-être », au lieu de « oui » ou « non »."]
	)


func test_a_threshold_below_1_gives_a_clear_error() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace(",7,", ",0,"), "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 3 (duel) : seuil : 0, alors que le minimum est 1."])


func test_containing_the_invasion_needs_its_start_turn() -> void:
	loader.parse(HEADER + PEACE_ROW.replace(",3,2", ",3,") + CONQUEST_ROW, "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (duel) : tour adverse de départ : valeur manquante."])


func test_decimating_has_no_start_turn() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace(",7,", ",7,2"), "test.csv")
	assert_eq_deep(
		loader.errors,
		["test.csv, ligne 3 (duel) : tour adverse de départ : inutile pour l'objectif « decimer_l_ennemi »."]
	)


func test_a_scenario_has_one_side_per_player() -> void:
	var scenarios := loader.parse(HEADER + PEACE_ROW, "test.csv")
	assert_eq(scenarios.size(), 0)
	assert_eq_deep(loader.errors, ["test.csv (duel) : 1 camp(s), il en faut 2."])


func test_exactly_one_side_plays_first() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace(",oui,", ",non,"), "test.csv")
	assert_eq_deep(loader.errors, ["test.csv (duel) : un seul camp joue en premier, pas 0."])


func test_the_rows_of_a_scenario_share_its_name_and_terrain() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace("Duel,marecage", "Autre duel,plaine"), "test.csv")
	assert_eq_deep(
		loader.errors,
		[
			"test.csv, ligne 3 (duel) : le nom diffère de celui de la ligne 2.",
			"test.csv, ligne 3 (duel) : le terrain diffère de celui de la ligne 2.",
		]
	)


func test_a_missing_column_gives_a_clear_error() -> void:
	loader.parse("scenario,name\nduel,Duel\n", "test.csv")
	assert_eq_deep(
		loader.errors,
		[
			"test.csv : colonne(s) manquante(s) dans l'en-tête : terrain, people, allegiance, plays_first,"
			+ " objective, threshold, from_opponent_turn, front_commander, back_commander."
		]
	)


func _commanders(ids: Array[String]) -> Array[CommanderData]:
	var result: Array[CommanderData] = []
	for id: String in ids:
		var commander := CommanderData.new()
		commander.id = id
		result.append(commander)
	return result


func _ids(commanders: Array[CommanderData]) -> Array[String]:
	var result: Array[String] = []
	for commander: CommanderData in commanders:
		result.append(commander.id)
	return result
