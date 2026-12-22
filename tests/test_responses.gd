extends GutTest
## Match : répondre à un sort ou à une attaque, attaque ratée et replay, Repli dans le Grand-Étang (T05a).

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER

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


# --- Répondre à un sort ---------------------------------------------------------------------------


func test_the_opponent_may_respond_to_a_spell_and_the_response_resolves_first() -> void:
	var frog := fixture.put_card(second, "salamandre_gardienne", Board.Line.FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var claws := fixture.to_hand(first, "serres_lacerantes")
	var order: Array[String] = []
	game.events.decision_required.connect(
		func(player_index: int, decision: MatchState.Decision) -> void:
			order.append("décision %d %d" % [player_index, decision])
	)
	game.events.entity_moved.connect(
		func(_p: int, _e: CardInstance, _l: Board.Line, _s: int, _c: MatchEvents.MoveCause) -> void:
			order.append("repli")
	)
	game.events.damage_dealt.connect(
		func(_p: int, _t: CardInstance, _a: int, _s: CardInstance, _k: MatchEvents.DamageKind, _dealer: int) -> void:
			order.append("dégâts")
	)
	assert_true(game.cast_spell(FIRST_PLAYER, claws, EffectTargets.on(frog)).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), SECOND_PLAYER)
	assert_eq_deep(game.state.resolution_zone, [claws])
	var result := game.cast_spell(SECOND_PLAYER, retreat, _to_back(frog, 0))
	assert_true(result.ok, result.reason)
	assert_eq_deep(order, ["décision %d %d" % [SECOND_PLAYER, MatchState.Decision.RESPOND], "repli", "dégâts"])
	assert_eq(frog.damage, 2, "toujours ciblée après son repli")
	assert_true(first.discard.has(claws))
	assert_true(second.discard.has(retreat))
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_passing_lets_the_spell_resolve() -> void:
	var enemy := fixture.put_card(second, "salamandre_gardienne", Board.Line.FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(enemy))
	assert_eq(enemy.damage, 0, "le sort attend la réponse")
	assert_true(game.pass_priority(SECOND_PLAYER).ok)
	assert_eq(enemy.damage, 2)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_the_caster_waits_while_the_opponent_may_respond() -> void:
	var enemy := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(enemy))
	_assert_refused(game.end_phase(FIRST_PLAYER), "L'adversaire peut répondre : attendez sa décision.")
	_assert_refused(
		game.pass_priority(FIRST_PLAYER), "Il n'y a rien à passer : le moteur n'attend pas votre réponse."
	)


func test_a_normal_spell_cannot_be_a_response() -> void:
	var enemy := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var mine := fixture.put(first, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var their_claws := fixture.to_hand(second, "serres_lacerantes")
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(enemy))
	_assert_refused(
		game.cast_spell(SECOND_PLAYER, their_claws, EffectTargets.on(mine)), "On ne répond qu'avec un sort rapide."
	)


## Critère T05a : pas de réponse à une réponse. Le premier joueur a pourtant un sort rapide jouable.
func test_no_response_to_a_response() -> void:
	var frog := fixture.put_card(second, "salamandre_gardienne", Board.Line.FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var my_frog := fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var my_retreat := fixture.to_hand(first, "repli_dans_le_grand_etang")
	var decisions: Array[int] = []
	game.events.decision_required.connect(
		func(player_index: int, _d: MatchState.Decision) -> void: decisions.append(player_index)
	)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(frog))
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, my_retreat, _to_back(my_frog, 0)),
		"L'adversaire peut répondre : attendez sa décision."
	)
	game.cast_spell(SECOND_PLAYER, retreat, _to_back(frog, 0))
	# Le lanceur n'a jamais eu la main pour répondre à la réponse.
	assert_eq_deep(decisions, [SECOND_PLAYER])
	assert_eq(frog.damage, 2, "réponse puis sort : tout est résolu")
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


