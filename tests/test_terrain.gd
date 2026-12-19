extends GutTest
## Terrain (T06) : un terrain donne ses bonus aux créatures de sa race. Sur le Marécage, les
## Batraciens ont +1 PV (T11), et chaque joueur peut invoquer un jeton Têtard au début de sa phase
## principale (GDD, Terrain).

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK

var fixture: MatchFixture
var game: Match
var first: PlayerState
var second: PlayerState


func before_each() -> void:
	fixture = MatchFixture.new(CardIds.SWAMP_TERRAIN)
	game = fixture.game
	first = fixture.first
	second = fixture.second


# --- Bonus des Batraciens -------------------------------------------------------------------------


func test_on_the_swamp_batrachians_have_1_more_hp() -> void:
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	assert_eq(game.attack_of(frog), 1)
	assert_eq(game.defense_of(frog), 2)
	assert_eq(game.max_hp_of(frog), 2 + 1)
	assert_eq(game.remaining_hp_of(frog), 2 + 1)


## Un terrain de test qui donne à chaque caractéristique un bonus différent.
func test_a_terrain_gives_its_race_its_attack_defense_and_hp_bonus() -> void:
	var plain := _terrain_fixture()
	var frog := plain.put_card(plain.second, "grenouille_sentinelle", FRONT, 0)
	assert_eq(plain.game.attack_of(frog), 1 + 1)
	assert_eq(plain.game.defense_of(frog), 2 + 2)
	assert_eq(plain.game.max_hp_of(frog), 2 + 3)
	assert_eq(plain.game.remaining_hp_of(frog), 2 + 3)


func test_the_terrain_bonus_does_not_depend_on_the_allegiance() -> void:
	var plain := _terrain_fixture()
	var frog := plain.put_card(plain.first, "grenouille_sentinelle", FRONT, 0)
	assert_eq(plain.game.attack_of(frog), 1 + 1, "un Batracien de l'autre camp l'a aussi")


func test_tadpoles_and_birds_do_not_have_the_terrain_bonus() -> void:
	var plain := _terrain_fixture()
	var tadpole := plain.tadpole(plain.second, FRONT, 0)
	var bird := plain.put_card(plain.first, "buse_chasseresse", FRONT, 0)
	assert_eq(plain.game.attack_of(tadpole), 0, "un Têtard est un Bébé Batracien")
	assert_eq(plain.game.defense_of(tadpole), 0)
	assert_eq(plain.game.max_hp_of(tadpole), 1)
	assert_eq(plain.game.attack_of(bird), 3)
	assert_eq(plain.game.defense_of(bird), 1)
	assert_eq(plain.game.max_hp_of(bird), 3)


func test_without_terrain_batrachians_have_no_bonus() -> void:
	var plain := MatchFixture.new()
	var frog := plain.put_card(plain.second, "grenouille_sentinelle", FRONT, 0)
	assert_eq(plain.game.attack_of(frog), 1)
	assert_eq(plain.game.max_hp_of(frog), 2)


## Serres Lacérantes inflige 2 dégâts : la Grenouille Sentinelle (2 PV) y survit sur le Marécage.
func test_the_extra_hp_keeps_a_batrachian_alive() -> void:
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	game.start()
	fixture.pass_all()
	first.resources = 10
	var claws := fixture.to_hand(first, "serres_lacerantes")
	assert_true(game.cast_spell(FIRST_PLAYER, claws, EffectTargets.on(frog)).ok)
	assert_true(second.board.contains(frog))
	assert_eq(game.remaining_hp_of(frog), 1)


# --- Le Têtard du Marécage ------------------------------------------------------------------------


