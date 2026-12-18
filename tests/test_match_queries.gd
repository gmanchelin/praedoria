extends GutTest
## Match : ce que le joueur peut faire maintenant (T08a). L'UI s'en sert pour savoir quoi proposer,
## l'IA pour choisir. Chaque requête fait les vérifications de l'action qu'elle annonce.

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK

var fixture: MatchFixture
var game: Match
var first: PlayerState
var second: PlayerState


func before_each() -> void:
	fixture = MatchFixture.new()
	game = fixture.game
	first = fixture.first
	second = fixture.second
	game.start()
	first.resources = 10
	second.resources = 10


# --- Invocation -----------------------------------------------------------------------------------


func test_a_creature_is_summoned_in_the_front_line_of_an_empty_board() -> void:
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	assert_eq_deep(_names(game.summon_places(FIRST_PLAYER, falcon)), ["F0", "F1", "F2"])


func test_with_a_front_creature_the_back_line_opens() -> void:
	fixture.put_card(first, "crecerelle_eclaireuse", FRONT, 1)
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	assert_eq_deep(_names(game.summon_places(FIRST_PLAYER, falcon)), ["F0", "F2", "B0", "B1", "B2"])


func test_an_artifact_goes_to_the_back_line_only() -> void:
	var nest := fixture.to_hand(first, "nid_de_guet")
	assert_eq_deep(_names(game.summon_places(FIRST_PLAYER, nest)), ["B0", "B1", "B2"])


func test_no_summon_place_without_enough_resources_or_for_a_spell() -> void:
	first.resources = 2
	assert_true(game.summon_places(FIRST_PLAYER, fixture.to_hand(first, "faucon_pelerin")).is_empty())
	assert_true(game.summon_places(FIRST_PLAYER, fixture.to_hand(first, "cri_de_chasse")).is_empty())


func test_no_summon_place_outside_your_main_phase() -> void:
	var frog := fixture.to_hand(second, "grenouille_sentinelle")
	assert_true(game.summon_places(SECOND_PLAYER, frog).is_empty(), "pas son tour")
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	game.end_phase(FIRST_PLAYER)
	assert_true(game.summon_places(FIRST_PLAYER, falcon).is_empty(), "phase de combat")


## Le Têtard détruit libère son emplacement, mais ne compte plus comme créature de front.
func test_with_batramorphosis_the_tadpole_slot_is_free() -> void:
	fixture.end_turn()
	second.resources = 0
	var tadpole := fixture.tadpole(second, FRONT, 1)
	var frog := fixture.to_hand(second, "grenouille_sentinelle")
	assert_true(game.summon_places(SECOND_PLAYER, frog).is_empty(), "elle coûte 1 sans Batramorphose")
	assert_eq_deep(_names(game.summon_places(SECOND_PLAYER, frog, tadpole)), ["F0", "F1", "F2"])


func test_only_a_creature_with_batramorphosis_destroys_a_tadpole() -> void:
	var tadpole := fixture.tadpole(first, FRONT, 0)
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	assert_true(game.summon_places(FIRST_PLAYER, falcon, tadpole).is_empty())


func test_the_axolotl_is_summoned_from_the_discard_where_the_tadpole_was() -> void:
	var axolotl := CardInstance.new(fixture.card("axolotl_regenerant"))
	first.discard.append(axolotl)
	var tadpole := fixture.tadpole(first, FRONT, 2)
	assert_eq_deep(_names(game.discard_summon_places(FIRST_PLAYER, axolotl, tadpole)), ["F0", "F1", "F2"])
	var frog := CardInstance.new(fixture.card("grenouille_sentinelle"))
	first.discard.append(frog)
	assert_true(game.discard_summon_places(FIRST_PLAYER, frog, tadpole).is_empty(), "seul l'Axolotl")
	var enemy_tadpole := fixture.tadpole(second, FRONT, 0)
	assert_true(game.discard_summon_places(FIRST_PLAYER, axolotl, enemy_tadpole).is_empty())


# --- Combat ---------------------------------------------------------------------------------------


func test_attack_targets_are_the_enemies_in_range() -> void:
	var near := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", BACK, 0)
	var attacker := fixture.put(first, MatchFixture.creature(1, 0, 1), FRONT, 0)
	assert_true(game.attack_targets(FIRST_PLAYER, attacker).is_empty(), "phase principale")
	game.end_phase(FIRST_PLAYER)
	assert_eq_deep(game.attack_targets(FIRST_PLAYER, attacker), [near])
	game.attack(FIRST_PLAYER, attacker, near)
	assert_true(game.attack_targets(FIRST_PLAYER, attacker).is_empty(), "elle a déjà attaqué")