## Une future carte pourrait détruire la cible en réponse : on la retire ici à la main.
func test_a_spell_whose_target_is_gone_has_no_effect_and_its_cost_stays_paid() -> void:
	var enemy := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var fizzled: Array[CardInstance] = []
	game.events.spell_fizzled.connect(func(_p: int, card: CardInstance) -> void: fizzled.append(card))
	var claws := fixture.to_hand(first, "serres_lacerantes")
	game.cast_spell(FIRST_PLAYER, claws, EffectTargets.on(enemy))
	second.board.remove(enemy)
	game.pass_priority(SECOND_PLAYER)
	assert_eq(enemy.damage, 0)
	assert_eq_deep(fizzled, [claws])
	assert_true(first.discard.has(claws))
	assert_eq(first.resources, 7)


# --- Repli dans le Grand-Étang ---------------------------------------------------------------------------


## Critère T05a : Repli dans le Grand-Étang porte la race Batracien, il ne cible pas un Têtard.
func test_retreat_cannot_target_a_tadpole() -> void:
	fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var tadpole := fixture.tadpole(first, Board.Line.FRONT, 1)
	var retreat := fixture.to_hand(first, "repli_dans_le_grand_etang")
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, retreat, _to_back(tadpole, 1)),
		"Ce sort ne cible qu'une créature de race Batracien."
	)
	for targets: EffectTargets in game.valid_targets(FIRST_PLAYER, retreat):
		assert_ne(targets.creature, tadpole)


func test_retreat_moves_one_of_your_creatures_and_gives_it_0_2_until_the_end_of_the_turn() -> void:
	fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var frog := fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var moves: Array[MatchEvents.MoveCause] = []
	game.events.entity_moved.connect(
		func(_p: int, _e: CardInstance, _l: Board.Line, _s: int, cause: MatchEvents.MoveCause) -> void:
			moves.append(cause)
	)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "repli_dans_le_grand_etang"), _to_back(frog, 2))
	assert_eq(first.board.entity_at(Board.Line.BACK, 2), frog)
	assert_eq_deep(moves, [MatchEvents.MoveCause.EFFECT])
	assert_false(frog.tapped, "un effet qui déplace n'engage pas")
	assert_eq(game.defense_of(frog), 4, "2 + 2")
	fixture.end_turn()
	assert_eq(game.defense_of(frog), 2)


func test_retreat_needs_a_free_slot_in_the_other_line() -> void:
	var frog := fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		fixture.put(first, MatchFixture.artifact(0, 1), Board.Line.BACK, slot)
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "repli_dans_le_grand_etang"), _to_back(frog, 0)),
		"L'autre ligne de cette créature est pleine."
	)


func test_retreat_targets_only_your_own_creatures() -> void:
	var enemy := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "repli_dans_le_grand_etang"), _to_back(enemy, 0)),
		"Ciblez l'une de vos créatures."
	)


# --- Répondre à une attaque : attaque ratée et replay ---------------------------------------------


func test_the_defender_may_respond_to_an_attack_then_it_resolves() -> void:
	var defender := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 5), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, attacker, defender).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), SECOND_PLAYER)
	assert_eq(defender.damage, 0, "l'attaque attend la réponse")
	_assert_refused(game.end_phase(FIRST_PLAYER), "L'adversaire peut répondre : attendez sa décision.")
	game.pass_priority(SECOND_PLAYER)
	assert_eq(defender.damage, 1, "3 − 2")
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "une seule fenêtre par action")


## Critère T05a : Repli dans le Grand-Étang sur la cible d'une attaque de portée 1, sans autre
## créature à portée → attaque ratée.
func test_retreat_on_the_target_of_a_range_1_attack_makes_it_miss() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", Board.Line.BACK, 1)
	fixture.put_card(second, "palissade_de_roseaux", Board.Line.BACK, 2)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(5, 0, 5), Board.Line.FRONT, 0)
	var missed: Array[CardInstance] = []
	game.events.attack_missed.connect(func(_p: int, a: CardInstance, _t: CardInstance) -> void: missed.append(a))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, _to_back(target, 0))
	assert_eq(target.damage, 0)
	assert_eq_deep(missed, [attacker])
	assert_true(attacker.tapped, "l'attaquant reste engagé")
	_assert_refused(game.attack(FIRST_PLAYER, attacker, target), "Cette créature a déjà attaqué.")
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


