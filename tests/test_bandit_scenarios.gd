extends GutTest
## Les deux escarmouches contre les bandits, montées depuis data/ (T42 ; GDD, Escarmouche : les
## bandits) : l'embuscade et l'attaque du joueur. Le joueur garde le deck des Batraciens du POC, avec
## les deux héros ; les bandits ont leur deck, sans commandants ; le terrain est la Route.

const PLAYER: int = 0
const BANDITS: int = 1
const SEED: int = 42
const SCENARIOS: Array[String] = [MatchFactory.AMBUSH_SCENARIO, MatchFactory.ATTACK_SCENARIO]
const THRESHOLD: int = 5
const STARTING_RESOURCES: int = 3
const ROUT_TEXT: String = (
	"+1 compteur Déroute par créature adverse non-jeton détruite, quelle que soit la cause."
	+ " 5 compteurs Déroute = victoire."
)
const ORACLE_TEXT: String = "Ils n’en veulent qu’à nos bourses. Un bandit laissé au repos sur leur ligne de front nous volera à chaque tour ; au 5e Butin, ils s’enfuiront."
const LOOT_TEXT: String = (
	"À la fin de votre phase de combat, si vous contrôlez sur votre ligne de front une créature dégagée,"
	+ " en jeu depuis le début du tour : +1 compteur Butin. 5 compteurs Butin = victoire."
)
## Les graines des parties jouées en entier par l'IA, pour chaque scénario.
const PLAYED_SEEDS: Array[int] = [1, 2, 3, 4, 5]

var factory: MatchFactory


func before_each() -> void:
	factory = MatchFactory.new()


# --- Ce que les deux scénarios partagent ----------------------------------------------------------


