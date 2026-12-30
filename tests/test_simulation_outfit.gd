extends GutTest
## L'équipement et les maîtrises d'une simulation (T49) : ce que comprennent les options --equipement et
## --maitrises (SimulationOutfit), ce qu'elles refusent, avec quel message, et ce qu'en dit le bilan.

const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const WARRIOR: String = "heros_guerrier"
const SCHOLAR: String = "heros_lettre"
const FIRST_SEED: int = 1
const GAME_COUNT: int = 3
## La tenue de départ (data/equipment.csv), telle que la donne _worn.
const STARTING_OUTFIT: Array[String] = [
	"heros_guerrier 0 epee_de_bois", "heros_guerrier 1 bouclier_de_bois",
	"heros_lettre 0 longue_vue", "heros_lettre 1 trousse_de_simples",
]


# --- L'équipement ---------------------------------------------------------------------------------


func test_the_lines_of_the_expected_outfits_are_those_of_the_board() -> void:
	assert_eq([FRONT, BACK], [0, 1], "les numéros écrits dans les tenues attendues")


func test_an_empty_outfit_changes_nothing() -> void:
	for outfit: SimulationOutfit in [SimulationOutfit.new(), SimulationOutfit.new(" ", " ")]:
		var setup: MatchSetup = _setup()
		assert_true(outfit.is_default())
		assert_eq(outfit.apply(setup), "")
		assert_eq_deep(_worn(setup), STARTING_OUTFIT)
		assert_true(setup.active_masteries().is_empty())
	assert_false(SimulationOutfit.new("heros_guerrier:front:vide").is_default())
	assert_false(SimulationOutfit.new("", "heros_guerrier:garde_haute").is_default())


func test_an_entry_replaces_the_item_of_its_place() -> void:
	_assert_worn("heros_guerrier:front:epee_de_fer", [
		"heros_guerrier 0 epee_de_fer", "heros_guerrier 1 bouclier_de_bois",
		"heros_lettre 0 longue_vue", "heros_lettre 1 trousse_de_simples",
	])


func test_a_place_can_be_left_empty() -> void:
	_assert_worn("heros_guerrier:front:vide,heros_lettre:arriere:vide", [
		"heros_guerrier 1 bouclier_de_bois", "heros_lettre 0 longue_vue",
	])


## Un objet est unique : il quitte l'emplacement où il était, qui reste vide.
func test_an_item_worn_elsewhere_leaves_its_former_place() -> void:
	_assert_worn("heros_lettre:arriere:epee_de_bois", [
		"heros_guerrier 1 bouclier_de_bois", "heros_lettre 0 longue_vue", "heros_lettre 1 epee_de_bois",
	])


## Les entrées s'appliquent dans l'ordre : deux suffisent pour échanger deux objets.
func test_two_entries_swap_two_items() -> void:
	_assert_worn("heros_guerrier:front:longue_vue, heros_lettre:front:epee_de_bois", [
		"heros_guerrier 0 longue_vue", "heros_guerrier 1 bouclier_de_bois",
		"heros_lettre 0 epee_de_bois", "heros_lettre 1 trousse_de_simples",
	])


func test_the_back_line_has_several_spellings() -> void:
	for line_name: String in ["arriere", "arrière", "back"]:
		var setup: MatchSetup = _setup()
		assert_eq(SimulationOutfit.new("heros_guerrier:%s:arc_de_fer" % line_name).apply(setup), "", line_name)
		assert_eq(setup.equipment_holder("arc_de_fer").line, BACK, line_name)
		assert_null(setup.equipment_holder("bouclier_de_bois"), line_name)


# --- Les maîtrises --------------------------------------------------------------------------------


func test_an_improvement_keeps_the_equipment() -> void:
	var setup: MatchSetup = _setup()
	assert_eq(SimulationOutfit.new("", "heros_guerrier:garde_haute,heros_lettre:main_douce").apply(setup), "")
	assert_eq(setup.mastery_of(WARRIOR), "garde_haute")
	assert_eq(setup.mastery_of(SCHOLAR), "main_douce")
	assert_eq_deep(_worn(setup), STARTING_OUTFIT)


