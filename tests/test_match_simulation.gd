extends GutTest
## Le mode simulation (T09) : des parties du POC, IA contre IA, en headless, et leur bilan.

const ALLEGIANCES: Array[String] = ["Pacifistes", "Armée des prédateurs"]
const FIRST_SEED: int = 1
const GAME_COUNT: int = 4


## Critère T09 : la simulation sort un taux de victoire par allégeance.
func test_the_simulation_reports_a_win_rate_per_allegiance() -> void:
	var report: SimulationReport = MatchSimulation.run(GAME_COUNT, FIRST_SEED)
	assert_eq_deep(report.allegiances, ALLEGIANCES)
	assert_eq(report.games, GAME_COUNT)
	assert_eq_deep(report.failures, [] as Array[String])
	var finished: int = report.tie_seeds.size()
	var rates: float = 0.0
	for allegiance: String in ALLEGIANCES:
		finished += report.wins[allegiance]
		rates += report.win_rate(allegiance)
	assert_eq(finished, GAME_COUNT, "chaque partie est une victoire ou un nul")
	assert_almost_eq(rates + float(report.tie_seeds.size()) / GAME_COUNT, 1.0, 0.0001)
	assert_gt(report.average_turns(), 0.0)
	for allegiance: String in ALLEGIANCES:
		assert_string_contains(report.summary(), "%s : %d victoires" % [allegiance, report.wins[allegiance]])
	# T11 : le perdant de chaque partie a son compteur, sous son seuil.
	var objectives: Array[ObjectiveData] = MatchFactory.new().create_poc_setup(FIRST_SEED).objectives
	var defeat_count: int = 0
	for index: int in ALLEGIANCES.size():
		var allegiance: String = ALLEGIANCES[index]
		var defeats: int = report.defeats.get(allegiance, 0)
		assert_eq(defeats, report.games - report.tie_seeds.size() - report.wins[allegiance])
		defeat_count += defeats
		if defeats > 0:
			assert_eq(report.thresholds[allegiance], objectives[index].threshold)
			assert_lt(report.average_defeat_counter(allegiance), float(objectives[index].threshold))
	assert_eq(defeat_count, GAME_COUNT - report.tie_seeds.size(), "un perdant par partie gagnée")


## T11 : la simulation se joue sur le terrain du scénario, ou sans terrain, pour mesurer les decks
## seuls.
func test_the_simulation_plays_on_the_scenario_terrain_or_without_terrain() -> void:
	assert_string_contains(MatchSimulation.run(1, FIRST_SEED).summary(), "Terrain : Marécage")
	var without_terrain: SimulationReport = MatchSimulation.run(1, FIRST_SEED, Callable(), true)
	assert_string_contains(without_terrain.summary(), "Terrain : aucun")
	assert_eq(without_terrain.games, 1)


## T11 : le bilan donne le compteur moyen de chaque allégeance dans ses défaites, sur son seuil : il
## dit si elle est passée près de la victoire.
func test_the_report_gives_the_average_counter_of_each_allegiance_in_its_defeats() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	report.add_victory(ALLEGIANCES[0], 10)
	report.add_defeat_counter(ALLEGIANCES[1], 4, 7)
	report.add_victory(ALLEGIANCES[0], 12)
	report.add_defeat_counter(ALLEGIANCES[1], 5, 7)
	report.add_victory(ALLEGIANCES[1], 14)
	report.add_defeat_counter(ALLEGIANCES[0], 2, 3)
	assert_eq(report.average_defeat_counter(ALLEGIANCES[1]), 4.5)
	assert_string_contains(
		report.summary(), "Pacifistes : 2 victoires (66,7 %), compteur moyen dans ses défaites : 2,0 / 3"
	)
	assert_string_contains(
		report.summary(), "Armée des prédateurs : 1 victoires (33,3 %), compteur moyen dans ses défaites : 4,5 / 7"
	)


func test_an_allegiance_that_never_lost_has_no_average_defeat_counter() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	report.add_victory(ALLEGIANCES[0], 10)
	report.add_defeat_counter(ALLEGIANCES[1], 4, 7)
	assert_eq(report.average_defeat_counter(ALLEGIANCES[0]), 0.0)
	assert_string_contains(report.summary(), "Pacifistes : 1 victoires (100,0 %)\n")


func test_the_simulation_calls_back_after_each_game() -> void:
	var played: Array[int] = []
	MatchSimulation.run(2, FIRST_SEED, func(count: int) -> void: played.append(count))
	assert_eq_deep(played, [1, 2] as Array[int])


## Une graine rejoue la même partie : c'est ce qui permet d'étudier un nul.
func test_a_seed_replays_the_same_game() -> void:
	var once := SimulationReport.new()
	var twice := SimulationReport.new()
	MatchSimulation.play_game(FIRST_SEED, once)
	MatchSimulation.play_game(FIRST_SEED, twice)
	assert_eq(once.total_turns, twice.total_turns)
	assert_eq_deep(once.wins, twice.wins)


