extends GutTest
## Le mode simulation (T09) : des parties IA contre IA, en headless, et leur bilan ; depuis T43, aussi
## celles des escarmouches.

const ALLEGIANCES: Array[String] = ["Pacifistes", "Armée des prédateurs"]
const FIRST_SEED: int = 1
const GAME_COUNT: int = 4
const SKIRMISH_ALLEGIANCES: Array[String] = ["Pacifistes", "Détrousseurs"]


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
	# T39 : la partie a son cas de centralisation, compté pour les Batraciens (Pacifistes).
	assert_eq(_sum(report.central_games), report.games)
	assert_eq(_sum(report.central_wins), report.wins[ALLEGIANCES[0]], "les victoires des Batraciens")
	# Et son tirage, pour chaque carte suivie.
	for index: int in SimulationReport.EARLY_DRAW_CARDS.size():
		assert_eq(report.early_games[index] + report.late_games[index], report.games)
	assert_string_contains(report.card_statistics(), "Tirage, victoires du camp")


# --- Centralisation et parties longues (T39) ------------------------------------------------------


## Le taux de victoire du camp du Hoplite et de la Salamandre Ancestrale selon celles qu'il a jouées :
## les deux, le Hoplite seul, la Salamandre seule, ni l'un ni l'autre ; un match nul n'est pas gagné, et
## ce que joue l'autre camp ne compte pas.
func test_the_report_gives_the_win_rate_of_the_side_by_central_cards_played() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	var hoplite := _card(CardIds.HOPLITE, "Hoplite Crapaud-Buffle")
	var salamander := _card(CardIds.ANCESTRAL_SALAMANDER, "Soldat Salamandre Ancestrale")
	var sentinel := _card("grenouille_sentinelle", "Grenouille Sentinelle")
	_play_central_game(report, [hoplite, salamander], [], 0)
	_play_central_game(report, [salamander, hoplite], [], 1)
	_play_central_game(report, [hoplite, hoplite], [], 0)
	_play_central_game(report, [salamander], [], -1)
	_play_central_game(report, [sentinel], [hoplite], 1)
	_play_central_game(report, [], [], 0)
	assert_eq_deep(report.central_games, [2, 1, 1, 2] as Array[int])
	assert_eq_deep(report.central_wins, [1, 1, 0, 1] as Array[int])
	assert_eq(report.central_win_rate(3), 0.5)
	assert_string_contains(report.card_statistics(), "\n".join([
		"Centralisation, victoires du camp selon qu'il a joué Hoplite Crapaud-Buffle et Soldat Salamandre"
			+ " Ancestrale (victoires / parties) :",
		"  les deux : 50,0 % (1 / 2)",
		"  le Hoplite seul : 100,0 % (1 / 1)",
		"  la Salamandre seule : 0,0 % (0 / 1)",
		"  ni l'un ni l'autre : 50,0 % (1 / 2)",
		"  les deux en jeu en même temps : 0,0 % (0 / 0)",
	]))
	# Le Hoplite a été joué dans 4 parties, dont une par l'autre camp, qui l'a gagnée.
	assert_eq(report.games_with_card[CardIds.HOPLITE], 4)
	assert_eq(report.wins_with_card[CardIds.HOPLITE], 3)
	assert_string_contains(report.card_statistics(), "  Hoplite Crapaud-Buffle : 75,0 % (3 / 4)")


## « En jeu en même temps » : les deux cartes sur le plateau de leur camp au même instant, pas
## seulement jouées dans la même partie.
func test_the_report_tells_when_the_central_cards_were_on_the_board_together() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	var hoplite := CardInstance.new(_card(CardIds.HOPLITE, "Hoplite Crapaud-Buffle"))
	var salamander := CardInstance.new(_card(CardIds.ANCESTRAL_SALAMANDER, "Soldat Salamandre Ancestrale"))
	var board := Board.new()
	report.begin_game(0)
	_summon(report, board, hoplite, 0)
	board.remove(hoplite)
	_summon(report, board, salamander, 1)
	report.end_game(0)
	assert_eq(report.together_games, 0, "jouées l'une après l'autre")
	board = Board.new()
	report.begin_game(0)
	_summon(report, board, salamander, 1)
	_summon(report, board, hoplite, 0)
	report.end_game(0)
	assert_eq(report.together_games, 1)
	assert_eq(report.together_wins, 1)
	assert_eq(report.central_games[3], 2)


