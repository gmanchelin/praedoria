class_name MatchSimulation
extends RefCounted
## Le mode simulation (T09) : des parties IA contre IA, en headless, pour l'équilibrage. La partie de
## graine N d'un scénario est toujours la même : un nul ou une erreur se rejoue avec sa graine. Par
## défaut, le scénario du POC ; depuis T43, aussi les escarmouches (SKIRMISH_SCENARIOS), dont le bilan
## donne les mesures de docs/propositions/escarmouche_bandits.md, section 6.
##
## `without_terrain` joue le scénario sans son terrain (T11) : sans le Marécage, ni ses bonus ni son
## Têtard, pour mesurer l'équilibre des deux decks seuls.

## Garde-fou : une partie qui dépasse ce nombre d'actions ne se termine pas (un bug à étudier).
const MAX_ACTIONS: int = 20000
## T43 : les escarmouches contre les bandits. Le joueur y est le joueur 0, les bandits le joueur 1.
const SKIRMISH_SCENARIOS: Array[String] = [MatchFactory.AMBUSH_SCENARIO, MatchFactory.ATTACK_SCENARIO]


## Joue `game_count` parties, de graines first_seed, first_seed + 1… `on_game_played`, s'il est donné,
## est appelé après chaque partie avec le nombre de parties jouées. `card_statistics` : le bilan compte
## aussi ce que deviennent les cartes (SimulationReport.card_statistics). `scenario_id` : le scénario
## joué (data/scenarios.csv), celui du POC par défaut. `outfit` (T49) : l'équipement et les maîtrises des
## héros, ceux de départ par défaut.
static func run(
	game_count: int, first_seed: int, on_game_played: Callable = Callable(), without_terrain: bool = false,
	card_statistics: bool = false, scenario_id: String = MatchFactory.POC_SCENARIO, outfit: SimulationOutfit = null
) -> SimulationReport:
	var report := SimulationReport.new()
	report.collects_card_statistics = card_statistics
	for offset: int in game_count:
		play_game(first_seed + offset, report, without_terrain, scenario_id, outfit)
		if on_game_played.is_valid():
			on_game_played.call(offset + 1)
	return report


## Joue la partie de cette graine jusqu'au bout et l'ajoute au bilan.
static func play_game(
	seed_value: int, report: SimulationReport, without_terrain: bool = false,
	scenario_id: String = MatchFactory.POC_SCENARIO, outfit: SimulationOutfit = null
) -> void:
	var factory := MatchFactory.new()
	var setup: MatchSetup = factory.create_setup(scenario_id, seed_value)
	if setup == null:
		report.add_failure(seed_value, "match impossible à monter : " + ", ".join(factory.errors))
		return
	if outfit != null:
		var why_not: String = outfit.apply(setup)
		if why_not != "":
			report.add_failure(seed_value, "tenue refusée : " + why_not)
			return
	report.outfit = SimulationOutfit.describe(setup)
	if without_terrain:
		setup.terrain = null
	report.terrain_name = setup.terrain.display_name if setup.terrain != null else SimulationReport.NO_TERRAIN
	if scenario_id in SKIRMISH_SCENARIOS:
		report.skirmish_name = factory.scenario.display_name
	var game := Match.new(setup)
	var allegiances: Array[String] = []
	for side: ScenarioSide in factory.scenario.sides:
		allegiances.append(side.allegiance)
	report.set_allegiances(allegiances)
	_watch_commanders(game, report, allegiances)
	var central_player: int = -1
	if report.collects_card_statistics:
		central_player = _central_player(game)
		_watch_cards(game, report, central_player)
	game.start()
	if central_player >= 0:
		report.set_draw_order(draw_order(game.state.players[central_player]))
	record_result(report, seed_value, game, play_to_the_end(game), allegiances)


