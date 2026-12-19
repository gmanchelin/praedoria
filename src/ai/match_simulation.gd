class_name MatchSimulation
extends RefCounted
## Le mode simulation (T09) : des parties du POC, IA contre IA, en headless, pour l'équilibrage. La
## partie de graine N est toujours la même : un nul ou une erreur se rejoue avec sa graine.

## Garde-fou : une partie qui dépasse ce nombre d'actions ne se termine pas (un bug à étudier).
const MAX_ACTIONS: int = 20000


## Joue `game_count` parties, de graines first_seed, first_seed + 1… `on_game_played`, s'il est donné,
## est appelé après chaque partie avec le nombre de parties jouées.
static func run(game_count: int, first_seed: int, on_game_played: Callable = Callable()) -> SimulationReport:
	var report := SimulationReport.new()
	for offset: int in game_count:
		play_game(first_seed + offset, report)
		if on_game_played.is_valid():
			on_game_played.call(offset + 1)
	return report


## Joue la partie de cette graine jusqu'au bout et l'ajoute au bilan.
static func play_game(seed_value: int, report: SimulationReport) -> void:
	var factory := MatchFactory.new()
	var game: Match = factory.create_poc(seed_value)
	if game == null:
		report.add_failure(seed_value, "match impossible à monter : " + ", ".join(factory.errors))
		return
	var allegiances: Array[String] = []
	for side: ScenarioSide in factory.scenario.sides:
		allegiances.append(side.allegiance)
	report.set_allegiances(allegiances)
	game.start()
	var why_not: String = play_to_the_end(game)
	if why_not != "":
		report.add_failure(seed_value, why_not)
	elif game.state.outcome == MatchState.Outcome.TIE:
		report.add_tie(seed_value, game.state.turn_number)
	else:
		report.add_victory(allegiances[game.state.winner_index], game.state.turn_number)


## Fait jouer l'IA pour chaque joueur jusqu'à la fin du match. Renvoie "" si le match se termine,
## sinon ce qui l'en a empêché.
static func play_to_the_end(game: Match) -> String:
	var players: Array[AiPlayer] = []
	for player_index: int in RulesConfig.PLAYER_COUNT:
		players.append(AiPlayer.new(player_index))
	for step: int in MAX_ACTIONS:
		if game.state.is_over():
			return ""
		var player_index: int = game.awaited_player()
		if player_index < 0:
			return "action %d : le moteur n'attend personne." % step
		var action: MatchAction = players[player_index].choose_action(game)
		if action == null:
			return "action %d : le joueur %d n'a aucune action." % [step, player_index]
		var result: ActionResult = action.perform(game)
		if not result.ok:
			return "action %d (%s) refusée : %s" % [step, MatchAction.Kind.keys()[action.kind], result.reason]
	if game.state.is_over():
		return ""
	return "plus de %d actions : la partie ne se termine pas." % MAX_ACTIONS