## Le tirage : le taux de victoire du camp selon que le Hoplite est parmi les 10 premières cartes de son
## deck mélangé, la Salamandre Ancestrale parmi les 12 premières, et la Salamandre Gardien parmi les 10
## premières.
func test_the_report_gives_the_win_rate_of_the_side_by_early_draw_of_the_central_cards() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	assert_eq_deep(SimulationReport.EARLY_DRAW_CARDS, [
		CardIds.HOPLITE, CardIds.ANCESTRAL_SALAMANDER, CardIds.GUARDIAN_SALAMANDER
	] as Array[String])
	assert_eq_deep(SimulationReport.EARLY_DRAW_DEPTHS, [10, 12, 10] as Array[int])
	# Le Hoplite 10e, la Salamandre 12e, le Gardien 10e : tous tôt. Gagnée.
	_draw_central_game(
		report, {8: CardIds.HOPLITE, 11: CardIds.ANCESTRAL_SALAMANDER, 9: CardIds.GUARDIAN_SALAMANDER}, 0
	)
	# Le Hoplite 11e, la Salamandre 13e, pas de Gardien : aucun tôt. Perdue.
	_draw_central_game(report, {10: CardIds.HOPLITE, 12: CardIds.ANCESTRAL_SALAMANDER}, 1)
	# Le Hoplite 1er, la Salamandre absente des 12 premières, le Gardien 11e : match nul, pas une
	# victoire.
	_draw_central_game(
		report, {0: CardIds.HOPLITE, 20: CardIds.ANCESTRAL_SALAMANDER, 10: CardIds.GUARDIAN_SALAMANDER}, -1
	)
	assert_eq_deep(report.early_games, [2, 1, 1] as Array[int])
	assert_eq_deep(report.early_wins, [1, 1, 1] as Array[int])
	assert_eq_deep(report.late_games, [1, 2, 2] as Array[int])
	assert_eq_deep(report.late_wins, [0, 0, 0] as Array[int])
	assert_almost_eq(report.early_draw_gap(0), 50.0, 0.001)
	assert_almost_eq(report.early_draw_gap(1), 100.0, 0.001)
	assert_almost_eq(report.early_draw_gap(2), 100.0, 0.001)
	assert_string_contains(report.card_statistics(), "\n".join([
		"Tirage, victoires du camp selon que la carte est parmi les premières de son deck mélangé"
			+ " (victoires / parties) :",
		"  crapaud_buffle dans les 10 premières : 50,0 % (1 / 2)",
		"  crapaud_buffle pas dans les 10 premières : 0,0 % (0 / 1)",
		"  grande_salamandre_ancestrale dans les 12 premières : 100,0 % (1 / 1)",
		"  grande_salamandre_ancestrale pas dans les 12 premières : 0,0 % (0 / 2)",
		"  salamandre_gardienne dans les 10 premières : 100,0 % (1 / 1)",
		"  salamandre_gardienne pas dans les 10 premières : 0,0 % (0 / 2)",
	]))


## Le tirage se lit sur le deck mélangé, juste après la donne : c'est l'ordre dans lequel le joueur
## pioche ensuite ses cartes, quoi qu'il arrive pendant la partie.
func test_the_draw_order_is_read_on_the_shuffled_deck_right_after_the_deal() -> void:
	var setup: MatchSetup = MatchFactory.new().create_poc_setup(FIRST_SEED)
	var game := Match.new(setup)
	var central_player: int = -1
	for player: PlayerState in game.state.players:
		for card: CardInstance in player.deck:
			if card.data.id == CardIds.HOPLITE:
				central_player = player.index
	assert_gte(central_player, 0, "les Batraciens ont le Hoplite")
	var drawn: Array[String] = []
	game.events.card_drawn.connect(
		func(player_index: int, card: CardInstance) -> void:
			if player_index == central_player:
				drawn.append(card.data.id)
	)
	game.start()
	var order: Array[String] = MatchSimulation.draw_order(game.state.players[central_player])
	assert_eq(order.size(), RulesConfig.DECK_SIZE, "tout le deck")
	assert_eq_deep(drawn, order.slice(0, drawn.size()))
	assert_eq(MatchSimulation.play_to_the_end(game), "")
	assert_gt(drawn.size(), RulesConfig.STARTING_HAND_SIZE, "des cartes piochées pendant la partie")
	var compared: int = mini(drawn.size(), order.size())
	# Piochées dans l'ordre du tirage, jusqu'au premier remélange de la défausse.
	assert_eq_deep(drawn.slice(0, compared), order.slice(0, compared))