## Critère T05a, règle précisée pendant T08a : la cible se replie hors de portée, mais d'autres
## créatures restent à portée → l'attaque est rejouée, sans nouvelle fenêtre de réponse.
func test_retreat_on_the_target_replays_the_attack_when_other_creatures_are_in_range() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var other := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	fixture.put_card(second, "palissade_de_roseaux", Board.Line.BACK, 2)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 9), Board.Line.FRONT, 0)
	var missed: Array[CardInstance] = []
	game.events.attack_missed.connect(func(_p: int, a: CardInstance, _t: CardInstance) -> void: missed.append(a))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	assert_true(game.cast_spell(SECOND_PLAYER, retreat, _to_back(target, 0)).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_eq(game.awaited_player(), FIRST_PLAYER)
	# Ni la cible repliée, ni la Palissade, en ligne arrière.
	assert_eq_deep(game.new_attack_targets(FIRST_PLAYER), [other])
	_assert_refused(
		game.choose_new_target(FIRST_PLAYER, target), "Cible hors de portée : elle est à distance 2, la portée est de 1."
	)
	assert_true(game.choose_new_target(FIRST_PLAYER, other).ok)
	assert_eq(other.damage, 3 - 2, "Grenouille Sentinelle : 2 de Défense")
	assert_eq(target.damage, 0)
	assert_true(missed.is_empty())
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "pas de nouvelle fenêtre de réponse")


## GDD, Renoncer : à chaque replay, l'attaquant peut renoncer à attaquer les cibles qui restent.
func test_the_attacker_may_give_up_a_replay() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	# Une Salamandre Gardien sans sa priorité (T39) : Contre-attaque, Défense 3.
	var guardian := MatchFixture.creature(2, 3, 3, 1, "", [CardIds.COUNTER_ATTACK_TRAIT] as Array[String])
	var other := fixture.put(second, guardian, Board.Line.FRONT, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 2), Board.Line.FRONT, 0)
	var missed: Array[CardInstance] = []
	game.events.attack_missed.connect(func(_p: int, a: CardInstance, _t: CardInstance) -> void: missed.append(a))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, _to_back(target, 0))
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_true(game.can_pass(FIRST_PLAYER))
	assert_false(game.can_pass(SECOND_PLAYER))
	_assert_refused(
		game.pass_priority(SECOND_PLAYER), "Il n'y a rien à passer : le moteur n'attend pas votre réponse."
	)
	assert_true(game.pass_priority(FIRST_PLAYER).ok)
	assert_eq_deep(missed, [attacker])
	assert_eq(other.damage, 0, "la créature restée devant n'est pas attaquée")
	assert_eq(attacker.damage, 0, "ni sa riposte")
	assert_true(attacker.tapped, "l'attaquant reste engagé")
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


## GDD, La cible est détruite : l'attaque est rejouée s'il reste d'autres cibles éligibles. Aucune
## réponse du POC ne détruit la cible : la destruction est simulée ici.
func test_a_target_destroyed_by_a_response_replays_the_attack() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var other := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 9), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, attacker, target).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	second.board.remove(target)
	second.discard.append(target)
	game.pass_priority(SECOND_PLAYER)
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_eq_deep(game.new_attack_targets(FIRST_PLAYER), [other])


func test_a_target_destroyed_with_no_other_target_in_range_makes_the_attack_miss() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", Board.Line.BACK, 1)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 9), Board.Line.FRONT, 0)
	var missed: Array[CardInstance] = []
	game.events.attack_missed.connect(func(_p: int, a: CardInstance, _t: CardInstance) -> void: missed.append(a))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	second.board.remove(target)
	second.discard.append(target)
	game.pass_priority(SECOND_PLAYER)
	assert_eq_deep(missed, [attacker])
	assert_true(attacker.tapped, "l'attaquant reste engagé")
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


## Depuis la ligne arrière, une portée de 2 n'atteint que la ligne de front adverse : la cible qui
## recule en sort, l'attaque est rejouée sur une autre créature de front.
func test_a_back_line_attacker_also_replays_when_its_target_retreats() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var other := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	fixture.put_card(second, "palissade_de_roseaux", Board.Line.BACK, 2)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	fixture.put(first, MatchFixture.creature(1, 0, 9), Board.Line.FRONT, 0)
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 9, 2), Board.Line.BACK, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, attacker, target).ok)
	game.cast_spell(SECOND_PLAYER, retreat, _to_back(target, 0))
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_eq_deep(game.new_attack_targets(FIRST_PLAYER), [other])


