extends GutTest
## ScenarioLoader : chargement des scénarios depuis data/scenarios.csv, une ligne par camp.

const SCENARIOS_PATH: String = "res://data/scenarios.csv"
const POC_SCENARIO: String = "invasion_du_grand_etang"
const NO_EQUIPMENT: Array[EquipmentData] = []
const HEADER: String = (
	"scenario,name,terrain,starting_resources,pre_combat_swap,people,allegiance,plays_first,objective,threshold,"
	+ "from_opponent_turn,from_own_turn,front_commander,back_commander,objective_text,oracle_text\n"
)
const PEACE_ROW: String = (
	"duel,Duel,marecage,1,oui,Peuple A,Pacifistes,non,contenir_l_invasion,3,2,,general,pretresse,"
	+ "Tenez {threshold} fois dès le {from_opponent_turn}e tour adverse.,\n"
)
const CONQUEST_ROW: String = (
	"duel,Duel,marecage,1,oui,Peuple B,Armée des prédateurs,oui,decimer_l_ennemi,7,,2,seigneur,grand_duc,"
	+ "Tuez {threshold} créatures ou videz son plateau dès votre {from_own_turn}e tour.,Ils en voudront {threshold}.\n"
)
## Une escarmouche en embuscade (T41) : 3 ressources de départ, pas d'échange des commandants avant le
## combat, et des bandits sans commandants, qui jouent en premier.
const ROUT_ROW: String = (
	"embuscade,Embuscade,route,3,non,Peuple A,Pacifistes,non,mettre_en_fuite,5,,,guerrier,lettre,"
	+ "Détruisez {threshold} créatures.,\n"
)
const LOOT_ROW: String = (
	"embuscade,Embuscade,route,3,non,Bandits,Détrousseurs,oui,detrousser,4,,,,,Volez {threshold} fois.,\n"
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
	assert_eq(frogs.objective.from_own_turn, 0, "la Paix n'a pas de tour de départ à elle")
	assert_eq(birds.people, "Peuple des Prédateurs Aériens")
	assert_eq(birds.allegiance, "Armée des prédateurs")
	assert_eq(birds.objective.type, CardIds.DECIMATE_OBJECTIVE)
	assert_eq(birds.objective.threshold, 8)
	assert_eq(birds.objective.from_opponent_turn, 0, "la Conquête n'a pas de tour adverse de départ")
	assert_eq(birds.objective.from_own_turn, 2)
	assert_eq(scenario.first_player_index(), 1, "les Prédateurs Aériens jouent en premier")
	assert_eq(frogs.front_commander_id, "general_batracien")
	assert_eq(frogs.back_commander_id, "pretresse_du_grand_etang")
	assert_eq(birds.front_commander_id, "seigneur_des_serres")
	assert_eq(birds.back_commander_id, "grand_duc_stratege")


## L'écran d'avant-combat : chaque camp a sa condition de victoire en clair, et ce qu'en prédit
## l'Oracle au camp adverse ; leurs chiffres sont ceux de l'objectif.
func test_each_side_has_its_objective_in_plain_words_and_the_oracle_prediction() -> void:
	var scenario: ScenarioData = loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW, "test.csv")[0]
	assert_eq(scenario.sides[0].objective_description(), "Tenez 3 fois dès le 2e tour adverse.")
	assert_eq(scenario.sides[0].oracle_prediction(), "", "l'Oracle peut ne rien en dire")
	assert_eq(scenario.sides[1].objective_description(), "Tuez 7 créatures ou videz son plateau dès votre 2e tour.")
	assert_eq(scenario.sides[1].oracle_prediction(), "Ils en voudront 7.")


func test_the_texts_of_the_poc_scenario_give_its_numbers() -> void:
	var scenario: ScenarioData = ScenarioLoader.find(loader.load_file(SCENARIOS_PATH), POC_SCENARIO)
	var frogs: ScenarioSide = scenario.sides[0]
	var birds: ScenarioSide = scenario.sides[1]
	assert_string_starts_with(frogs.objective_description(), "À partir du 2e tour de l’adversaire,")
	assert_string_ends_with(frogs.objective_description(), "3 compteurs Paix = victoire.")
	assert_string_contains(birds.objective_description(), "; à partir de votre 2e tour, +1 à la fin de votre tour")
	assert_string_ends_with(birds.objective_description(), "8 compteurs Conquête = victoire.")
	assert_eq(birds.oracle_prediction(), "Les serres ne quitteront pas l’étang avant d’avoir fauché 8 des nôtres.")


func test_the_objective_in_plain_words_is_required() -> void:
	var text := "Tuez {threshold} créatures ou videz son plateau dès votre {from_own_turn}e tour."
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace(text, ""), "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 3 (duel) : la condition de victoire en clair est vide."])


func test_an_unknown_mark_in_a_text_gives_a_clear_error() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace("voudront {threshold}", "voudront {seuil}"), "test.csv")
	assert_eq_deep(
		loader.errors,
		[
			"test.csv, ligne 3 (duel) : oracle_text : marque inconnue « {seuil} »"
			+ " (connues : {threshold}, {from_opponent_turn}, {from_own_turn})."
		]
	)


