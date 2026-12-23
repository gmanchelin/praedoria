extends GutTest
## Match : capacités « Engager : » des créatures et des artéfacts (T05b).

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


## L'adversaire a un sort rapide jouable : il ne peut pas répondre à la capacité, qui se résout
## aussitôt ; il a la main seulement après, comme après toute action.
func test_an_ability_resolves_at_once_then_the_opponent_gets_the_hand() -> void:
	var altar := fixture.put_card(first, "autel_des_serres_lacerantes", Board.Line.BACK, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", Board.Line.FRONT, 0)
	fixture.fast_spell_to_hand(second, "brume_du_marais")
	var order: Array[String] = []
	game.events.entity_tapped.connect(func(_p: int, _e: CardInstance) -> void: order.append("engagée"))
	game.events.ability_activated.connect(
		func(_p: int, _s: CardInstance, _t: EffectTargets) -> void: order.append("activée")
	)
	game.events.entity_stats_changed.connect(func(_p: int, _e: CardInstance) -> void: order.append("bonus"))
	game.events.decision_required.connect(
		func(player_index: int, _d: MatchState.Decision) -> void: order.append("main à %d" % player_index)
	)
	assert_true(game.activate(FIRST_PLAYER, altar, EffectTargets.on(bird)).ok)
	assert_eq_deep(order, ["engagée", "activée", "bonus", "main à %d" % SECOND_PLAYER])
	assert_true(altar.tapped)
	assert_eq(game.attack_of(bird), 4)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)


func test_an_artifact_ability_can_be_activated_in_the_combat_phase() -> void:
	var altar := fixture.put_card(first, "autel_des_serres_lacerantes", Board.Line.BACK, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.activate(FIRST_PLAYER, altar, EffectTargets.on(bird)).ok)


## GDD, Engagement : sauf si son effet dit explicitement qu'elle se joue en phase de combat, une
## créature n'active sa capacité que pendant la phase principale.
func test_a_creature_ability_cannot_be_activated_in_the_combat_phase() -> void:
	fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var troubadour := fixture.put_card(first, "troubadour_batracien", Board.Line.BACK, 1)
	var hawk := fixture.put_card(second, "buse_chasseresse", Board.Line.FRONT, 1)
	assert_false(game.valid_ability_targets(FIRST_PLAYER, troubadour).is_empty(), "en phase principale")
	game.end_phase(FIRST_PLAYER)
	assert_true(game.valid_ability_targets(FIRST_PLAYER, troubadour).is_empty())
	_assert_refused(
		game.activate(FIRST_PLAYER, troubadour, EffectTargets.on(hawk)),
		"Une créature n'active sa capacité « Engager : » que pendant la phase principale."
	)
	assert_false(troubadour.tapped)
	assert_false(hawk.tapped)
	assert_true(game.attack(FIRST_PLAYER, troubadour, hawk).ok, "il peut encore attaquer")


## Une capacité peut coûter des PV : « Engager et perdre 1 PV : … », le Troubadour avant T39. Aucune
## carte n'en a plus ; le temps du test, le Troubadour reprend son ancienne capacité. Il peut payer son
## dernier PV : il en meurt, et son effet se produit.
func test_an_ability_can_cost_hp_even_the_last_one() -> void:
	var troubadour := fixture.put_card(first, "troubadour_batracien", Board.Line.FRONT, 0)
	var ability := ActivatedAbility.new(TapAndLockEffect.new(), 1)
	var previous: CardEffect = _replace_effect(troubadour.data.id, ability)
	troubadour.damage = game.max_hp_of(troubadour) - 1
	var enemy := fixture.put(second, MatchFixture.creature(1, 0, 5), Board.Line.FRONT, 0)
	var kinds: Array[MatchEvents.DamageKind] = []
	game.events.damage_dealt.connect(
		func(_p: int, _t: CardInstance, _a: int, _s: CardInstance, kind: MatchEvents.DamageKind, dealer: int) -> void:
			kinds.append(kind)
			assert_eq(dealer, FIRST_PLAYER, "il paie son propre coût")
	)
	var causes: Array[MatchEvents.DestructionCause] = []
	game.events.entity_destroyed.connect(
		func(_p: int, _e: CardInstance, cause: MatchEvents.DestructionCause) -> void: causes.append(cause)
	)
	var result: ActionResult = game.activate(FIRST_PLAYER, troubadour, EffectTargets.on(enemy))
	_replace_effect(troubadour.data.id, previous)
	assert_true(result.ok)
	assert_eq_deep(kinds, [MatchEvents.DamageKind.COST])
	assert_true(first.discard.has(troubadour))
	assert_eq_deep(causes, [MatchEvents.DestructionCause.COST])
	assert_true(enemy.tapped)


