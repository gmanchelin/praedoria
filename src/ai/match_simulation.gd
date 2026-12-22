class_name MatchSimulation
extends RefCounted
## Le mode simulation (T09) : des parties du POC, IA contre IA, en headless, pour l'équilibrage. La
## partie de graine N est toujours la même : un nul ou une erreur se rejoue avec sa graine.
##
## `without_terrain` joue le scénario sans son terrain (T11) : sans le Marécage, ni ses bonus ni son
## Têtard, pour mesurer l'équilibre des deux decks seuls.

## Garde-fou : une partie qui dépasse ce nombre d'actions ne se termine pas (un bug à étudier).
const MAX_ACTIONS: int = 20000


## Joue `game_count` parties, de graines first_seed, first_seed + 1… `on_game_played`, s'il est donné,
## est appelé après chaque partie avec le nombre de parties jouées. `card_statistics` : le bilan compte
## aussi ce que deviennent les cartes (SimulationReport.card_statistics).
static func run(
	game_count: int, first_seed: int, on_game_played: Callable = Callable(), without_terrain: bool = false,
	card_statistics: bool = false
) -> SimulationReport:
	var report := SimulationReport.new()
	report.collects_card_statistics = card_statistics
	for offset: int in game_count:
		play_game(first_seed + offset, report, without_terrain)
		if on_game_played.is_valid():
			on_game_played.call(offset + 1)
	return report


## Joue la partie de cette graine jusqu'au bout et l'ajoute au bilan.
static func play_game(seed_value: int, report: SimulationReport, without_terrain: bool = false) -> void:
	var factory := MatchFactory.new()
	var setup: MatchSetup = factory.create_poc_setup(seed_value)
	if setup == null:
		report.add_failure(seed_value, "match impossible à monter : " + ", ".join(factory.errors))
		return
	if without_terrain:
		setup.terrain = null
	report.terrain_name = setup.terrain.display_name if setup.terrain != null else SimulationReport.NO_TERRAIN
	var game := Match.new(setup)
	var allegiances: Array[String] = []
	for side: ScenarioSide in factory.scenario.sides:
		allegiances.append(side.allegiance)
	report.set_allegiances(allegiances)
	if report.collects_card_statistics:
		_watch_cards(game, report)
	game.start()
	record_result(report, seed_value, game, play_to_the_end(game), allegiances)


## Le bilan compte les cartes de ce match : piochées, jouées, capacités activées.
static func _watch_cards(game: Match, report: SimulationReport) -> void:
	game.events.card_drawn.connect(
		func(_player_index: int, card: CardInstance) -> void: report.add_card_drawn(card.data)
	)
	game.events.entity_summoned.connect(
		func(_player_index: int, entity: CardInstance, _line: Board.Line, _slot: int) -> void:
			report.add_card_played(entity.data)
	)
	game.events.spell_cast.connect(
		func(_player_index: int, card: CardInstance, _targets: EffectTargets) -> void:
			report.add_card_played(card.data)
	)
	game.events.ability_activated.connect(
		func(_player_index: int, source: CardInstance, _targets: EffectTargets) -> void:
			report.add_ability_activated(source.data)
	)


## Ajoute au bilan la partie de cette graine : `why_not` dit ce qui l'a arrêtée, vide si rien. Une
## partie qui n'est pas terminée, ou terminée sans vainqueur valide, est une partie en erreur, jamais
## une victoire.
static func record_result(
	report: SimulationReport, seed_value: int, game: Match, why_not: String, allegiances: Array[String]
) -> void:
	var state: MatchState = game.state
	if why_not == "" and not state.is_over():
		why_not = "la partie s'est arrêtée avant la fin (erreur du moteur ?)."
	var has_winner: bool = state.winner_index >= 0 and state.winner_index < allegiances.size()
	if why_not == "" and state.outcome == MatchState.Outcome.VICTORY and not has_winner:
		why_not = "victoire sans vainqueur (joueur %d)." % state.winner_index
	if why_not != "":
		report.add_failure(seed_value, why_not)
	elif state.outcome == MatchState.Outcome.TIE:
		report.add_tie(seed_value, state.turn_number)
	else:
		report.add_victory(allegiances[state.winner_index], state.turn_number)
	if why_not == "" and state.outcome == MatchState.Outcome.VICTORY:
		for player_index: int in allegiances.size():
			var objective: Objective = game.objective_of(player_index)
			if player_index != state.winner_index and objective != null:
				report.add_defeat_counter(allegiances[player_index], objective.counter, objective.threshold)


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
		if result == null:
			return "action %d (%s) : le moteur s'est arrêté sur une erreur." % [
				step, MatchAction.Kind.keys()[action.kind]
			]
		if not result.ok:
			return "action %d (%s) refusée : %s" % [step, MatchAction.Kind.keys()[action.kind], result.reason]
	if game.state.is_over():
		return ""
	return "plus de %d actions : la partie ne se termine pas." % MAX_ACTIONS