func test_both_skirmishes_are_in_scenarios_csv() -> void:
	var loader := ScenarioLoader.new()
	var scenarios := loader.load_file(MatchFactory.SCENARIOS_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	var ids: Array[String] = []
	for scenario: ScenarioData in scenarios:
		ids.append(scenario.id)
	assert_eq_deep(ids, [MatchFactory.POC_SCENARIO, MatchFactory.AMBUSH_SCENARIO, MatchFactory.ATTACK_SCENARIO])


func test_a_skirmish_opposes_the_pacifists_to_the_robbers_on_the_road() -> void:
	for scenario_id: String in SCENARIOS:
		var setup: MatchSetup = factory.create_setup(scenario_id, SEED)
		assert_not_null(setup, ", ".join(factory.errors))
		var player_side: ScenarioSide = factory.scenario.sides[PLAYER]
		var bandit_side: ScenarioSide = factory.scenario.sides[BANDITS]
		assert_eq(player_side.people, "Peuple du Grand-Étang", scenario_id)
		assert_eq(player_side.allegiance, "Pacifistes", scenario_id)
		assert_eq(bandit_side.people, "Bandits", scenario_id)
		assert_eq(bandit_side.allegiance, CardIds.ROBBERS_ALLEGIANCE, scenario_id)
		assert_eq(factory.scenario.terrain_id, "route", scenario_id)
		assert_eq(factory.terrain.display_name, "Route", scenario_id)


func test_each_side_of_a_skirmish_has_its_objective_at_5() -> void:
	for scenario_id: String in SCENARIOS:
		var game: Match = factory.create(scenario_id, SEED)
		assert_not_null(game, ", ".join(factory.errors))
		assert_true(game.objective_of(PLAYER) is RoutObjective, scenario_id)
		assert_eq(game.objective_of(PLAYER).threshold, THRESHOLD, scenario_id)
		assert_true(game.objective_of(BANDITS) is LootObjective, scenario_id)
		assert_eq(game.objective_of(BANDITS).threshold, THRESHOLD, scenario_id)
		assert_eq(factory.scenario.sides[PLAYER].objective_description(), ROUT_TEXT, scenario_id)
		assert_eq(factory.scenario.sides[BANDITS].objective_description(), LOOT_TEXT, scenario_id)
		# L'Oracle prédit l'objectif des bandits, jamais celui du joueur.
		assert_eq(factory.scenario.sides[PLAYER].oracle_prediction(), "", scenario_id)
		assert_eq(factory.scenario.sides[BANDITS].oracle_prediction(), ORACLE_TEXT, scenario_id)


func test_the_player_has_the_two_heroes_and_the_bandits_no_commanders() -> void:
	for scenario_id: String in SCENARIOS:
		var game: Match = factory.create(scenario_id, SEED)
		var player: PlayerState = game.state.players[PLAYER]
		assert_eq(player.front_commander.data.id, "heros_guerrier", scenario_id)
		assert_eq(player.back_commander.data.id, "heros_lettre", scenario_id)
		assert_false(game.state.players[BANDITS].has_commanders(), scenario_id)


## Le joueur garde le deck des Batraciens du POC, tel quel ; les bandits jouent le leur.
func test_the_player_keeps_the_batrachian_deck_and_the_bandits_play_theirs() -> void:
	var batrachians: Array[String] = _ids(DeckBuilder.build(CardLoader.new().load_file("res://data/deck_batrachians.csv")))
	var robbers: Array[String] = _ids(DeckBuilder.build(CardLoader.new().load_file("res://data/deck_bandits.csv")))
	for scenario_id: String in SCENARIOS:
		var setup: MatchSetup = factory.create_setup(scenario_id, SEED)
		var player_deck: Array[CardInstance] = []
		player_deck.assign(setup.decks[PLAYER])
		var bandit_deck: Array[CardInstance] = []
		bandit_deck.assign(setup.decks[BANDITS])
		assert_eq(player_deck.size(), RulesConfig.DECK_SIZE, scenario_id)
		assert_eq(bandit_deck.size(), RulesConfig.DECK_SIZE, scenario_id)
		assert_eq_deep(_ids(player_deck), batrachians)
		assert_eq_deep(_ids(bandit_deck), robbers)
		var creature_count: int = 0
		for card: CardInstance in bandit_deck:
			if card.data.is_creature():
				creature_count += 1
		assert_eq(creature_count, 22, scenario_id)


func test_each_player_starts_a_skirmish_with_3_resources() -> void:
	for scenario_id: String in SCENARIOS:
		var game: Match = factory.create(scenario_id, SEED)
		game.start()
		var first: PlayerState = game.state.active_player()
		assert_eq(first.max_resources, STARTING_RESOURCES, scenario_id)
		assert_eq(first.resources, STARTING_RESOURCES, scenario_id)
		_end_turn(game)
		var second: PlayerState = game.state.active_player()
		assert_ne(second, first, scenario_id)
		assert_eq(second.max_resources, STARTING_RESOURCES, scenario_id)
		_end_turn(game)
		assert_eq(first.max_resources, STARTING_RESOURCES + 1, "%s : puis +1 par tour" % scenario_id)


## La Route est neutre : ni bonus, ni jeton proposé au début de la phase principale.
func test_the_road_gives_no_bonus_and_no_token() -> void:
	var game: Match = factory.create(MatchFactory.AMBUSH_SCENARIO, SEED)
	assert_eq(factory.terrain.bonus_race, "")
	assert_eq(factory.terrain.main_phase_token_id, "")
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	game.state.players[PLAYER].board.place(frog, Board.Line.FRONT, 0)
	game.start()
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "pas de Têtard du terrain")
	assert_eq(game.max_hp_of(frog), frog.data.hp, "pas de PV de plus pour un Batracien")
	assert_true(game.terrain_token_places(game.state.active_player_index).is_empty())


## Les infobulles des nouvelles cartes ont leurs textes : l'allégeance Détrousseurs et les races.
func test_the_tooltips_of_the_bandit_cards_are_loaded() -> void:
	assert_not_null(factory.create(MatchFactory.AMBUSH_SCENARIO, SEED), ", ".join(factory.errors))
	var allegiances: Array[String] = []
	for allegiance: AllegianceData in factory.allegiances:
		allegiances.append(allegiance.allegiance_name)
	assert_has(allegiances, CardIds.ROBBERS_ALLEGIANCE)
	var races: Dictionary[String, Array] = {}
	for race: RaceData in factory.races:
		races[race.race_name] = race.traits
	assert_eq_deep(races.get("Rongeur"), [] as Array[String])
	assert_eq_deep(races.get("Mustélidé"), [] as Array[String])
	assert_eq_deep(races.get("Oiseau"), [CardIds.FLYING_TRAIT] as Array[String])


# --- L'embuscade ----------------------------------------------------------------------------------


