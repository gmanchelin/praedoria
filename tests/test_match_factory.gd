extends GutTest
## MatchFactory : le match du POC monté depuis data/ (T08a).

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 42

var factory: MatchFactory


func before_each() -> void:
	factory = MatchFactory.new()


func test_the_poc_match_follows_its_scenario() -> void:
	var game: Match = factory.create_poc(SEED)
	assert_not_null(game, ", ".join(factory.errors))
	assert_eq(factory.scenario.id, MatchFactory.POC_SCENARIO)
	assert_eq(factory.scenario.sides[BATRACHIANS].people, "Peuple du Grand-Étang")
	assert_eq(game.terrain_id(), CardIds.SWAMP_TERRAIN)
	assert_eq(game.state.active_player_index, BIRDS, "les Prédateurs Aériens commencent")
	assert_eq(game.objective_of(BATRACHIANS).counter_name(), "Paix")
	assert_eq(game.objective_of(BIRDS).counter_name(), "Conquête")
	assert_eq(game.state.players[BATRACHIANS].front_commander.data.id, "general_batracien")
	assert_eq(game.state.players[BIRDS].back_commander.data.id, "grand_duc_stratege")


## L'écran d'avant-combat ajuste la configuration du match (position des commandants du joueur) avant
## que le match existe.
func test_the_setup_of_the_poc_match_can_be_adjusted_before_the_match() -> void:
	var setup: MatchSetup = factory.create_poc_setup(SEED)
	assert_not_null(setup, ", ".join(factory.errors))
	assert_eq(setup.seed_value, SEED)
	setup.swap_starting_commanders(BATRACHIANS)
	var game := Match.new(setup)
	assert_eq(game.state.players[BATRACHIANS].front_commander.data.id, "pretresse_du_grand_etang")
	assert_eq(game.state.players[BATRACHIANS].back_commander.data.id, "general_batracien")


func test_each_player_plays_the_deck_of_his_people() -> void:
	var game: Match = factory.create_poc(SEED)
	for player: PlayerState in game.state.players:
		assert_eq(player.deck.size(), RulesConfig.DECK_SIZE)
	assert_eq(game.state.players[BATRACHIANS].deck[0].data.race, "Batracien")
	assert_eq(game.state.players[BIRDS].deck[0].data.race, "Oiseau")


func test_the_factory_loads_the_texts_of_the_tooltips() -> void:
	assert_not_null(factory.create_poc(SEED), ", ".join(factory.errors))
	var traits: Array[String] = []
	for trait_data: TraitData in factory.traits:
		traits.append(trait_data.trait_name)
	assert_has(traits, CardIds.FLYING_TRAIT)
	var races: Array[String] = []
	for race: RaceData in factory.races:
		races.append(race.race_name)
	assert_has(races, "Batracien")
	var allegiances: Array[String] = []
	for allegiance: AllegianceData in factory.allegiances:
		allegiances.append(allegiance.allegiance_name)
	assert_has(allegiances, factory.scenario.sides[BATRACHIANS].allegiance)


func test_a_match_that_cannot_be_built_leaves_no_tooltip_text() -> void:
	factory.create_poc(SEED)
	assert_null(factory.create("bataille_inconnue", SEED))
	assert_eq(factory.traits.size(), 0)
	assert_eq(factory.races.size(), 0)
	assert_eq(factory.allegiances.size(), 0)


func test_the_same_seed_gives_the_same_match() -> void:
	assert_eq_deep(_starting_hand(SEED), _starting_hand(SEED))
	assert_ne(_starting_hand(SEED), _starting_hand(SEED + 1), "une autre graine, une autre main")


func test_an_unknown_scenario_gives_no_match() -> void:
	assert_null(factory.create("bataille_inconnue", SEED))
	assert_eq_deep(factory.errors, ["res://data/scenarios.csv : pas de scénario « bataille_inconnue »."])


func _starting_hand(seed_value: int) -> Array[String]:
	var game: Match = factory.create_poc(seed_value)
	game.start()
	var ids: Array[String] = []
	for card: CardInstance in game.state.players[BIRDS].hand:
		ids.append(card.data.id)
	return ids