func test_at_the_start_of_the_main_phase_the_swamp_offers_a_tadpole() -> void:
	var offers: Array[int] = []
	game.events.decision_required.connect(
		func(player_index: int, decision: MatchState.Decision) -> void:
			if decision == MatchState.Decision.TERRAIN_TOKEN:
				offers.append(player_index)
	)
	game.start()
	assert_eq(game.state.phase, MatchState.Phase.MAIN)
	assert_eq(game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	assert_eq(game.awaited_player(), FIRST_PLAYER)
	assert_eq_deep(offers, [FIRST_PLAYER])
	var result := game.summon_terrain_token(FIRST_PLAYER, FRONT, 1)
	assert_true(result.ok, result.reason)
	var tadpole: CardInstance = first.board.entity_at(FRONT, 1)
	assert_eq(tadpole.data.id, CardIds.TADPOLE_TOKEN)
	assert_true(tadpole.is_token)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_the_player_may_decline_the_tadpole() -> void:
	game.start()
	assert_true(game.pass_priority(FIRST_PLAYER).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)
	assert_true(first.board.entities().is_empty())


func test_the_opponent_is_offered_a_tadpole_at_the_start_of_his_main_phase() -> void:
	game.start()
	game.pass_priority(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	assert_eq(game.state.active_player_index, SECOND_PLAYER)
	assert_eq(game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	assert_eq(game.awaited_player(), SECOND_PLAYER)


## Critère T06 : le Marécage ne propose pas de Têtard à un joueur dont le plateau est plein.
func test_the_swamp_offers_no_tadpole_when_the_board_is_full() -> void:
	for line: Board.Line in [FRONT, BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			fixture.put(first, MatchFixture.creature(0, 0, 1), line, slot)
	game.start()
	assert_eq(game.state.phase, MatchState.Phase.MAIN)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_other_actions_wait_for_the_tadpole_decision() -> void:
	game.start()
	_assert_refused(game.end_phase(FIRST_PLAYER), "Le terrain vous propose un Têtard : invoquez-le, ou passez.")


func test_only_the_active_player_may_take_the_tadpole() -> void:
	game.start()
	_assert_refused(game.summon_terrain_token(SECOND_PLAYER, FRONT, 0), "Ce n'est pas votre tour.")
	_assert_refused(game.pass_priority(SECOND_PLAYER), "Il n'y a rien à passer : le moteur n'attend pas votre réponse.")


func test_the_tadpole_follows_the_summoning_rules() -> void:
	fixture.put(first, MatchFixture.creature(0, 0, 1), FRONT, 0)
	game.start()
	_assert_refused(game.summon_terrain_token(FIRST_PLAYER, FRONT, 0), "Cet emplacement est occupé.")
	assert_true(game.summon_terrain_token(FIRST_PLAYER, BACK, 2).ok, "derrière une créature de front")


func test_the_tadpole_cannot_go_to_the_back_line_without_a_front_creature() -> void:
	game.start()
	_assert_refused(
		game.summon_terrain_token(FIRST_PLAYER, BACK, 0),
		"Il faut au moins une créature en ligne de front pour invoquer en ligne arrière."
	)


func test_only_one_tadpole_per_main_phase() -> void:
	game.start()
	game.summon_terrain_token(FIRST_PLAYER, FRONT, 0)
	_assert_refused(
		game.summon_terrain_token(FIRST_PLAYER, FRONT, 1), "Le terrain ne vous propose pas de jeton maintenant."
	)


## Comme après une invocation, l'adversaire peut jouer un sort rapide.
func test_after_the_tadpole_the_opponent_may_cast_a_fast_spell() -> void:
	fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 2
	game.start()
	assert_eq(game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN, "Brume n'avait pas de cible")
	game.summon_terrain_token(FIRST_PLAYER, FRONT, 0)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), SECOND_PLAYER)


func test_a_fast_spell_waits_for_the_tadpole_decision() -> void:
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var mist := fixture.fast_spell_to_hand(first, "brume_du_marais")
	game.start()
	assert_eq(game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, mist, EffectTargets.on(second.board.entity_at(FRONT, 0))),
		"Le terrain vous propose un Têtard : invoquez-le, ou passez."
	)


# --- Outils ---------------------------------------------------------------------------------------


## Un match sur un terrain de test : +1/+2 et +3 PV aux Batraciens, sans jeton.
func _terrain_fixture() -> MatchFixture:
	var terrain := TerrainData.new()
	terrain.id = "terrain_de_test"
	terrain.display_name = "Terrain de test"
	terrain.bonus_race = "Batracien"
	terrain.bonus_attack = 1
	terrain.bonus_defense = 2
	terrain.bonus_hp = 3
	return MatchFixture.new("", [], false, terrain)


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok)
	assert_eq(result.reason, reason)