## Critère T09 : les matchs nuls sont listés avec leur graine, pour être rejoués.
func test_ties_are_listed_with_their_seed() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	report.add_victory(ALLEGIANCES[0], 10)
	report.add_tie(42, RulesConfig.TURN_LIMIT)
	report.add_tie(1234, RulesConfig.TURN_LIMIT)
	assert_eq(report.games, 3)
	assert_eq_deep(report.tie_seeds, [42, 1234] as Array[int])
	assert_string_contains(report.summary(), "Matchs nuls : 2, graines à rejouer : 42, 1234")
	assert_string_contains(report.summary(), "Pacifistes : 1 victoires (33,3 %)")
	assert_false(report.is_clean())


func test_a_game_that_cannot_finish_is_reported_with_its_seed() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	report.add_failure(7, "plus de 20000 actions : la partie ne se termine pas.")
	assert_eq(report.games, 0, "une partie en erreur n'est pas une partie terminée")
	assert_string_contains(report.summary(), "Parties en erreur : 1\n  graine 7 : plus de 20000 actions")
	assert_false(report.is_clean())


## Une partie qui s'arrête sans être finie (le moteur a échoué) est une erreur, pas une victoire.
func test_a_game_stopped_before_its_end_is_a_failure() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	MatchSimulation.record_result(report, 9, MatchFactory.new().create_poc(9), "", ALLEGIANCES)
	assert_eq(report.games, 0)
	var expected: Array[String] = ["graine 9 : la partie s'est arrêtée avant la fin (erreur du moteur ?)."]
	assert_eq_deep(report.failures, expected)
	assert_true(report.defeats.is_empty(), "pas de compteur pour une partie en erreur")


func test_a_victory_without_a_winner_is_a_failure() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	var game: Match = MatchFactory.new().create_poc(9)
	game.state.outcome = MatchState.Outcome.VICTORY
	MatchSimulation.record_result(report, 9, game, "", ALLEGIANCES)
	assert_eq(report.games, 0)
	assert_eq(report.failures.size(), 1)
	assert_string_contains(report.failures[0], "victoire sans vainqueur")
	game.state.winner_index = 1
	MatchSimulation.record_result(report, 9, game, "", ALLEGIANCES)
	assert_eq(report.wins[ALLEGIANCES[1]], 1)


func test_a_clean_report_has_no_tie_and_no_failure() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	report.add_victory(ALLEGIANCES[1], 12)
	assert_true(report.is_clean())
	assert_string_contains(report.summary(), "Matchs nuls : 0")
	assert_eq(report.win_rate(ALLEGIANCES[1]), 1.0)
	assert_eq(report.win_rate(ALLEGIANCES[0]), 0.0)


# --- Statistiques des cartes (T34) ----------------------------------------------------------------


func test_the_report_gives_the_play_rate_and_the_activations_of_each_card() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	var hatching := _card("eclosion", "Éclosion")
	var tree_frog := _card("rainette_lanceuse", "Magicienne Rainette")
	for _copy: int in 4:
		report.add_card_drawn(hatching)
	report.add_card_played(hatching)
	report.add_card_drawn(tree_frog)
	report.add_card_played(tree_frog)
	for _activation: int in 3:
		report.add_ability_activated(tree_frog)
	report.add_victory(ALLEGIANCES[0], 10)
	report.add_victory(ALLEGIANCES[1], 10)
	assert_eq(report.play_rate("eclosion"), 0.25)
	assert_eq(report.play_rate("rainette_lanceuse"), 1.0)
	assert_eq(report.play_rate("absente"), 0.0, "une carte jamais piochée")
	assert_eq(report.card_statistics(), "\n".join([
		"Cartes jouées / piochées (capacités activées par partie) :",
		"  Éclosion : 25,0 % (1 / 4)",
		"  Magicienne Rainette : 100,0 % (1 / 1), 1,5 activations par partie",
	]))


## --statistiques : la simulation compte les cartes de chaque partie, main de départ comprise ; sans
## l'option, elle ne compte rien.
func test_the_simulation_counts_the_cards_only_when_asked() -> void:
	var report: SimulationReport = MatchSimulation.run(1, FIRST_SEED, Callable(), false, true)
	var drawn: int = 0
	for card_id: String in report.cards_drawn:
		drawn += report.cards_drawn[card_id]
	assert_gte(drawn, RulesConfig.STARTING_HAND_SIZE * RulesConfig.PLAYER_COUNT)
	assert_false(report.cards_played.is_empty(), "des cartes jouées")
	assert_string_contains(report.card_statistics(), "Cartes jouées / piochées")
	var plain: SimulationReport = MatchSimulation.run(1, FIRST_SEED)
	assert_true(plain.cards_drawn.is_empty())
	assert_eq(plain.win_rate(ALLEGIANCES[0]), report.win_rate(ALLEGIANCES[0]), "compter ne change pas la partie")


static func _card(id: String, display_name: String) -> CardData:
	var card := CardData.new()
	card.id = id
	card.display_name = display_name
	return card
