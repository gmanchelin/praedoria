extends GutTest
## Match : la phase de combat (T04). Les entités sont posées directement sur le plateau, pour
## construire chaque situation sans passer par les invocations.

## Comme dans le scénario du POC, c'est le second joueur de la liste qui commence.
const FIRST_PLAYER: int = 1
const SECOND_PLAYER: int = 0
## Une race qui donne Vol à toutes ses créatures, comme les Oiseaux.
const FLYING_RACE: String = "Oiseau"

var game: Match
var first: PlayerState
var second: PlayerState


func before_each() -> void:
	var setup := MatchSetup.new()
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var filler := _creature(1, 1, 1)
		filler.copies = RulesConfig.DECK_SIZE
		setup.decks.append(DeckBuilder.build([filler]))
	var birds := RaceData.new()
	birds.race_name = FLYING_RACE
	birds.traits = [CardIds.FLYING_TRAIT]
	setup.races = [birds]
	setup.first_player_index = FIRST_PLAYER
	game = Match.new(setup)
	game.start()
	game.end_phase(FIRST_PLAYER)  # phase de combat du premier joueur
	first = game.state.players[FIRST_PLAYER]
	second = game.state.players[SECOND_PLAYER]


# --- Dégâts ---------------------------------------------------------------------------------------


func test_a_3_2_attacking_a_4_2_deals_1_damage() -> void:
	var damages := _record_damages()
	var attacker := _put(first, _creature(3, 2, 5), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(4, 2, 5), Board.Line.FRONT, 0)
	assert_true(game.attack(FIRST_PLAYER, attacker, defender).ok)
	assert_eq(defender.damage, 1)
	assert_eq(attacker.damage, 0, "sans Contre-attaque, pas de riposte")
	var expected: Array[Array] = [[SECOND_PLAYER, defender, 1, attacker, MatchEvents.DamageKind.ATTACK]]
	assert_eq_deep(damages, expected)


func test_counter_attack_ripostes_with_the_same_calculation() -> void:
	var damages := _record_damages()
	var dealers: Array[int] = []
	game.events.damage_dealt.connect(
		func(_p: int, _t: CardInstance, _a: int, _s: CardInstance, _k: MatchEvents.DamageKind, dealer: int) -> void:
			dealers.append(dealer)
	)
	var attacker := _put(first, _creature(3, 2, 5), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(4, 2, 5, 1, [CardIds.COUNTER_ATTACK_TRAIT]), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, defender)
	assert_eq(defender.damage, 1)
	assert_eq(attacker.damage, 2, "4 - 2")
	var expected: Array[Array] = [
		[SECOND_PLAYER, defender, 1, attacker, MatchEvents.DamageKind.ATTACK],
		[FIRST_PLAYER, attacker, 2, defender, MatchEvents.DamageKind.RIPOSTE],
	]
	assert_eq_deep(damages, expected)
	assert_eq_deep(dealers, [FIRST_PLAYER, SECOND_PLAYER])  # l'attaquant, puis le défenseur qui riposte


func test_no_damage_when_attack_is_not_above_defense() -> void:
	var damages := _record_damages()
	var attacker := _put(first, _creature(2, 0, 3), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(0, 2, 3), Board.Line.FRONT, 0)
	assert_true(game.attack(FIRST_PLAYER, attacker, defender).ok, "attaquer reste permis")
	assert_eq(defender.damage, 0)
	assert_true(damages.is_empty())


## Aucune carte n'a de valeur négative, mais les malus (T05) pourront en produire.
func test_attack_and_defense_never_go_below_zero() -> void:
	var attacker := _put(first, _creature(2, -3, 5), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(-1, -1, 5, 1, [CardIds.COUNTER_ATTACK_TRAIT]), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, defender)
	assert_eq(defender.damage, 2, "Défense -1 comptée comme 0 : 2 - 0")
	assert_eq(attacker.damage, 0, "Attaque -1 comptée comme 0 : la riposte ne blesse pas")


func test_damage_persists_and_small_creatures_bring_down_a_big_one() -> void:
	var big := _put(second, _creature(0, 0, 3), Board.Line.FRONT, 0)
	var small := _put(first, _creature(2, 0, 1), Board.Line.FRONT, 0)
	var other_small := _put(first, _creature(2, 0, 1), Board.Line.FRONT, 1)
	game.attack(FIRST_PLAYER, small, big)
	_end_turn()
	_end_turn()
	game.end_phase(FIRST_PLAYER)
	assert_eq(big.damage, 2, "pas de soin en fin de tour")
	game.attack(FIRST_PLAYER, other_small, big)
	assert_false(second.board.contains(big))