## Le bilan compte les cartes de ce match : piochées, jouées (et par qui, T39), capacités activées ;
## et si les cartes centrales des Batraciens ont été en jeu en même temps (SimulationReport.CENTRAL_CARDS).
static func _watch_cards(game: Match, report: SimulationReport, central_player: int) -> void:
	report.begin_game(central_player)
	game.events.card_drawn.connect(
		func(_player_index: int, card: CardInstance) -> void: report.add_card_drawn(card.data)
	)
	game.events.entity_summoned.connect(
		func(player_index: int, entity: CardInstance, _line: Board.Line, _slot: int) -> void:
			report.add_card_played(entity.data, player_index)
			report.add_board_seen(player_index, game.state.players[player_index].board)
	)
	game.events.spell_cast.connect(
		func(player_index: int, card: CardInstance, _targets: EffectTargets) -> void:
			report.add_card_played(card.data, player_index)
	)
	game.events.ability_activated.connect(
		func(_player_index: int, source: CardInstance, _targets: EffectTargets) -> void:
			report.add_ability_activated(source.data)
	)


## T49 : le bilan compte les effets de commandant activés, sous leur libellé, et les échanges de
## commandants de chaque camp. Toujours compté : écouter ne change pas la partie.
static func _watch_commanders(game: Match, report: SimulationReport, allegiances: Array[String]) -> void:
	for player: PlayerState in game.state.players:
		if not player.has_commanders():
			continue
		for commander: Commander in [player.front_commander, player.back_commander]:
			for line: Board.Line in MatchSetup.EQUIPMENT_LINES:
				if commander.data.effect_on(line) != null:
					report.note_commander_effect(commander_effect_label(commander, line))
	game.events.commander_activated.connect(
		func(_player_index: int, commander: Commander, line: Board.Line, _targets: EffectTargets) -> void:
			report.add_commander_effect(commander_effect_label(commander, line))
	)
	game.events.commanders_swapped.connect(
		func(player_index: int, _front: Commander, _back: Commander) -> void:
			report.add_commander_swap(allegiances[player_index])
	)


## Le libellé, dans le bilan, de l'effet de ce commandant sur cette ligne : le commandant et la ligne ;
## pour un héros, d'abord l'équipement ou la maîtrise qui donne l'effet (« Épée de bois + Garde haute (Le
## guerrier, ligne de front) »).
static func commander_effect_label(commander: Commander, line: Board.Line) -> String:
	var place: String = "%s, %s" % [commander.data.display_name, MatchSetup.EQUIPMENT_LINE_NAMES[line]]
	if not commander.data.carries_equipment:
		return place
	return "%s (%s)" % [SimulationOutfit.effect_name(commander.data, line), place]


## T39 : les ids des cartes de ce joueur dans l'ordre où il les pioche, la première piochée d'abord :
## sa main, puis son deck depuis le dessus. Appelé juste après Match.start, avant toute action, c'est
## l'ordre de son deck mélangé (son tirage).
static func draw_order(player: PlayerState) -> Array[String]:
	var card_ids: Array[String] = []
	for card: CardInstance in player.hand:
		card_ids.append(card.data.id)
	for index: int in range(player.deck.size() - 1, -1, -1):
		card_ids.append(player.deck[index].data.id)
	return card_ids


## Le joueur qui a dans son deck une carte de SimulationReport.CENTRAL_CARDS, ou -1. Appelé avant la
## donne : tout le deck est encore dans `deck`.
static func _central_player(game: Match) -> int:
	for player: PlayerState in game.state.players:
		for card: CardInstance in player.deck:
			if card.data.id in SimulationReport.CENTRAL_CARDS:
				return player.index
	return -1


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
		report.add_victory(allegiances[state.winner_index], state.turn_number, seed_value)
	if why_not == "" and report.collects_card_statistics:
		report.end_game(state.winner_index if state.outcome == MatchState.Outcome.VICTORY else -1)
	if why_not == "" and state.outcome == MatchState.Outcome.VICTORY:
		for player_index: int in allegiances.size():
			var objective: Objective = game.objective_of(player_index)
			if player_index != state.winner_index and objective != null:
				report.add_defeat_counter(
					allegiances[player_index], objective.counter, objective.threshold, objective.counter_name()
				)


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