func test_a_scenario_sets_up_the_match() -> void:
	var scenario: ScenarioData = loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW, "test.csv")[0]
	var swamp := TerrainData.new()
	swamp.id = CardIds.SWAMP_TERRAIN
	var commanders: Array[CommanderData] = _commanders(["grand_duc", "seigneur", "pretresse", "general"])
	var setup := MatchSetup.new()
	setup.apply_scenario(scenario, swamp, commanders, NO_EQUIPMENT)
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
	setup.apply_scenario(scenario, swamp, _commanders(["general", "pretresse", "seigneur", "grand_duc"]), NO_EQUIPMENT)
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
		[
			"test.csv, ligne 3 (duel) : objectif inconnu : « tenir » (connus : contenir_l_invasion,"
			+ " decimer_l_ennemi, mettre_en_fuite, detrousser)."
		]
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


func test_decimating_has_no_opponent_start_turn() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace(",7,,2,", ",7,2,2,"), "test.csv")
	assert_eq_deep(
		loader.errors,
		["test.csv, ligne 3 (duel) : tour adverse de départ : inutile pour l'objectif « decimer_l_ennemi »."]
	)


func test_decimating_needs_its_own_start_turn() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace(",7,,2,", ",7,,,"), "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 3 (duel) : tour de départ : valeur manquante."])


func test_containing_the_invasion_has_no_own_start_turn() -> void:
	loader.parse(HEADER + PEACE_ROW.replace(",3,2,,", ",3,2,2,") + CONQUEST_ROW, "test.csv")
	assert_eq_deep(
		loader.errors,
		["test.csv, ligne 2 (duel) : tour de départ : inutile pour l'objectif « contenir_l_invasion »."]
	)


func test_a_scenario_has_one_side_per_player() -> void:
	var scenarios := loader.parse(HEADER + PEACE_ROW, "test.csv")
	assert_eq(scenarios.size(), 0)
	assert_eq_deep(loader.errors, ["test.csv (duel) : 1 camp(s), il en faut 2."])


func test_exactly_one_side_plays_first() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace(",oui,decimer", ",non,decimer"), "test.csv")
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


# --- Escarmouche (T41) : ressources de départ, échange avant le combat, camp sans commandants --------


func test_the_poc_scenario_keeps_its_format() -> void:
	var scenario: ScenarioData = ScenarioLoader.find(loader.load_file(SCENARIOS_PATH), POC_SCENARIO)
	assert_eq(scenario.starting_resources, 1)
	assert_true(scenario.pre_combat_swap_allowed)
	assert_true(scenario.sides[0].has_commanders())
	assert_true(scenario.sides[1].has_commanders())


func test_a_skirmish_scenario_is_loaded() -> void:
	var scenario: ScenarioData = loader.parse(HEADER + ROUT_ROW + LOOT_ROW, "test.csv")[0]
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	assert_eq(scenario.starting_resources, 3)
	assert_false(scenario.pre_combat_swap_allowed, "une embuscade : pas d'échange avant le combat")
	assert_eq(scenario.first_player_index(), 1, "les bandits jouent en premier")
	assert_eq(scenario.sides[0].objective.type, CardIds.ROUT_OBJECTIVE)
	assert_eq(scenario.sides[0].objective.threshold, 5)
	assert_eq(scenario.sides[0].objective_description(), "Détruisez 5 créatures.")
	assert_true(scenario.sides[0].has_commanders())
	assert_eq(scenario.sides[1].objective.type, CardIds.LOOT_OBJECTIVE)
	assert_eq(scenario.sides[1].objective.threshold, 4)
	assert_false(scenario.sides[1].has_commanders(), "les bandits ordinaires n'ont pas de commandants")
	assert_eq(scenario.sides[1].front_commander_id, "")
	assert_eq(scenario.sides[1].back_commander_id, "")


## Un camp sans commandants face à un camp qui en a deux : null pour lui, et rien à échanger.
func test_a_skirmish_scenario_sets_up_the_match() -> void:
	var scenario: ScenarioData = loader.parse(HEADER + ROUT_ROW + LOOT_ROW, "test.csv")[0]
	var road := TerrainData.new()
	road.id = "route"
	var setup := MatchSetup.new()
	setup.apply_scenario(scenario, road, _commanders(["guerrier", "lettre"]), NO_EQUIPMENT)
	assert_eq(setup.starting_resources, 3)
	assert_false(setup.pre_combat_swap_allowed)
	assert_eq(setup.front_commanders[0].id, "guerrier")
	assert_eq(setup.back_commanders[0].id, "lettre")
	assert_null(setup.front_commanders[1])
	assert_null(setup.back_commanders[1])
	assert_true(setup.has_commanders(0))
	assert_false(setup.has_commanders(1))