## GDD, La portée de l'attaquant change : une créature de portée 2 en ligne de front visait la ligne
## arrière adverse ; sa portée baisse pendant l'attaque (aucune réponse du POC ne le fait, simulée
## ici) : replay, pour viser une créature de la ligne de front adverse.
func test_an_attacker_losing_range_replays_its_attack_on_the_line_now_in_reach() -> void:
	var front := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.BACK, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 9, 2), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, attacker, target).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	var shorter := StatModifier.new()
	shorter.attack_range = -1
	shorter.last_turn = 99
	attacker.modifiers.append(shorter)
	game.pass_priority(SECOND_PLAYER)
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_eq_deep(game.new_attack_targets(FIRST_PLAYER), [front])
	assert_eq(target.damage, 0)


## GDD, Cible qui change pendant une attaque : le replay compte toutes les cibles éligibles, créatures
## ou artéfacts. La cible se rapproche ; en ligne arrière, il ne reste que la Palissade.
func test_a_replay_may_target_an_artifact_left_alone_in_reach() -> void:
	fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.BACK, 0)
	var palisade := fixture.put_card(second, "palissade_de_roseaux", Board.Line.BACK, 2)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 9, 2), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, attacker, target).ok)
	var forward := EffectTargets.moving(target, BoardPlace.new(Board.Line.FRONT, 1))
	assert_true(game.cast_spell(SECOND_PLAYER, retreat, forward).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_eq_deep(game.new_attack_targets(FIRST_PLAYER), [palisade])
	assert_true(game.choose_new_target(FIRST_PLAYER, palisade).ok)
	assert_eq(palisade.damage, 3 - 2, "Palissade de Roseaux : 2 de Défense")


## Depuis la ligne arrière, une portée tombée à 1 n'atteint plus rien : l'attaque est ratée.
func test_an_attacker_losing_range_with_nothing_left_in_reach_misses() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	fixture.put(first, MatchFixture.creature(0, 0, 9), Board.Line.FRONT, 0)
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 9, 2), Board.Line.BACK, 0)
	var missed: Array[CardInstance] = []
	game.events.attack_missed.connect(func(_p: int, a: CardInstance, _t: CardInstance) -> void: missed.append(a))
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, attacker, target).ok)
	var shorter := StatModifier.new()
	shorter.attack_range = -1
	shorter.last_turn = 99
	attacker.modifiers.append(shorter)
	game.pass_priority(SECOND_PLAYER)
	assert_eq_deep(missed, [attacker])
	assert_eq(target.damage, 0)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


## Portée exacte : une cible qui se rapproche peut aussi sortir de portée. La créature de portée 2 en
## ligne de front visait la ligne arrière ; la cible repliée en ligne de front n'est plus à distance 2.
func test_a_target_moving_closer_can_leave_the_range_too() -> void:
	fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.BACK, 0)
	var other := fixture.put_card(second, "grenouille_sentinelle", Board.Line.BACK, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 9, 2), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, attacker, target).ok)
	var forward := EffectTargets.moving(target, BoardPlace.new(Board.Line.FRONT, 1))
	assert_true(game.cast_spell(SECOND_PLAYER, retreat, forward).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_eq_deep(game.new_attack_targets(FIRST_PLAYER), [other])


## L'exemple du GDD : la cible était la dernière créature de front. L'attaque est ratée, puis la ligne
## arrière avance, la créature repliée comprise.
func test_after_a_missed_attack_an_empty_front_line_advances() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(5, 0, 5), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, _to_back(target, 2))
	assert_eq(target.damage, 0)
	assert_eq(second.board.entity_at(Board.Line.FRONT, 2), target)