func test_the_report_counts_the_long_games_and_gives_the_longest_with_its_seed() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(ALLEGIANCES)
	assert_string_contains(report.summary(), "Parties de 60 tours ou plus : 0\n")
	report.add_victory(ALLEGIANCES[0], SimulationReport.LONG_GAME_TURNS - 1, 11)
	report.add_victory(ALLEGIANCES[1], SimulationReport.LONG_GAME_TURNS, 12)
	report.add_victory(ALLEGIANCES[0], 95, 13)
	report.add_victory(ALLEGIANCES[1], 95, 14)
	report.add_victory(ALLEGIANCES[0], 20, 15)
	assert_eq(report.long_games, 3)
	assert_eq(report.longest_game_turns, 95)
	assert_eq(report.longest_game_seed, 13, "la première des plus longues")
	assert_string_contains(report.summary(), "\n".join([
		"Parties de 60 tours ou plus : 3 (la plus longue : 95 tours, graine 13)",
		"  graines : 12 (60 tours), 13 (95 tours), 14 (95 tours)",
	]))


## La simulation donne à chaque partie sa graine : la plus longue se rejoue.
func test_the_simulation_gives_the_seed_of_the_longest_game() -> void:
	var report: SimulationReport = MatchSimulation.run(2, FIRST_SEED)
	assert_gte(float(report.longest_game_turns), report.average_turns())
	assert_true(report.longest_game_seed in [FIRST_SEED, FIRST_SEED + 1])
	var replayed := SimulationReport.new()
	MatchSimulation.play_game(report.longest_game_seed, replayed)
	assert_eq(replayed.total_turns, report.longest_game_turns)


# --- Escarmouche (T43) ----------------------------------------------------------------------------


## Critère T43 : la simulation joue le scénario qu'on lui donne. Les deux escarmouches se jouent sans
## erreur, le joueur d'abord dans la liste des camps, et le bilan dit de quel scénario il parle.
func test_the_simulation_plays_the_skirmish_it_is_given() -> void:
	var names: Dictionary[String, String] = {
		MatchFactory.AMBUSH_SCENARIO: "L'embuscade des bandits",
		MatchFactory.ATTACK_SCENARIO: "L'attaque des bandits",
	}
	for scenario_id: String in MatchSimulation.SKIRMISH_SCENARIOS:
		var report: SimulationReport = MatchSimulation.run(
			GAME_COUNT, FIRST_SEED, Callable(), false, false, scenario_id
		)
		assert_eq_deep(report.allegiances, SKIRMISH_ALLEGIANCES)
		assert_eq(report.games, GAME_COUNT, scenario_id)
		assert_eq_deep(report.failures, [] as Array[String])
		assert_eq(report.skirmish_name, names[scenario_id])
		assert_eq(report.game_seeds, [1, 2, 3, 4] as Array[int])
		var summary: String = report.summary()
		assert_string_contains(summary, "Scénario : " + names[scenario_id])
		assert_string_contains(summary, "Terrain : Route")
		assert_string_contains(summary, "Parties de plus de 16 tours : ")
		assert_string_contains(summary, "Durées (tours : parties) : ")
		assert_string_contains(summary, "Les plus longues : graine ")


## Le bilan du POC ne change pas : ni scénario, ni mesures d'escarmouche.
func test_the_report_of_the_poc_has_no_skirmish_measure() -> void:
	var report: SimulationReport = MatchSimulation.run(1, FIRST_SEED)
	assert_eq(report.skirmish_name, "")
	var summary: String = report.summary()
	assert_eq(summary.find("Scénario"), -1)
	assert_eq(summary.find("plus de 16 tours"), -1)
	assert_eq(summary.find("Durées"), -1)