## La règle tient dans MatchSetup, pas seulement dans l'écran d'avant-combat.
func test_a_scenario_can_forbid_swapping_commanders_before_the_combat() -> void:
	var scenario: ScenarioData = loader.parse(HEADER + ROUT_ROW + LOOT_ROW, "test.csv")[0]
	var road := TerrainData.new()
	road.id = "route"
	var setup := MatchSetup.new()
	setup.apply_scenario(scenario, road, _commanders(["guerrier", "lettre"]), NO_EQUIPMENT)
	assert_false(setup.can_swap_starting_commanders(0))
	assert_false(setup.swap_starting_commanders(0))
	assert_eq(setup.front_commanders[0].id, "guerrier", "rien n'a bougé")
	assert_eq(setup.back_commanders[0].id, "lettre")
	setup.pre_combat_swap_allowed = true
	assert_true(setup.can_swap_starting_commanders(0))
	assert_false(setup.can_swap_starting_commanders(1), "un camp sans commandants n'a rien à échanger")
	assert_false(setup.swap_starting_commanders(1))
	assert_true(setup.swap_starting_commanders(0))
	assert_eq(setup.front_commanders[0].id, "lettre")


func test_empty_starting_resources_are_those_of_the_rules() -> void:
	var rows: String = (PEACE_ROW + CONQUEST_ROW).replace("marecage,1,oui", "marecage,,oui")
	var scenario: ScenarioData = loader.parse(HEADER + rows, "test.csv")[0]
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	assert_eq(scenario.starting_resources, RulesConfig.DEFAULT_STARTING_RESOURCES)


func test_starting_resources_are_a_number_from_1_to_the_maximum() -> void:
	loader.parse(HEADER + (PEACE_ROW + CONQUEST_ROW).replace("marecage,1,oui", "marecage,0,oui"), "test.csv")
	assert_eq_deep(
		loader.errors, ["test.csv, ligne 2 (duel) : ressources de départ : 0, alors que le minimum est 1."]
	)
	loader.parse(HEADER + (PEACE_ROW + CONQUEST_ROW).replace("marecage,1,oui", "marecage,11,oui"), "test.csv")
	assert_eq_deep(
		loader.errors, ["test.csv, ligne 2 (duel) : ressources de départ : 11, alors que le maximum est 10."]
	)
	loader.parse(HEADER + (PEACE_ROW + CONQUEST_ROW).replace("marecage,1,oui", "marecage,trois,oui"), "test.csv")
	assert_eq_deep(
		loader.errors,
		["test.csv, ligne 2 (duel) : ressources de départ : « trois » n'est pas un nombre entier."]
	)


func test_the_swap_before_the_combat_is_yes_or_no() -> void:
	loader.parse(HEADER + (PEACE_ROW + CONQUEST_ROW).replace("marecage,1,oui", "marecage,1,"), "test.csv")
	assert_eq_deep(
		loader.errors,
		[
			"test.csv, ligne 2 (duel) : échange des commandants avant le combat : «  », au lieu de « oui »"
			+ " ou « non »."
		]
	)


func test_the_rows_of_a_scenario_share_its_starting_resources_and_its_swap_rule() -> void:
	loader.parse(HEADER + PEACE_ROW + CONQUEST_ROW.replace("marecage,1,oui", "marecage,3,non"), "test.csv")
	assert_eq_deep(
		loader.errors,
		[
			"test.csv, ligne 3 (duel) : les ressources de départ diffèrent de celles de la ligne 2.",
			"test.csv, ligne 3 (duel) : l'échange des commandants avant le combat diffère de celui de la ligne 2.",
		]
	)


## Aucun commandant est permis ; un seul reste une erreur, sur l'une ou l'autre ligne.
func test_a_side_with_a_single_commander_is_an_error() -> void:
	loader.parse(HEADER + ROUT_ROW + LOOT_ROW.replace(",,,Volez", ",,chef,Volez"), "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 3 (embuscade) : le commandant de front est vide."])
	loader.parse(HEADER + ROUT_ROW + LOOT_ROW.replace(",,,Volez", ",chef,,Volez"), "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 3 (embuscade) : le commandant d'arrière est vide."])


func test_the_skirmish_objectives_need_no_start_turn() -> void:
	loader.parse(HEADER + ROUT_ROW.replace(",5,,,", ",5,2,,") + LOOT_ROW.replace(",4,,,", ",4,,2,"), "test.csv")
	assert_eq_deep(
		loader.errors,
		[
			"test.csv, ligne 2 (embuscade) : tour adverse de départ : inutile pour l'objectif « mettre_en_fuite ».",
			"test.csv, ligne 3 (embuscade) : tour de départ : inutile pour l'objectif « detrousser ».",
		]
	)


func test_a_missing_column_gives_a_clear_error() -> void:
	loader.parse("scenario,name\nduel,Duel\n", "test.csv")
	assert_eq_deep(
		loader.errors,
		[
			"test.csv : colonne(s) manquante(s) dans l'en-tête : terrain, starting_resources, pre_combat_swap,"
			+ " people, allegiance, plays_first, objective, threshold, from_opponent_turn, from_own_turn,"
			+ " front_commander, back_commander, objective_text, oracle_text."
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