## Critère T42 : le bon premier joueur et la bonne règle d'échange des commandants.
func test_in_the_ambush_the_bandits_play_first_and_the_heroes_cannot_be_swapped() -> void:
	var setup: MatchSetup = factory.create_setup(MatchFactory.AMBUSH_SCENARIO, SEED)
	assert_not_null(setup, ", ".join(factory.errors))
	assert_eq(factory.scenario.display_name, "L'embuscade des bandits")
	assert_eq(setup.first_player_index, BANDITS)
	assert_false(setup.pre_combat_swap_allowed)
	assert_false(setup.can_swap_starting_commanders(PLAYER))
	assert_false(setup.swap_starting_commanders(PLAYER))
	assert_eq(setup.front_commanders[PLAYER].id, "heros_guerrier", "rien n'a bougé")
	var game := Match.new(setup)
	game.start()
	assert_eq(game.state.active_player_index, BANDITS)


# --- L'attaque du joueur --------------------------------------------------------------------------


## Critère T42 : le bon premier joueur et la bonne règle d'échange des commandants.
func test_in_the_attack_the_player_plays_first_and_can_swap_the_heroes() -> void:
	var setup: MatchSetup = factory.create_setup(MatchFactory.ATTACK_SCENARIO, SEED)
	assert_not_null(setup, ", ".join(factory.errors))
	assert_eq(factory.scenario.display_name, "L'attaque des bandits")
	assert_eq(setup.first_player_index, PLAYER)
	assert_true(setup.pre_combat_swap_allowed)
	assert_true(setup.can_swap_starting_commanders(PLAYER))
	assert_false(setup.can_swap_starting_commanders(BANDITS), "les bandits n'ont rien à échanger")
	assert_true(setup.swap_starting_commanders(PLAYER))
	var game := Match.new(setup)
	game.start()
	assert_eq(game.state.active_player_index, PLAYER)
	assert_eq(game.state.players[PLAYER].front_commander.data.id, "heros_lettre")
	assert_eq(game.state.players[PLAYER].back_commander.data.id, "heros_guerrier")


# --- Le POC ne change pas -------------------------------------------------------------------------


func test_the_poc_match_keeps_its_decks_its_commanders_and_its_terrain() -> void:
	var game: Match = factory.create_poc(SEED)
	assert_not_null(game, ", ".join(factory.errors))
	assert_eq(factory.scenario.sides[0].people, "Peuple du Grand-Étang")
	assert_eq(factory.scenario.sides[1].people, "Peuple des Prédateurs Aériens")
	assert_eq(game.terrain_id(), CardIds.SWAMP_TERRAIN)
	assert_eq(game.state.players[0].front_commander.data.id, "general_batracien")
	assert_eq(game.state.players[0].back_commander.data.id, "pretresse_du_grand_etang")
	for card: CardInstance in game.state.players[1].deck:
		assert_eq(card.data.allegiance if card.data.is_creature() else "Armée des prédateurs", "Armée des prédateurs")


# --- Une partie entière ---------------------------------------------------------------------------


## Les nouvelles données ne font pas planter l'IA du POC, qui ne sait pas encore jouer une escarmouche
## (T43) : chaque partie se joue jusqu'au bout, sans action refusée, et se termine par une victoire ou
## par la limite de tours.
func test_a_whole_skirmish_is_played_by_the_ai_without_error() -> void:
	for scenario_id: String in SCENARIOS:
		for seed_value: int in PLAYED_SEEDS:
			var game: Match = factory.create(scenario_id, seed_value)
			game.start()
			var where: String = "%s, graine %d" % [scenario_id, seed_value]
			assert_eq(MatchSimulation.play_to_the_end(game), "", where)
			assert_true(game.state.is_over(), where)
			if game.state.outcome == MatchState.Outcome.VICTORY:
				assert_true(game.objective_of(game.state.winner_index).is_met(), where)


# --- Outils ---------------------------------------------------------------------------------------


static func _ids(cards: Array[CardInstance]) -> Array[String]:
	var ids: Array[String] = []
	for card: CardInstance in cards:
		ids.append(card.data.id)
	ids.sort()
	return ids


static func _card(deck_path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(deck_path):
		if card.id == id:
			return card
	return null


## Le joueur actif termine son tour sans rien jouer ; personne ne répond.
static func _end_turn(game: Match) -> void:
	var player_index: int = game.state.active_player_index
	for _step: int in MatchFixture.MAX_STEPS:
		if game.state.active_player_index != player_index and game.awaited_decision() == MatchState.Decision.PLAY:
			return
		match game.awaited_decision():
			MatchState.Decision.PLAY:
				game.end_phase(player_index)
			MatchState.Decision.HAND_DISCARD:
				game.discard_for_hand_limit(player_index, game.state.active_player().hand[0])
			_:
				game.pass_priority(game.awaited_player())