## La partie de graine N d'un scénario est toujours la même, et n'est pas celle d'un autre scénario.
func test_a_seed_replays_the_same_skirmish() -> void:
	var first := SimulationReport.new()
	var second := SimulationReport.new()
	MatchSimulation.play_game(FIRST_SEED, first, false, MatchFactory.AMBUSH_SCENARIO)
	MatchSimulation.play_game(FIRST_SEED, second, false, MatchFactory.AMBUSH_SCENARIO)
	assert_eq(first.total_turns, second.total_turns)
	assert_eq_deep(first.wins, second.wins)


func test_an_unknown_scenario_is_a_failure_with_its_seed() -> void:
	var report := SimulationReport.new()
	MatchSimulation.play_game(7, report, false, "scenario_inconnu")
	assert_eq(report.games, 0)
	assert_eq(report.failures.size(), 1)
	assert_string_contains(report.failures[0], "graine 7 : match impossible à monter")
	assert_string_contains(report.failures[0], "scenario_inconnu")


## Critère T43 : le rapport donne les mesures de la section 6 de la proposition : victoires, durée,
## parties de plus de 16 tours, Butin lors d'une victoire du joueur, nuls avec leur graine.
func test_the_report_of_a_skirmish_gives_the_measures_of_the_proposal() -> void:
	var report := SimulationReport.new()
	report.skirmish_name = "L'embuscade des bandits"
	report.set_allegiances(SKIRMISH_ALLEGIANCES)
	report.add_victory(SKIRMISH_ALLEGIANCES[0], 10, 21)
	report.add_defeat_counter(SKIRMISH_ALLEGIANCES[1], 2, 5, "Butin")
	report.add_victory(SKIRMISH_ALLEGIANCES[0], 16, 22)
	report.add_defeat_counter(SKIRMISH_ALLEGIANCES[1], 3, 5, "Butin")
	report.add_victory(SKIRMISH_ALLEGIANCES[1], 17, 23)
	report.add_defeat_counter(SKIRMISH_ALLEGIANCES[0], 4, 5, "Déroute")
	report.add_tie(24, 200)
	assert_eq(report.games_longer_than(SimulationReport.SKIRMISH_LONG_GAME_TURNS), 2, "16 tours n'est pas plus de 16")
	assert_eq_deep(report.games_by_turns(), {10: 1, 16: 1, 17: 1, 200: 1} as Dictionary[int, int])
	assert_eq_deep(report.longest_games(2), [3, 2] as Array[int])
	assert_string_contains(report.summary(), "\n".join([
		"Simulation IA contre IA : 4 parties terminées.",
		"Scénario : L'embuscade des bandits",
		"Pacifistes : 2 victoires (50,0 %), compteur moyen dans ses défaites : 4,0 / 5",
		"Détrousseurs : 1 victoires (25,0 %), compteur moyen dans ses défaites : 2,5 / 5",
		"Matchs nuls : 1, graines à rejouer : 24",
		"Durée moyenne : 60,8 tours (ceux des deux joueurs)",
		"Parties de 60 tours ou plus : 1 (la plus longue : 200 tours, graine 24)",
		"  graines : 24 (200 tours)",
		"Parties de plus de 16 tours : 2 (50,0 %)",
		"Durées (tours : parties) : 10 : 1, 16 : 1, 17 : 1, 200 : 1",
		"Les plus longues : graine 24 (200 tours), graine 23 (17 tours), graine 22 (16 tours), graine 21 (10 tours)",
		"Déroute lors d'une victoire de Détrousseurs : 4,0 / 5 en moyenne",
		"Butin lors d'une victoire de Pacifistes : 2,5 / 5 en moyenne",
		"Parties en erreur : 0",
	]))