func test_a_creature_at_0_hp_is_destroyed_and_goes_to_the_discard() -> void:
	var destroyed := _record_destructions()
	var attacker := _put(first, _creature(3, 0, 1), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(0, 1, 2), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, defender)
	assert_false(second.board.contains(defender))
	assert_true(second.discard.has(defender))
	assert_eq(defender.damage, 0, "une carte qui quitte le plateau perd ses dégâts")
	var expected: Array[Array] = [[SECOND_PLAYER, defender, MatchEvents.DestructionCause.COMBAT]]
	assert_eq_deep(destroyed, expected)


func test_a_killed_token_disappears() -> void:
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var tadpole := _put(second, _creature(0, 0, 1), Board.Line.FRONT, 0)
	tadpole.is_token = true
	game.attack(FIRST_PLAYER, attacker, tadpole)
	assert_false(second.board.contains(tadpole))
	assert_false(second.discard.has(tadpole))


func test_an_attacker_killed_by_the_riposte_goes_to_the_discard() -> void:
	var attacker := _put(first, _creature(1, 0, 2), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(3, 0, 5, 1, [CardIds.COUNTER_ATTACK_TRAIT]), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, defender)
	assert_false(first.board.contains(attacker))
	assert_true(first.discard.has(attacker))


func test_a_defender_that_dies_does_not_riposte() -> void:
	var attacker := _put(first, _creature(5, 0, 2), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(3, 0, 2, 1, [CardIds.COUNTER_ATTACK_TRAIT]), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, defender)
	assert_eq(attacker.damage, 0)


func test_the_riposte_ignores_range_and_works_even_if_the_defender_is_tapped() -> void:
	var attacker := _put(first, _creature(1, 0, 5, 2), Board.Line.FRONT, 0)
	_put(second, _creature(0, 0, 1), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(2, 0, 5, 1, [CardIds.COUNTER_ATTACK_TRAIT]), Board.Line.BACK, 0)
	defender.tapped = true
	assert_true(game.attack(FIRST_PLAYER, attacker, defender).ok)
	assert_eq(attacker.damage, 2, "portée 1 en ligne arrière, et engagée : elle riposte quand même")


func test_an_artifact_is_a_valid_target_and_does_not_riposte() -> void:
	var attacker := _put(first, _creature(3, 0, 5, 2), Board.Line.FRONT, 0)
	var eggs := _put(second, _artifact(1, 2), Board.Line.BACK, 1)
	assert_true(game.attack(FIRST_PLAYER, attacker, eggs).ok)
	assert_eq(attacker.damage, 0)
	assert_false(second.board.contains(eggs), "3 - 1 = 2 dégâts : ses 2 PV y passent")
	assert_true(second.discard.has(eggs))


func test_a_tadpole_can_attack_without_dealing_damage() -> void:
	var tadpole := _put(first, _creature(0, 0, 1), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(1, 0, 1), Board.Line.FRONT, 0)
	assert_true(game.attack(FIRST_PLAYER, tadpole, defender).ok)
	assert_eq(defender.damage, 0)


# --- Portée ---------------------------------------------------------------------------------------


func test_range_1_cannot_target_the_enemy_back_line() -> void:
	var attacker := _put(first, _creature(3, 0, 3), Board.Line.FRONT, 0)
	_put(second, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var back := _put(second, _creature(1, 0, 1), Board.Line.BACK, 0)
	_assert_refused(
		game.attack(FIRST_PLAYER, attacker, back), "Cible hors de portée : elle est à distance 2, la portée est de 1."
	)
	assert_false(attacker.tapped, "une attaque refusée n'engage pas")


func test_a_front_creature_with_range_2_reaches_the_enemy_back_line_even_if_our_front_is_occupied() -> void:
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 1)
	var attacker := _put(first, _creature(3, 0, 3, 2), Board.Line.FRONT, 0)
	_put(second, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var back := _put(second, _creature(0, 0, 5), Board.Line.BACK, 0)
	assert_true(game.attack(FIRST_PLAYER, attacker, back).ok)
	assert_eq(back.damage, 3)


## GDD, Portée et lignes : portée 2 = distance 2 exactement. Depuis la ligne de front, elle n'atteint
## pas la ligne de front adverse.
func test_a_front_creature_with_range_2_cannot_target_the_enemy_front_line() -> void:
	var attacker := _put(first, _creature(3, 0, 3, 2), Board.Line.FRONT, 0)
	var front := _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0)
	_assert_refused(
		game.attack(FIRST_PLAYER, attacker, front), "Cible hors de portée : elle est à distance 1, la portée est de 2."
	)