## Critère T05a : une réponse amène une créature sur la ligne visée → l'attaquant choisit à nouveau.
func test_a_response_that_brings_a_creature_on_the_targeted_line_replays_the_attack() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var newcomer := fixture.put_card(second, "salamandre_gardienne", Board.Line.BACK, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(7, 0, 9), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(newcomer, BoardPlace.new(Board.Line.FRONT, 1)))
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_eq(game.awaited_player(), FIRST_PLAYER)
	assert_eq(target.damage, 0, "pas encore de dégâts : l'attaquant choisit sa cible")
	_assert_refused(game.choose_new_target(SECOND_PLAYER, target), "Ce n'est pas votre attaque.")
	_assert_refused(game.end_phase(FIRST_PLAYER), "Choisissez d'abord la nouvelle cible de l'attaque.")
	assert_true(game.choose_new_target(FIRST_PLAYER, newcomer).ok)
	assert_eq(newcomer.damage, 7 - (3 + 2), "Salamandre : 3 de Défense, +2 du Repli")
	assert_eq(attacker.damage, 2, "la Salamandre Gardien riposte (Contre-attaque)")
	assert_eq(target.damage, 0)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_a_replay_target_must_be_in_range() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var newcomer := fixture.put_card(second, "grenouille_sentinelle", Board.Line.BACK, 1)
	var behind := fixture.put_card(second, "grenouille_sentinelle", Board.Line.BACK, 2)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(5, 0, 9), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(newcomer, BoardPlace.new(Board.Line.FRONT, 1)))
	_assert_refused(
		game.choose_new_target(FIRST_PLAYER, behind), "Cible hors de portée : elle est à distance 2, la portée est de 1."
	)
	assert_true(game.choose_new_target(FIRST_PLAYER, target).ok, "elle peut garder sa cible")
	assert_false(second.board.contains(target))


func test_no_new_target_is_awaited_without_a_replay() -> void:
	_assert_refused(game.choose_new_target(FIRST_PLAYER, null), "Aucune attaque n'attend de nouvelle cible.")


# --- Après une action adverse -------------------------------------------------------------------


## Un sort rapide sans fenêtre précisée se joue n'importe quand : l'adversaire a la main juste après
## chaque action du joueur actif, ici une invocation.
func test_after_a_summon_the_opponent_may_cast_a_fast_spell() -> void:
	var frog := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	assert_true(game.summon(FIRST_PLAYER, fixture.to_hand(first, "grenouille_sentinelle"), Board.Line.FRONT, 0).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), SECOND_PLAYER)
	_assert_refused(game.end_phase(FIRST_PLAYER), "L'adversaire peut répondre : attendez sa décision.")
	assert_true(game.cast_spell(SECOND_PLAYER, retreat, _to_back(frog, 0)).ok)
	assert_eq(second.board.entity_at(Board.Line.BACK, 0), frog)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_passing_after_an_action_gives_the_hand_back_to_the_active_player() -> void:
	fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	game.summon(FIRST_PLAYER, fixture.to_hand(first, "grenouille_sentinelle"), Board.Line.FRONT, 0)
	assert_true(game.pass_priority(SECOND_PLAYER).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)
	assert_true(game.end_phase(FIRST_PLAYER).ok)


func test_after_a_line_change_the_opponent_may_cast_a_fast_spell() -> void:
	fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var mine := fixture.put(first, MatchFixture.creature(1, 0, 5), Board.Line.FRONT, 0)
	fixture.put(first, MatchFixture.creature(1, 0, 5), Board.Line.FRONT, 1)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.change_line(FIRST_PLAYER, mine, 0).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), SECOND_PLAYER)


## Le sort lancé après une action adverse n'est pas une réponse : le joueur actif peut y répondre.
## Puis son lanceur garde la main pour en lancer un autre.
func test_a_fast_spell_cast_after_an_action_can_be_answered_then_its_caster_keeps_the_hand() -> void:
	var frog := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var other_frog := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var mist := fixture.fast_spell_to_hand(first, "brume_du_marais")
	game.summon(FIRST_PLAYER, fixture.to_hand(first, "grenouille_sentinelle"), Board.Line.FRONT, 0)
	game.cast_spell(SECOND_PLAYER, retreat, _to_back(frog, 0))
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), FIRST_PLAYER, "le joueur actif peut répondre au Repli")
	assert_true(game.cast_spell(FIRST_PLAYER, mist, EffectTargets.on(other_frog)).ok)
	assert_true(other_frog.tapped, "la réponse s'est résolue")
	assert_eq(second.board.entity_at(Board.Line.BACK, 0), frog, "puis le Repli")
	assert_eq(game.awaited_player(), SECOND_PLAYER, "il a un autre Repli : il garde la main")
	game.pass_priority(SECOND_PLAYER)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_during_the_opponent_turn_a_fast_spell_waits_for_the_hand() -> void:
	var target := fixture.put(first, MatchFixture.creature(1, 0, 5), Board.Line.FRONT, 0)
	var mist := fixture.fast_spell_to_hand(second, "brume_du_marais")
	_assert_refused(
		game.cast_spell(SECOND_PLAYER, mist, EffectTargets.on(target)),
		"Pendant le tour adverse, un sort rapide se joue quand vous avez la main : après une action adverse,"
		+ " en réponse, ou pendant la pioche et la fin de tour."
	)


