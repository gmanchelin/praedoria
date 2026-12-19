extends GutTest
## Match : Peau toxique et poison (T05a).

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const TOXIC: Array[String] = [CardIds.TOXIC_SKIN_TRAIT]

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
	game.end_phase(FIRST_PLAYER)  # phase de combat du premier joueur


func test_attacking_a_toxic_skin_creature_poisons_the_attacker_even_without_damage() -> void:
	var poisoned: Array[CardInstance] = []
	game.events.entity_poisoned.connect(func(_p: int, entity: CardInstance) -> void: poisoned.append(entity))
	var toad := fixture.put_card(second, "crapaud_a_peau_toxique", Board.Line.FRONT, 0)
	var attacker := fixture.put(first, MatchFixture.creature(1, 5, 5), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, attacker, toad)
	assert_eq(toad.damage, 0, "1 d'Attaque contre 1 de Défense : aucun dégât")
	assert_true(attacker.poisoned)
	assert_eq_deep(poisoned, [attacker])


func test_a_toxic_skin_creature_poisons_the_creature_it_attacks() -> void:
	var frog := fixture.put(first, MatchFixture.creature(0, 0, 3, 1, "", TOXIC), Board.Line.FRONT, 0)
	var target := fixture.put(second, MatchFixture.creature(0, 0, 3), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, frog, target)
	assert_true(target.poisoned)
	assert_false(frog.poisoned)


func test_an_artifact_is_never_poisoned() -> void:
	var frog := fixture.put(first, MatchFixture.creature(0, 0, 3, 1, "", TOXIC), Board.Line.FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 3), Board.Line.FRONT, 0)
	var wall := fixture.put(second, MatchFixture.artifact(0, 3), Board.Line.BACK, 0)
	frog.data.attack_range = 2
	game.attack(FIRST_PLAYER, frog, wall)
	assert_false(wall.poisoned)


## Critère T05a : 1 dégât à chaque fin de tour, y compris celle de l'adversaire ; il ignore la Défense.
func test_poison_deals_1_damage_at_the_end_of_each_turn_including_the_opponent() -> void:
	var damages: Array[MatchEvents.DamageKind] = []
	game.events.damage_dealt.connect(
		func(_p: int, _t: CardInstance, _a: int, _s: CardInstance, kind: MatchEvents.DamageKind, dealer: int) -> void:
			damages.append(kind)
			assert_eq(dealer, -1, "le poison ne vient d'aucun joueur")
	)
	var victim := fixture.put(second, MatchFixture.creature(0, 9, 9), Board.Line.FRONT, 0)
	victim.poisoned = true
	fixture.end_turn()
	assert_eq(victim.damage, 1, "fin du tour du premier joueur")
	fixture.end_turn()
	assert_eq(victim.damage, 2, "fin du tour de son propriétaire")
	assert_eq_deep(damages, [MatchEvents.DamageKind.POISON, MatchEvents.DamageKind.POISON])


func test_poison_does_not_stack() -> void:
	var first_toad := fixture.put(second, MatchFixture.creature(0, 5, 5, 1, "", TOXIC), Board.Line.FRONT, 0)
	var second_toad := fixture.put(second, MatchFixture.creature(0, 5, 5, 1, "", TOXIC), Board.Line.FRONT, 1)
	var bird := fixture.put(first, MatchFixture.creature(1, 9, 9, 1, "Oiseau"), Board.Line.FRONT, 0)
	game.attack(FIRST_PLAYER, bird, first_toad)
	bird.untap()
	game.attack(FIRST_PLAYER, bird, second_toad)
	fixture.end_turn()
	assert_eq(bird.damage, 1)


func test_a_creature_killed_by_poison_has_the_poison_cause_and_the_back_line_advances() -> void:
	var causes: Array[MatchEvents.DestructionCause] = []
	game.events.entity_destroyed.connect(
		func(_p: int, _e: CardInstance, cause: MatchEvents.DestructionCause) -> void: causes.append(cause)
	)
	var victim := fixture.put(second, MatchFixture.creature(0, 0, 1), Board.Line.FRONT, 0)
	var back := fixture.put(second, MatchFixture.creature(0, 0, 3), Board.Line.BACK, 2)
	victim.poisoned = true
	fixture.end_turn()
	assert_false(second.board.contains(victim))
	assert_eq_deep(causes, [MatchEvents.DestructionCause.POISON])
	assert_eq(second.board.entity_at(Board.Line.FRONT, 2), back)


func test_a_creature_that_leaves_play_is_no_longer_poisoned() -> void:
	var victim := fixture.put(second, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	victim.poisoned = true
	victim.leave_play()
	assert_false(victim.poisoned)


## Décision de Gabriel : le poison frappe en tout premier à la fin du tour, avant la fenêtre de sorts
## rapides et les effets « Fin de votre tour ».
func test_poison_strikes_first_at_the_end_of_the_turn() -> void:
	var sick := fixture.put(first, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	sick.poisoned = true
	fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 10
	var order: Array[String] = []
	game.events.damage_dealt.connect(
		func(_p: int, _t: CardInstance, _a: int, _s: CardInstance, _k: MatchEvents.DamageKind, _dealer: int) -> void:
			order.append("poison")
	)
	game.events.decision_required.connect(
		func(_p: int, decision: MatchState.Decision) -> void: order.append("fenêtre %d" % decision)
	)
	game.end_phase(FIRST_PLAYER)
	assert_eq_deep(order, ["poison", "fenêtre %d" % MatchState.Decision.PHASE_WINDOW])