func test_a_back_creature_with_range_1_reaches_nothing() -> void:
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var attacker := _put(first, _creature(3, 0, 3), Board.Line.BACK, 0)
	var front := _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0)
	var back := _put(second, _creature(0, 0, 5), Board.Line.BACK, 0)
	_assert_refused(
		game.attack(FIRST_PLAYER, attacker, front), "Cible hors de portée : elle est à distance 2, la portée est de 1."
	)
	_assert_refused(
		game.attack(FIRST_PLAYER, attacker, back), "Cible hors de portée : elle est à distance 3, la portée est de 1."
	)


## GDD, Portée et lignes : la portée ne descend jamais sous 1.
func test_range_never_goes_below_1() -> void:
	var attacker := _put(first, _creature(3, 0, 3), Board.Line.FRONT, 0)
	var malus := StatModifier.new()
	malus.attack_range = -2
	malus.last_turn = 99
	attacker.modifiers.append(malus)
	assert_eq(game.range_of(attacker), 1)


func test_a_back_creature_with_range_2_reaches_only_the_enemy_front_line() -> void:
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var archer := _put(first, _creature(1, 0, 3, 2), Board.Line.BACK, 0)
	var other_archer := _put(first, _creature(1, 0, 3, 2), Board.Line.BACK, 1)
	var front := _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0)
	var back := _put(second, _creature(0, 0, 5), Board.Line.BACK, 0)
	assert_true(game.attack(FIRST_PLAYER, archer, front).ok)
	_assert_refused(
		game.attack(FIRST_PLAYER, other_archer, back), "Cible hors de portée : elle est à distance 3, la portée est de 2."
	)


func test_an_empty_line_does_not_shorten_the_distance() -> void:
	var attacker := _put(first, _creature(3, 0, 3), Board.Line.FRONT, 0)
	var altar := _put(second, _artifact(0, 3), Board.Line.BACK, 0)
	_assert_refused(
		game.attack(FIRST_PLAYER, attacker, altar), "Cible hors de portée : elle est à distance 2, la portée est de 1."
	)


# --- Avancée automatique --------------------------------------------------------------------------


func test_when_the_last_front_creature_dies_the_back_line_advances_at_the_end_of_the_attack_not_before() -> void:
	var attacker := _put(first, _creature(5, 0, 5), Board.Line.FRONT, 0)
	var last_front := _put(second, _creature(0, 0, 1), Board.Line.FRONT, 1)
	var left := _put(second, _creature(0, 0, 1), Board.Line.BACK, 0)
	var altar := _put(second, _artifact(0, 3), Board.Line.BACK, 1)
	var right := _put(second, _creature(0, 0, 1), Board.Line.BACK, 2)
	var steps: Array[String] = []
	game.events.entity_destroyed.connect(
		func(_player_index: int, _entity: CardInstance, _cause: MatchEvents.DestructionCause) -> void:
			steps.append("détruite, ligne arrière encore derrière : %s" % (second.board.line_of(left) == Board.Line.BACK))
	)
	game.events.attack_ended.connect(
		func(_player_index: int, _attacker: CardInstance, _target: CardInstance) -> void: steps.append("fin de l'attaque")
	)
	game.events.entity_moved.connect(
		func(_player_index: int, _entity: CardInstance, _line: Board.Line, slot: int, cause: MatchEvents.MoveCause) -> void:
			steps.append("avance %d (%s)" % [slot, cause == MatchEvents.MoveCause.AUTO_ADVANCE])
	)
	game.attack(FIRST_PLAYER, attacker, last_front)
	var expected: Array[String] = [
		"détruite, ligne arrière encore derrière : true",
		"fin de l'attaque",
		"avance 0 (true)",
		"avance 2 (true)",
	]
	assert_eq_deep(steps, expected)
	assert_eq(second.board.entity_at(Board.Line.FRONT, 0), left, "chacune avance en face de son emplacement")
	assert_eq(second.board.entity_at(Board.Line.FRONT, 2), right)
	assert_eq(second.board.entity_at(Board.Line.BACK, 1), altar, "les artéfacts restent en ligne arrière")
	assert_false(left.tapped, "avancer automatiquement n'engage pas")