## Une technique prend la place de l'équipement de sa ligne : « front » si l'option ne dit rien.
func test_a_technique_takes_the_line_it_is_given() -> void:
	var expected: Dictionary[String, Board.Line] = {"": FRONT, ":front": FRONT, ":arriere": BACK}
	for suffix: String in expected:
		var setup: MatchSetup = _setup()
		assert_eq(SimulationOutfit.new("", "heros_lettre:feinte" + suffix).apply(setup), "", suffix)
		var scholar: CommanderData = _bearer(setup, SCHOLAR)
		var line: Board.Line = expected[suffix]
		var other_line: Board.Line = BACK if line == FRONT else FRONT
		assert_true(scholar.has_technique_on(line), suffix)
		assert_null(scholar.equipment_on(line), suffix)
		assert_not_null(scholar.equipment_on(other_line), suffix)


func test_the_equipment_and_the_masteries_go_together() -> void:
	var setup: MatchSetup = _setup()
	var outfit := SimulationOutfit.new("heros_guerrier:front:epee_de_fer", "heros_guerrier:garde_haute")
	assert_eq(outfit.apply(setup), "")
	assert_true(_bearer(setup, WARRIOR).is_improved_on(FRONT))
	assert_eq(setup.equipment_holder("epee_de_fer").commander_id, WARRIOR)


## On se bat en embuscade avec ce qu'on portait : la simulation le choisit avant.
func test_an_ambush_accepts_the_outfit() -> void:
	var setup: MatchSetup = _setup(MatchFactory.AMBUSH_SCENARIO)
	assert_false(setup.can_change_equipment())
	var outfit := SimulationOutfit.new("heros_guerrier:front:arc_de_fer", "heros_lettre:feinte:arriere")
	assert_eq(outfit.apply(setup), "")
	assert_eq(setup.equipment_holder("arc_de_fer").commander_id, WARRIOR)
	assert_eq(setup.mastery_of(SCHOLAR), "feinte")


# --- Les refus ------------------------------------------------------------------------------------


func test_a_badly_written_equipment_is_refused() -> void:
	for entry: String in [
		"epee_de_fer", "heros_guerrier:epee_de_fer", "heros_guerrier:milieu:epee_de_fer",
		"heros_guerrier:front:epee_de_fer:deux",
	]:
		_assert_refused(entry, "", SimulationOutfit.EQUIPMENT_FORMAT % entry)


func test_a_badly_written_mastery_is_refused() -> void:
	for entry: String in [
		"garde_haute", "heros_guerrier:feinte:milieu", "heros_guerrier:feinte:front:deux",
	]:
		_assert_refused("", entry, SimulationOutfit.MASTERY_FORMAT % entry)


func test_an_unknown_commander_is_refused_with_the_known_ones() -> void:
	var why_not: String = (
		"le commandant « general_batracien » ne porte pas d'équipement dans ce scénario"
		+ " (heros_guerrier, heros_lettre)."
	)
	_assert_refused("general_batracien:front:epee_de_fer", "", why_not)
	_assert_refused("", "general_batracien:feinte", why_not)


func test_an_unknown_item_is_refused_with_the_known_ones() -> void:
	var why_not: String = SimulationOutfit.new("heros_guerrier:front:hache").apply(_setup())
	assert_string_starts_with(why_not, "l'équipement « hache » n'existe pas (epee_de_bois, ")
	assert_string_contains(why_not, "arc_de_fer")


func test_a_mastery_the_hero_cannot_learn_is_refused() -> void:
	_assert_refused("", "heros_lettre:garde_haute", "Le lettré ne peut pas apprendre Garde haute.")
	_assert_refused(
		"", "heros_guerrier:botte_secrete",
		"la maîtrise « botte_secrete » n'existe pas (garde_haute, feinte, main_douce, oeil_vif)."
	)
	_assert_refused(
		"", "heros_lettre:main_douce,heros_lettre:oeil_vif", "Un commandant n'a qu'une maîtrise active à la fois."
	)


## Les commandants du POC ont des effets fixes ; sans option, son match se joue comme avant.
func test_the_poc_refuses_any_outfit_but_the_default_one() -> void:
	var why_not: String = "aucun commandant de ce scénario ne porte d'équipement."
	for outfit: SimulationOutfit in [
		SimulationOutfit.new("heros_guerrier:front:epee_de_fer"), SimulationOutfit.new("", "heros_guerrier:feinte"),
	]:
		assert_eq(outfit.apply(_setup(MatchFactory.POC_SCENARIO)), why_not)
	assert_eq(SimulationOutfit.new().apply(_setup(MatchFactory.POC_SCENARIO)), "")


# --- Dire la tenue --------------------------------------------------------------------------------