# --- Cas limites ---------------------------------------------------------------------------------


## Aucune carte du POC ne tue l'attaquant en réponse : un Serres Lacérantes rendu rapide pour le test
## le fait ici. L'attaque est ratée.
func test_an_attacker_killed_by_a_response_misses_its_attack() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var fast_claws_data := fixture.spell_copy("serres_lacerantes")
	fast_claws_data.spell_speed = CardData.SpellSpeed.FAST
	var fast_claws := CardInstance.new(fast_claws_data)
	second.hand.append(fast_claws)
	var attacker := fixture.put(first, MatchFixture.creature(5, 0, 2), Board.Line.FRONT, 0)
	var missed: Array[CardInstance] = []
	game.events.attack_missed.connect(func(_p: int, a: CardInstance, _t: CardInstance) -> void: missed.append(a))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	assert_true(game.cast_spell(SECOND_PLAYER, fast_claws, EffectTargets.on(attacker)).ok)
	assert_false(first.board.contains(attacker), "tuée par la réponse")
	assert_eq(target.damage, 0)
	assert_eq_deep(missed, [attacker])
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_a_move_without_a_chosen_place_is_refused() -> void:
	var frog := fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var retreat := fixture.to_hand(first, "repli_dans_le_grand_etang")
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, retreat, EffectTargets.moving(frog, null)), "Choisissez un emplacement."
	)


## Le sort se résout sur la cible annoncée, même si l'appelant change ensuite ses propres cibles.
func test_a_pending_spell_keeps_the_targets_it_was_cast_with() -> void:
	var announced := fixture.put_card(second, "salamandre_gardienne", Board.Line.FRONT, 0)
	var other := fixture.put_card(second, "salamandre_gardienne", Board.Line.FRONT, 1)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	var targets := EffectTargets.on(announced)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), targets)
	targets.creature = other
	game.pass_priority(SECOND_PLAYER)
	assert_eq(announced.damage, 2)
	assert_eq(other.damage, 0)


func test_a_player_who_is_not_awaited_is_told_to_wait() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var newcomer := fixture.put_card(second, "salamandre_gardienne", Board.Line.BACK, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var second_retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(7, 0, 9), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(newcomer, BoardPlace.new(Board.Line.FRONT, 1)))
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	_assert_refused(
		game.cast_spell(SECOND_PLAYER, second_retreat, _to_back(target, 0)), "Attendez la décision de l'adversaire."
	)


func test_valid_targets_is_empty_for_a_card_that_is_not_in_the_hand() -> void:
	fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var retreat := fixture.to_hand(first, "repli_dans_le_grand_etang")
	assert_false(game.valid_targets(FIRST_PLAYER, retreat).is_empty())
	assert_true(game.valid_targets(SECOND_PLAYER, retreat).is_empty(), "pas dans sa main")
	assert_true(game.valid_targets(-1, retreat).is_empty())
	assert_true(game.valid_targets(FIRST_PLAYER, null).is_empty())


# --- Outils ---------------------------------------------------------------------------------------


## Repli dans le Grand-Étang vers cet emplacement de la ligne arrière.
func _to_back(creature: CardInstance, slot: int) -> EffectTargets:
	return EffectTargets.moving(creature, BoardPlace.new(Board.Line.BACK, slot))


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok, "l'action aurait dû être refusée : " + reason)
	assert_eq(result.reason, reason)