func test_the_attacker_side_advances_too_when_the_riposte_kills_its_last_front_creature() -> void:
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var back := _put(first, _creature(1, 0, 1), Board.Line.BACK, 2)
	var defender := _put(second, _creature(3, 0, 5, 1, [CardIds.COUNTER_ATTACK_TRAIT]), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, defender)
	assert_eq(first.board.entity_at(Board.Line.FRONT, 2), back)


## Sinon, une seule action ferait avancer toute la ligne arrière, dégagée et prête à attaquer.
func test_the_last_front_creature_cannot_retreat() -> void:
	var scout := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	_put(first, _creature(1, 0, 1), Board.Line.BACK, 1)
	_put(first, _artifact(0, 1), Board.Line.BACK, 0)
	_assert_refused(
		game.change_line(FIRST_PLAYER, scout, 2), "Votre dernière créature de ligne de front ne peut pas reculer."
	)
	assert_eq(first.board.entity_at(Board.Line.FRONT, 0), scout)
	assert_false(scout.tapped)


func test_the_last_front_creature_cannot_retreat_even_with_an_empty_back_line() -> void:
	var scout := _put(first, _creature(1, 0, 1, 1, [CardIds.FLYING_TRAIT]), Board.Line.FRONT, 0)
	_assert_refused(
		game.change_line(FIRST_PLAYER, scout, 0), "Votre dernière créature de ligne de front ne peut pas reculer."
	)


# --- Changer de ligne -----------------------------------------------------------------------------


func test_changing_line_goes_to_a_free_slot_of_choice_and_taps() -> void:
	var moves: Array[Array] = []
	game.events.entity_moved.connect(
		func(player_index: int, entity: CardInstance, line: Board.Line, slot: int, cause: MatchEvents.MoveCause) -> void:
			moves.append([player_index, entity, line, slot, cause])
	)
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var scout := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 1)
	assert_true(game.change_line(FIRST_PLAYER, scout, 2).ok)
	assert_eq(first.board.entity_at(Board.Line.BACK, 2), scout)
	assert_true(first.board.is_free(Board.Line.FRONT, 1))
	assert_true(scout.tapped)
	var expected: Array[Array] = [[FIRST_PLAYER, scout, Board.Line.BACK, 2, MatchEvents.MoveCause.LINE_CHANGE]]
	assert_eq_deep(moves, expected)


func test_cannot_change_line_when_the_other_line_is_full() -> void:
	var runner := _put(first, _creature(1, 0, 1), Board.Line.BACK, 0)
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		_put(first, _creature(1, 0, 1), Board.Line.FRONT, slot)
	_assert_refused(game.change_line(FIRST_PLAYER, runner, 0), "L'autre ligne est pleine.")


func test_cannot_change_line_to_an_occupied_slot() -> void:
	var runner := _put(first, _creature(1, 0, 1), Board.Line.BACK, 0)
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 1)
	_assert_refused(game.change_line(FIRST_PLAYER, runner, 1), "Cet emplacement est occupé.")
	assert_true(game.change_line(FIRST_PLAYER, runner, 0).ok)


func test_an_artifact_never_changes_line() -> void:
	var altar := _put(first, _artifact(0, 3), Board.Line.BACK, 0)
	_assert_refused(game.change_line(FIRST_PLAYER, altar, 0), "Un artéfact ne change jamais de ligne.")


func test_changing_line_is_only_possible_in_the_combat_phase() -> void:
	_end_turn()
	_end_turn()
	var runner := _put(first, _creature(1, 0, 1), Board.Line.BACK, 0)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)
	_assert_refused(game.change_line(FIRST_PLAYER, runner, 0), "On ne change de ligne qu'en phase de combat.")


# --- Engagement et Vol ----------------------------------------------------------------------------


func test_attacking_taps_the_attacker() -> void:
	var tapped: Array[CardInstance] = []
	game.events.entity_tapped.connect(func(_player_index: int, entity: CardInstance) -> void: tapped.append(entity))
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0))
	assert_true(attacker.tapped)
	assert_eq_deep(tapped, [attacker])