func test_the_outfit_is_described_hero_by_hero() -> void:
	var setup: MatchSetup = _setup()
	assert_eq_deep(SimulationOutfit.describe(setup), [
		"Le guerrier : Épée de bois (ligne de front), Bouclier de bois (ligne arrière)",
		"Le lettré : Longue-vue (ligne de front), Trousse de simples (ligne arrière)",
	] as Array[String])
	var outfit := SimulationOutfit.new(
		"heros_guerrier:arriere:vide", "heros_guerrier:garde_haute,heros_lettre:feinte:arriere"
	)
	assert_eq(outfit.apply(setup), "")
	assert_eq_deep(SimulationOutfit.describe(setup), [
		"Le guerrier : Épée de bois (ligne de front), rien (ligne arrière), maîtrise Garde haute",
		"Le lettré : Longue-vue (ligne de front), Feinte (ligne arrière)",
	] as Array[String])
	assert_true(SimulationOutfit.describe(_setup(MatchFactory.POC_SCENARIO)).is_empty())


# --- La simulation --------------------------------------------------------------------------------


func test_the_simulation_plays_with_the_outfit_and_its_report_says_so() -> void:
	var outfit := SimulationOutfit.new(
		"heros_guerrier:front:epee_de_fer", "heros_guerrier:garde_haute,heros_lettre:feinte:arriere"
	)
	var report: SimulationReport = _run(MatchFactory.AMBUSH_SCENARIO, outfit)
	assert_eq(report.games, GAME_COUNT)
	assert_eq_deep(report.failures, [] as Array[String])
	var warrior: String = "Le guerrier : Épée de fer (ligne de front), Bouclier de bois (ligne arrière), maîtrise Garde haute"
	var scholar: String = "Le lettré : Longue-vue (ligne de front), Feinte (ligne arrière)"
	assert_eq_deep(report.outfit, [warrior, scholar] as Array[String])
	assert_string_contains(report.summary(), "\nÉquipement, %s\nÉquipement, %s\n" % [warrior, scholar])
	var statistics: String = report.commander_statistics()
	assert_string_contains(statistics, "  Épée de fer + Garde haute (Le guerrier, ligne de front) : ")
	assert_string_contains(statistics, "  Feinte (Le lettré, ligne arrière) : ")


func test_a_refused_outfit_is_a_failure_with_its_seed() -> void:
	var report := SimulationReport.new()
	MatchSimulation.play_game(
		7, report, false, MatchFactory.AMBUSH_SCENARIO, SimulationOutfit.new("", "heros_lettre:garde_haute")
	)
	assert_eq(report.games, 0)
	assert_false(report.is_clean())
	assert_eq_deep(report.failures, [
		"graine 7 : tenue refusée : Le lettré ne peut pas apprendre Garde haute."
	] as Array[String])


func test_the_report_of_the_poc_says_nothing_of_equipment() -> void:
	var report: SimulationReport = MatchSimulation.run(1, FIRST_SEED)
	assert_true(report.outfit.is_empty())
	assert_eq(report.summary().find("Équipement"), -1)


## À graine égale, une tenue vide ne change pas une partie ; une autre tenue, si.
func test_an_empty_outfit_plays_the_same_games() -> void:
	for scenario_id: String in MatchSimulation.SKIRMISH_SCENARIOS:
		var without: SimulationReport = _run(scenario_id, null)
		var with_empty: SimulationReport = _run(scenario_id, SimulationOutfit.new())
		assert_eq(with_empty.summary(), without.summary(), scenario_id)
		assert_eq(with_empty.commander_statistics(), without.commander_statistics(), scenario_id)
	var poc: SimulationReport = MatchSimulation.run(1, FIRST_SEED)
	var poc_with_empty: SimulationReport = _run(MatchFactory.POC_SCENARIO, SimulationOutfit.new(), 1)
	assert_eq(poc_with_empty.summary(), poc.summary())
	assert_eq(poc_with_empty.commander_statistics(), poc.commander_statistics())


# --- Outils ---------------------------------------------------------------------------------------


static func _setup(scenario_id: String = MatchFactory.ATTACK_SCENARIO) -> MatchSetup:
	return MatchFactory.new().create_setup(scenario_id, FIRST_SEED)


static func _run(scenario_id: String, outfit: SimulationOutfit, game_count: int = GAME_COUNT) -> SimulationReport:
	return MatchSimulation.run(game_count, FIRST_SEED, Callable(), false, false, scenario_id, outfit)


## Ce que portent les héros : « commandant ligne objet », la ligne par son numéro.
static func _worn(setup: MatchSetup) -> Array[String]:
	var worn: Array[String] = []
	for placement: EquipmentPlacement in setup.worn_equipment():
		worn.append("%s %d %s" % [placement.commander_id, placement.line, placement.equipment_id])
	return worn