## À durée égale, la partie jouée la première est listée la première.
func test_the_longest_games_are_listed_longest_first_then_in_the_order_played() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(SKIRMISH_ALLEGIANCES)
	for turns: int in [9, 12, 9, 12, 14]:
		report.add_victory(SKIRMISH_ALLEGIANCES[0], turns, 100 + report.games)
	assert_eq_deep(report.longest_games(3), [4, 1, 3] as Array[int])
	assert_eq_deep(report.longest_games(9), [4, 1, 3, 0, 2] as Array[int])


## Une partie du camp 0 (celui des cartes centrales) : chaque camp joue ses cartes, puis la partie se
## termine (`winner_index` -1 : match nul).
static func _play_central_game(
	report: SimulationReport, played: Array[CardData], opponent_played: Array[CardData], winner_index: int
) -> void:
	report.begin_game(0)
	for card: CardData in played:
		report.add_card_played(card, 0)
	for card: CardData in opponent_played:
		report.add_card_played(card, 1)
	report.end_game(winner_index)


## Une partie du camp 0, qui a ces cartes à ces places de son tirage (les autres places : des
## Sentinelles), puis la partie se termine (`winner_index` -1 : match nul).
static func _draw_central_game(report: SimulationReport, placed: Dictionary, winner_index: int) -> void:
	var order: Array[String] = []
	for index: int in 30:
		order.append(placed.get(index, "grenouille_sentinelle"))
	report.begin_game(0)
	report.set_draw_order(order)
	report.end_game(winner_index)


static func _summon(report: SimulationReport, board: Board, entity: CardInstance, slot: int) -> void:
	board.place(entity, Board.Line.FRONT, slot)
	report.add_card_played(entity.data, 0)
	report.add_board_seen(0, board)


static func _sum(counts: Array[int]) -> int:
	var total: int = 0
	for count: int in counts:
		total += count
	return total


static func _card(id: String, display_name: String) -> CardData:
	var card := CardData.new()
	card.id = id
	card.display_name = display_name
	return card


# --- Effets des commandants (T49) -----------------------------------------------------------------


## Le bilan dit combien de fois chaque effet de commandant a servi, par partie, et les échanges.
func test_the_report_gives_the_activations_of_each_commander_effect_per_game() -> void:
	var report := SimulationReport.new()
	report.set_allegiances(SKIRMISH_ALLEGIANCES)
	assert_eq(report.commander_statistics(), "", "rien n'a servi : rien à dire")
	for _activation: int in 5:
		report.add_commander_effect("Le guerrier, ligne de front")
	report.add_commander_effect("Le lettré, ligne arrière")
	report.add_commander_swap(SKIRMISH_ALLEGIANCES[0])
	for seed_value: int in 4:
		report.add_victory(SKIRMISH_ALLEGIANCES[0], 10, seed_value)
	assert_eq(report.commander_effect_rate("Le guerrier, ligne de front"), 1.25)
	assert_eq(report.commander_effect_rate("jamais activé"), 0.0)
	assert_eq(report.commander_statistics(), "\n".join([
		"Effets des commandants (activations par partie) :",
		"  Le guerrier, ligne de front : 1,25 (5)",
		"  Le lettré, ligne arrière : 0,25 (1)",
		"  Échanges des commandants, Pacifistes : 0,25 (1)",
	]))


## La simulation compte les effets des commandants de chaque partie, sans que cela change la partie
## ni le bilan du POC (summary et card_statistics n'en disent rien).
func test_the_simulation_counts_the_commander_effects_of_each_game() -> void:
	var report: SimulationReport = MatchSimulation.run(GAME_COUNT, FIRST_SEED, Callable(), false, true)
	var activations: int = 0
	for label: String in report.commander_effects:
		activations += report.commander_effects[label]
	assert_gt(activations, 0, "les commandants du POC s'activent")
	assert_string_contains(report.commander_statistics(), "Torita, Shogun Kaeru, ligne arrière : ")
	assert_eq(report.summary().find("Effets des commandants"), -1)
	assert_eq(report.card_statistics().find("Effets des commandants"), -1)
	var skirmish: SimulationReport = MatchSimulation.run(
		GAME_COUNT, FIRST_SEED, Callable(), false, false, MatchFactory.AMBUSH_SCENARIO
	)
	assert_string_contains(skirmish.commander_statistics(), "Épée de bois (Le guerrier, ligne de front) : ")