func test_a_tapped_creature_cannot_attack() -> void:
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	attacker.tapped = true  # engagée par une capacité « Engager : »
	_assert_refused(
		game.attack(FIRST_PLAYER, attacker, _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0)),
		"Cette créature est engagée."
	)


func test_a_creature_cannot_attack_twice() -> void:
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, defender)
	_assert_refused(game.attack(FIRST_PLAYER, attacker, defender), "Cette créature a déjà attaqué.")


func test_a_creature_without_flying_cannot_change_line_and_attack_in_the_same_phase() -> void:
	var defender := _put(second, _creature(0, 0, 9), Board.Line.FRONT, 0)
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var mover := _put(first, _creature(1, 0, 1, 2), Board.Line.BACK, 0)
	game.change_line(FIRST_PLAYER, mover, 1)
	_assert_refused(
		game.attack(FIRST_PLAYER, mover, defender),
		"Sans Vol, une créature ne peut pas attaquer et changer de ligne dans la même phase."
	)
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 2)
	game.attack(FIRST_PLAYER, attacker, defender)
	_assert_refused(
		game.change_line(FIRST_PLAYER, attacker, 2),
		"Sans Vol, une créature ne peut pas attaquer et changer de ligne dans la même phase."
	)


func test_flying_allows_one_line_change_and_one_attack_in_either_order() -> void:
	var defender := _put(second, _creature(0, 0, 9), Board.Line.FRONT, 0)
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var diver := _put(first, _creature(1, 0, 1, 1, [CardIds.FLYING_TRAIT]), Board.Line.BACK, 0)
	assert_true(game.change_line(FIRST_PLAYER, diver, 1).ok)
	assert_true(game.attack(FIRST_PLAYER, diver, defender).ok, "Vol : elle attaque après avoir avancé")
	_assert_refused(game.change_line(FIRST_PLAYER, diver, 0), "Cette créature a déjà changé de ligne.")
	_assert_refused(game.attack(FIRST_PLAYER, diver, defender), "Cette créature a déjà attaqué.")

	var hunter := _put(first, _creature(1, 0, 1, 1, [CardIds.FLYING_TRAIT]), Board.Line.FRONT, 2)
	assert_true(game.attack(FIRST_PLAYER, hunter, defender).ok)
	assert_true(game.change_line(FIRST_PLAYER, hunter, 2).ok, "Vol : elle recule après avoir attaqué")


func test_a_creature_can_get_flying_from_its_race() -> void:
	var defender := _put(second, _creature(0, 0, 9), Board.Line.FRONT, 0)
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var bird_data := _creature(1, 0, 1)
	bird_data.race = FLYING_RACE
	var bird := _put(first, bird_data, Board.Line.BACK, 0)
	assert_true(game.change_line(FIRST_PLAYER, bird, 1).ok)
	assert_true(game.attack(FIRST_PLAYER, bird, defender).ok, "Vol, venu de sa race")


func test_a_flying_creature_tapped_by_something_else_cannot_act() -> void:
	var bird := _put(first, _creature(1, 0, 1, 1, [CardIds.FLYING_TRAIT]), Board.Line.FRONT, 0)
	bird.tapped = true  # engagée par une capacité « Engager : »
	_assert_refused(
		game.attack(FIRST_PLAYER, bird, _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0)),
		"Cette créature est engagée."
	)


## L'effet de l'Aigle royal arrive en T05 : on simule ici le dégagement qu'il produit.
func test_a_creature_untapped_by_an_effect_can_attack_again() -> void:
	var defender := _put(second, _creature(0, 0, 9), Board.Line.FRONT, 0)
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, defender)
	attacker.untap()
	assert_true(game.attack(FIRST_PLAYER, attacker, defender).ok)
	assert_true(attacker.tapped)


func test_a_flying_creature_untapped_by_an_effect_gets_both_actions_back() -> void:
	var defender := _put(second, _creature(0, 0, 9), Board.Line.FRONT, 0)
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var bird := _put(first, _creature(1, 0, 1, 1, [CardIds.FLYING_TRAIT]), Board.Line.FRONT, 1)
	game.attack(FIRST_PLAYER, bird, defender)
	game.change_line(FIRST_PLAYER, bird, 1)
	bird.untap()
	assert_true(game.change_line(FIRST_PLAYER, bird, 1).ok, "elle avance de nouveau")
	assert_true(game.attack(FIRST_PLAYER, bird, defender).ok, "et attaque de nouveau")