static func _bearer(setup: MatchSetup, commander_id: String) -> CommanderData:
	for commander: CommanderData in setup.equipment_bearers():
		if commander.id == commander_id:
			return commander
	return null


func _assert_worn(equipment: String, expected: Array[String]) -> void:
	var setup: MatchSetup = _setup()
	assert_eq(SimulationOutfit.new(equipment).apply(setup), "", equipment)
	assert_eq_deep(_worn(setup), expected)


func _assert_refused(equipment: String, masteries: String, why_not: String) -> void:
	assert_eq(SimulationOutfit.new(equipment, masteries).apply(_setup()), why_not)


# --- Demandes contradictoires ---------------------------------------------------------------------


## Un emplacement ou un objet cité deux fois dans l'option est une erreur de frappe, pas un choix.
func test_a_place_or_an_item_asked_twice_is_refused() -> void:
	_assert_refused(
		"heros_guerrier:front:epee_de_fer,heros_guerrier:front:arc_de_fer", "",
		"« heros_guerrier:front:arc_de_fer » : cet emplacement est cité deux fois."
	)
	_assert_refused(
		"heros_guerrier:front:epee_de_fer,heros_lettre:front:epee_de_fer", "",
		"« heros_lettre:front:epee_de_fer » : cet objet est demandé deux fois, il est unique."
	)


## Une technique ne retire pas en silence l'objet que l'option vient de poser sur sa ligne.
func test_a_technique_on_a_line_the_option_equips_is_refused() -> void:
	var why_not: String = SimulationOutfit.new("heros_guerrier:front:epee_de_fer", "heros_guerrier:feinte").apply(_setup())
	assert_string_starts_with(why_not, "« heros_guerrier:feinte » : Feinte prend la place de l'équipement demandé")
	_assert_refused("heros_guerrier:front:epee_de_fer", "heros_guerrier:feinte:arriere", "")
	_assert_refused("heros_guerrier:front:vide", "heros_guerrier:feinte:front", "")


func test_a_line_given_to_an_improvement_is_refused() -> void:
	_assert_refused(
		"", "heros_guerrier:garde_haute:arriere",
		"« heros_guerrier:garde_haute:arriere » : Garde haute est une amélioration, elle n'occupe aucune ligne."
	)


## Une option qui ne contient aucune entrée n'est pas la tenue de départ : elle est mal écrite.
func test_an_option_without_any_entry_is_refused() -> void:
	_assert_refused(",", "", SimulationOutfit.EQUIPMENT_FORMAT % ",")
	_assert_refused("", ",,", SimulationOutfit.MASTERY_FORMAT % ",,")


# --- Le compte des effets -------------------------------------------------------------------------


## Le bilan cite chaque effet porté, même celui qui n'a jamais servi, et ne compte pas les activations
## d'une partie arrêtée sur une erreur : les moyennes sont par partie terminée.
func test_the_report_lists_unused_effects_and_ignores_failed_games() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(["Pacifistes", "Détrousseurs"] as Array[String])
	report.note_commander_effect("Arc de bois (Le guerrier, ligne arrière)")
	report.add_commander_effect("Épée de bois (Le guerrier, ligne de front)")
	report.add_commander_swap("Pacifistes")
	report.add_failure(1, "arrêtée")
	report.add_commander_effect("Épée de bois (Le guerrier, ligne de front)")
	report.add_victory("Pacifistes", 10, 2)
	assert_eq(report.commander_effects["Épée de bois (Le guerrier, ligne de front)"], 1)
	assert_false(report.commander_swaps.has("Pacifistes"))
	assert_string_contains(report.commander_statistics(), "  Arc de bois (Le guerrier, ligne arrière) : 0,00 (0)")


## Dans une vraie simulation, les quatre effets des deux héros sont cités, ceux de la ligne où ils ne
## se tiennent pas compris.
func test_the_simulation_lists_the_four_effects_of_the_heroes() -> void:
	var report: SimulationReport = MatchSimulation.run(
		2, 1, Callable(), false, false, MatchFactory.AMBUSH_SCENARIO
	)
	var statistics: String = report.commander_statistics()
	for label: String in [
		"Épée de bois (Le guerrier, ligne de front)", "Bouclier de bois (Le guerrier, ligne arrière)",
		"Longue-vue (Le lettré, ligne de front)", "Trousse de simples (Le lettré, ligne arrière)",
	]:
		assert_string_contains(statistics, "  %s : " % label)