func test_a_tapped_entity_cannot_activate_its_ability() -> void:
	var altar := fixture.put_card(first, "autel_des_serres_lacerantes", Board.Line.BACK, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", Board.Line.FRONT, 0)
	game.activate(FIRST_PLAYER, altar, EffectTargets.on(bird))
	_assert_refused(
		game.activate(FIRST_PLAYER, altar, EffectTargets.on(bird)),
		"Cette entité est engagée : elle ne peut pas activer sa capacité."
	)


## GDD, Engagement : une créature soigneuse qui soigne ne pourra ni attaquer ni changer de ligne.
func test_a_creature_that_activates_its_ability_cannot_attack_this_turn() -> void:
	var priestess := fixture.put_card(first, "pretresse_de_la_couveuse", Board.Line.FRONT, 0)
	priestess.damage = 1
	var enemy := fixture.put(second, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	assert_true(game.activate(FIRST_PLAYER, priestess, EffectTargets.on(priestess)).ok)
	game.end_phase(FIRST_PLAYER)
	_assert_refused(game.attack(FIRST_PLAYER, priestess, enemy), "Cette créature est engagée.")


func test_only_the_active_player_activates_an_ability() -> void:
	var altar := fixture.put_card(second, "autel_des_serres_lacerantes", Board.Line.BACK, 0)
	var bird := fixture.put_card(second, "buse_chasseresse", Board.Line.FRONT, 0)
	_assert_refused(game.activate(SECOND_PLAYER, altar, EffectTargets.on(bird)), "Ce n'est pas votre tour.")


func test_only_your_own_entity_with_an_ability_can_be_activated() -> void:
	var frog := fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var enemy_altar := fixture.put_card(second, "autel_des_serres_lacerantes", Board.Line.BACK, 0)
	_assert_refused(game.activate(FIRST_PLAYER, frog), "Cette entité n'a pas de capacité « Engager : ».")
	_assert_refused(game.activate(FIRST_PLAYER, enemy_altar), "Cette entité n'est pas sur votre plateau.")


func test_a_refused_ability_taps_nothing() -> void:
	var altar := fixture.put_card(first, "autel_des_serres_lacerantes", Board.Line.BACK, 0)
	var enemy := fixture.put_card(second, "buse_chasseresse", Board.Line.FRONT, 0)
	_assert_refused(game.activate(FIRST_PLAYER, altar, EffectTargets.on(enemy)), "Ciblez l'une de vos créatures.")
	assert_false(altar.tapped)


func test_an_ability_waits_while_the_opponent_may_respond_to_a_spell() -> void:
	var altar := fixture.put_card(first, "autel_des_serres_lacerantes", Board.Line.BACK, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", Board.Line.FRONT, 0)
	var enemy := fixture.put_card(second, "salamandre_gardienne", Board.Line.FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(enemy))
	_assert_refused(
		game.activate(FIRST_PLAYER, altar, EffectTargets.on(bird)), "L'adversaire peut répondre : attendez sa décision."
	)


func test_valid_ability_targets_lists_the_targets_of_an_ability() -> void:
	var altar := fixture.put_card(first, "autel_des_serres_lacerantes", Board.Line.BACK, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", Board.Line.FRONT, 0)
	fixture.put_card(second, "buse_chasseresse", Board.Line.FRONT, 0)
	var targets: Array[EffectTargets] = game.valid_ability_targets(FIRST_PLAYER, altar)
	assert_eq(targets.size(), 1)
	assert_eq(targets[0].creature, bird)
	assert_true(game.valid_ability_targets(FIRST_PLAYER, bird).is_empty(), "la Buse n'a pas de capacité")
	assert_true(game.valid_ability_targets(SECOND_PLAYER, altar).is_empty(), "pas sur son plateau")
	game.activate(FIRST_PLAYER, altar, EffectTargets.on(bird))
	assert_true(game.valid_ability_targets(FIRST_PLAYER, altar).is_empty(), "engagé")


func test_valid_ability_targets_is_empty_during_the_opponent_turn() -> void:
	var altar := fixture.put_card(second, "autel_des_serres_lacerantes", Board.Line.BACK, 0)
	fixture.put_card(second, "buse_chasseresse", Board.Line.FRONT, 0)
	assert_true(game.valid_ability_targets(SECOND_PLAYER, altar).is_empty())


## Un effet de créature ne se lance pas comme un sort : il n'a pas de cible à proposer depuis la main.
func test_valid_targets_is_empty_for_a_creature_in_hand() -> void:
	fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	assert_true(game.valid_targets(FIRST_PLAYER, fixture.to_hand(first, "pie_grieche_ecorcheuse")).is_empty())
	assert_true(game.valid_targets(FIRST_PLAYER, fixture.to_hand(first, "pretresse_de_la_couveuse")).is_empty())


# --- Outils ---------------------------------------------------------------------------------------


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok, "l'action aurait dû être refusée : " + reason)
	assert_eq(result.reason, reason)


## Remplace l'effet de cette carte dans le registre et renvoie l'ancien, pour le remettre.
static func _replace_effect(card_id: String, effect: CardEffect) -> CardEffect:
	var previous: CardEffect = EffectRegistry.effect_of(card_id)
	EffectRegistry._effects[card_id] = effect
	return previous