func test_combat_actions_are_forgotten_at_the_start_of_the_owner_turn() -> void:
	var defender := _put(second, _creature(0, 0, 9), Board.Line.FRONT, 0)
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, defender)
	_end_turn()
	_end_turn()
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, attacker, defender).ok)


# --- Refus ----------------------------------------------------------------------------------------


func test_cannot_attack_outside_the_combat_phase() -> void:
	_end_turn()
	_end_turn()
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	_assert_refused(
		game.attack(FIRST_PLAYER, attacker, _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0)),
		"On n'attaque qu'en phase de combat."
	)


func test_cannot_attack_with_a_creature_that_is_not_mine() -> void:
	var enemy := _put(second, _creature(1, 0, 1), Board.Line.FRONT, 0)
	_assert_refused(game.attack(FIRST_PLAYER, enemy, enemy), "Cette créature n'est pas sur votre plateau.")


func test_cannot_attack_my_own_creature() -> void:
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var friend := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 1)
	_assert_refused(game.attack(FIRST_PLAYER, attacker, friend), "Cette cible n'est pas sur le plateau adverse.")


func test_an_artifact_cannot_attack() -> void:
	_put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var altar := _put(first, _artifact(0, 3), Board.Line.BACK, 0)
	_assert_refused(
		game.attack(FIRST_PLAYER, altar, _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0)),
		"Un artéfact n'attaque pas."
	)


func test_an_empty_slot_can_neither_attack_nor_be_attacked() -> void:
	var attacker := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var defender := _put(second, _creature(0, 0, 5), Board.Line.FRONT, 0)
	_assert_refused(game.attack(FIRST_PLAYER, attacker, null), "Cette cible n'est pas sur le plateau adverse.")
	_assert_refused(game.attack(FIRST_PLAYER, null, defender), "Cette créature n'est pas sur votre plateau.")
	_assert_refused(game.change_line(FIRST_PLAYER, null, 0), "Cette créature n'est pas sur votre plateau.")
	assert_false(attacker.tapped)


func test_the_opponent_cannot_attack_during_my_turn() -> void:
	var enemy := _put(second, _creature(1, 0, 1), Board.Line.FRONT, 0)
	var mine := _put(first, _creature(1, 0, 1), Board.Line.FRONT, 0)
	_assert_refused(game.attack(SECOND_PLAYER, enemy, mine), "Ce n'est pas votre tour.")


# --- Outils ---------------------------------------------------------------------------------------


func _creature(
	attack: int, defense: int, hp: int, attack_range: int = 1, traits: Array[String] = []
) -> CardData:
	var data := CardData.new()
	data.id = "creature_testee"
	data.card_type = CardData.CardType.CREATURE
	data.copies = 1
	data.attack = attack
	data.defense = defense
	data.hp = hp
	data.attack_range = attack_range
	data.traits = traits
	return data


func _artifact(defense: int, hp: int) -> CardData:
	var data := CardData.new()
	data.id = "artefact_teste"
	data.card_type = CardData.CardType.ARTIFACT
	data.copies = 1
	data.defense = defense
	data.hp = hp
	return data


func _put(player: PlayerState, data: CardData, line: Board.Line, slot: int) -> CardInstance:
	var entity := CardInstance.new(data)
	player.board.place(entity, line, slot)
	return entity


func _record_damages() -> Array[Array]:
	var damages: Array[Array] = []
	game.events.damage_dealt.connect(
		func(
			player_index: int, target: CardInstance, amount: int, source: CardInstance,
			kind: MatchEvents.DamageKind, _dealer: int
		) -> void:
			damages.append([player_index, target, amount, source, kind])
	)
	return damages


func _record_destructions() -> Array[Array]:
	var destroyed: Array[Array] = []
	game.events.entity_destroyed.connect(
		func(player_index: int, entity: CardInstance, cause: MatchEvents.DestructionCause) -> void:
			destroyed.append([player_index, entity, cause])
	)
	return destroyed


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok, "l'action aurait dû être refusée : " + reason)
	assert_eq(result.reason, reason)


## Termine le tour du joueur actif, depuis sa phase principale ou sa phase de combat.
func _end_turn() -> void:
	var player_index: int = game.state.active_player_index
	while game.state.active_player_index == player_index:
		assert_true(game.end_phase(player_index).ok)