func test_attack_targets_follow_the_buffalo_toad() -> void:
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var buffalo := fixture.put_card(second, "crapaud_buffle", FRONT, 1)
	var attacker := fixture.put(first, MatchFixture.creature(1, 0, 1), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_eq_deep(game.attack_targets(FIRST_PLAYER, attacker), [buffalo])


func test_new_attack_targets_are_offered_to_the_attacker_on_a_replay() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var newcomer := fixture.put_card(second, "grenouille_sentinelle", BACK, 1)
	fixture.put_card(second, "grenouille_sentinelle", BACK, 2)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(5, 0, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.new_attack_targets(FIRST_PLAYER).is_empty(), "pas de replay")
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(newcomer, BoardPlace.new(FRONT, 1)))
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_eq_deep(game.new_attack_targets(FIRST_PLAYER), [target, newcomer])
	assert_true(game.new_attack_targets(SECOND_PLAYER).is_empty(), "ce n'est pas son attaque")


func test_line_change_places_are_the_free_slots_of_the_other_line() -> void:
	var leaving := fixture.put(first, MatchFixture.creature(1, 0, 1), FRONT, 0)
	var last := fixture.put(first, MatchFixture.creature(1, 0, 1), FRONT, 1)
	fixture.put(first, MatchFixture.creature(1, 0, 1), BACK, 2)
	assert_true(game.line_change_places(FIRST_PLAYER, leaving).is_empty(), "phase principale")
	game.end_phase(FIRST_PLAYER)
	assert_eq_deep(_names(game.line_change_places(FIRST_PLAYER, leaving)), ["B0", "B1"])
	var enemy := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	assert_true(game.line_change_places(FIRST_PLAYER, enemy).is_empty(), "pas une créature du joueur")
	game.change_line(FIRST_PLAYER, leaving, 0)
	assert_true(game.line_change_places(FIRST_PLAYER, last).is_empty(), "la dernière créature de front reste")


# --- Décisions ------------------------------------------------------------------------------------


func test_the_terrain_token_places_are_offered_to_the_active_player_only() -> void:
	var swamp := MatchFixture.new(CardIds.SWAMP_TERRAIN)
	swamp.game.start()
	assert_eq(swamp.game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	assert_eq_deep(_names(swamp.game.terrain_token_places(FIRST_PLAYER)), ["F0", "F1", "F2"])
	assert_true(swamp.game.terrain_token_places(SECOND_PLAYER).is_empty())
	assert_true(swamp.game.can_pass(FIRST_PLAYER), "il peut renoncer au Têtard")
	assert_false(swamp.game.can_end_phase(FIRST_PLAYER), "il doit d'abord décider")
	swamp.game.pass_priority(FIRST_PLAYER)
	assert_true(swamp.game.terrain_token_places(FIRST_PLAYER).is_empty())


func test_end_phase_and_pass_follow_the_awaited_decision() -> void:
	assert_true(game.can_end_phase(FIRST_PLAYER))
	assert_false(game.can_end_phase(SECOND_PLAYER))
	assert_false(game.can_pass(FIRST_PLAYER), "rien à passer")
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(frog))
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_true(game.can_pass(SECOND_PLAYER))
	assert_false(game.can_pass(FIRST_PLAYER))
	assert_false(game.can_end_phase(FIRST_PLAYER), "l'adversaire peut répondre")


func test_commanders_can_swap_in_the_combat_phase_only() -> void:
	var with_commanders := MatchFixture.new("", [], true)
	with_commanders.game.start()
	assert_false(with_commanders.game.can_swap_commanders(FIRST_PLAYER), "phase principale")
	with_commanders.game.end_phase(FIRST_PLAYER)
	assert_true(with_commanders.game.can_swap_commanders(FIRST_PLAYER))
	assert_false(with_commanders.game.can_swap_commanders(SECOND_PLAYER))
	with_commanders.game.swap_commanders(FIRST_PLAYER)
	assert_false(with_commanders.game.can_swap_commanders(FIRST_PLAYER), "une fois par tour")
	assert_false(game.can_swap_commanders(FIRST_PLAYER), "pas de commandants")


# --- Affichage ------------------------------------------------------------------------------------


func test_the_traits_of_a_creature_include_those_of_its_race() -> void:
	var toad := CardInstance.new(fixture.card("crapaud_a_peau_toxique"))
	assert_eq_deep(game.traits_of(toad), ["Peau toxique", "Batramorphose"])
	var falcon := CardInstance.new(fixture.card("faucon_pelerin"))
	assert_true(game.traits_of(falcon).has("Vol"))
	var spell := CardInstance.new(fixture.card("cri_de_chasse"))
	assert_true(game.traits_of(spell).is_empty(), "un sort n'a pas les traits de sa race")


## Les emplacements, lisibles dans les messages d'échec : F pour le front, B pour l'arrière.
static func _names(places: Array[BoardPlace]) -> Array[String]:
	var result: Array[String] = []
	for place: BoardPlace in places:
		result.append("%s%d" % ["F" if place.line == FRONT else "B", place.slot])
	return result
