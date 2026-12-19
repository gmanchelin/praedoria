extends GutTest
## Match : lancer un sort, sort normal et sort rapide, fenêtres de pioche et de fin de tour (T05a).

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


# --- Lancer un sort -------------------------------------------------------------------------------


func test_a_spell_pays_its_cost_resolves_then_goes_to_the_discard() -> void:
	game.start()
	first.resources = 5
	var enemy := fixture.put(second, MatchFixture.creature(0, 9, 5), Board.Line.FRONT, 0)
	var claws := fixture.to_hand(first, "serres_lacerantes")
	var order: Array[String] = []
	game.events.spell_cast.connect(func(_p: int, _c: CardInstance, _t: EffectTargets) -> void: order.append("lancé"))
	game.events.damage_dealt.connect(
		func(
			_p: int, _t: CardInstance, amount: int, source: CardInstance, kind: MatchEvents.DamageKind,
			dealer: int
		) -> void:
			assert_eq(source, claws)
			assert_eq(kind, MatchEvents.DamageKind.EFFECT)
			assert_eq(dealer, FIRST_PLAYER, "les dégâts viennent du lanceur")
			order.append("%d dégâts" % amount)
	)
	game.events.spell_resolved.connect(func(_p: int, _c: CardInstance) -> void: order.append("résolu"))
	var result := game.cast_spell(FIRST_PLAYER, claws, EffectTargets.on(enemy))
	assert_true(result.ok, result.reason)
	assert_eq_deep(order, ["lancé", "2 dégâts", "résolu"])
	assert_eq(enemy.damage, 2, "les dégâts d'un sort ignorent la Défense")
	assert_eq(first.resources, 2)
	assert_false(first.hand.has(claws))
	assert_true(first.discard.has(claws))
	assert_eq(game.state.resolution_zone.size(), 0)


func test_a_spell_that_kills_destroys_with_the_effect_cause() -> void:
	game.start()
	first.resources = 5
	var enemy := fixture.put(second, MatchFixture.creature(0, 0, 2), Board.Line.FRONT, 0)
	var causes: Array[MatchEvents.DestructionCause] = []
	game.events.entity_destroyed.connect(
		func(_p: int, _e: CardInstance, cause: MatchEvents.DestructionCause) -> void: causes.append(cause)
	)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(enemy))
	assert_false(second.board.contains(enemy))
	assert_eq_deep(causes, [MatchEvents.DestructionCause.EFFECT])


func test_a_spell_can_target_one_of_your_own_creatures() -> void:
	game.start()
	first.resources = 5
	var mine := fixture.put(first, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	assert_true(game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(mine)).ok)
	assert_eq(mine.damage, 2)


func test_a_spell_needs_enough_resources() -> void:
	game.start()
	first.resources = 2
	var enemy := fixture.put(second, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(enemy)),
		"Pas assez de ressources : ce sort coûte 3, vous en avez 2."
	)


func test_a_spell_needs_a_valid_target() -> void:
	game.start()
	first.resources = 5
	var claws := fixture.to_hand(first, "serres_lacerantes")
	_assert_refused(game.cast_spell(FIRST_PLAYER, claws), "Choisissez une créature à cibler.")
	var wall := fixture.put(second, MatchFixture.artifact(0, 3), Board.Line.BACK, 0)
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, claws, EffectTargets.on(wall)), "Ciblez une créature, pas un artéfact."
	)
	assert_eq(first.resources, 5, "un sort refusé ne coûte rien")
	assert_true(first.hand.has(claws))


func test_only_a_spell_from_the_hand_can_be_cast() -> void:
	game.start()
	first.resources = 5
	var claws := CardInstance.new(fixture.card("serres_lacerantes"))
	_assert_refused(game.cast_spell(FIRST_PLAYER, claws), "Cette carte n'est pas dans votre main.")
	var frog := fixture.to_hand(first, "grenouille_sentinelle")
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, frog), "Seul un sort se lance : une créature ou un artéfact s'invoque."
	)


# --- Critère T05a : un sort normal ne se joue que pendant la phase principale de son lanceur ----


func test_a_normal_spell_cannot_be_cast_in_the_combat_phase() -> void:
	game.start()
	first.resources = 5
	var enemy := fixture.put(second, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(enemy)),
		"Un sort normal ne se lance que pendant votre phase principale."
	)


func test_a_normal_spell_cannot_be_cast_during_the_opponent_turn() -> void:
	fixture.put(first, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	fixture.fast_spell_to_hand(second, "brume_du_marais")  # pour que la fin de tour lui laisse la main
	var claws := fixture.to_hand(second, "serres_lacerantes")
	second.resources = 10
	game.start()
	fixture.pass_all()
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	assert_eq(game.awaited_decision(), MatchState.Decision.PHASE_WINDOW)
	assert_eq(game.awaited_player(), SECOND_PLAYER)
	_assert_refused(
		game.cast_spell(SECOND_PLAYER, claws, EffectTargets.on(first.board.entity_at(Board.Line.FRONT, 0))),
		"Un sort normal ne se lance que pendant votre phase principale."
	)


# --- Critère T05a : un sort rapide se joue pendant la pioche et pendant la fin de tour ----------


func test_the_opponent_can_cast_a_fast_spell_during_the_draw_phase() -> void:
	var target := fixture.put(first, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	var mist := fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 2
	game.start()
	assert_eq(game.state.phase, MatchState.Phase.DRAW, "la pioche attend : l'adversaire peut jouer")
	assert_eq(game.awaited_decision(), MatchState.Decision.PHASE_WINDOW)
	assert_eq(game.awaited_player(), SECOND_PLAYER)
	var result := game.cast_spell(SECOND_PLAYER, mist, EffectTargets.on(target))
	assert_true(result.ok, result.reason)
	assert_true(target.tapped)
	assert_eq(game.state.phase, MatchState.Phase.MAIN, "personne n'a plus rien à jouer : la phase principale commence")


## Repli dans le Grand-Étang coûte 1 : le premier joueur a 1 ressource à son premier tour.
func test_a_player_can_cast_a_fast_spell_during_his_own_draw_phase() -> void:
	fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var frog := fixture.put_card(first, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var retreat := fixture.to_hand(first, "repli_dans_le_grand_etang")
	game.start()
	assert_eq(game.state.phase, MatchState.Phase.DRAW)
	assert_eq(game.awaited_player(), FIRST_PLAYER, "le joueur actif a la main le premier")
	var result := game.cast_spell(FIRST_PLAYER, retreat, EffectTargets.moving(frog, BoardPlace.new(Board.Line.BACK, 2)))
	assert_true(result.ok, result.reason)
	assert_eq(first.board.entity_at(Board.Line.BACK, 2), frog)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


func test_the_opponent_can_cast_a_fast_spell_during_the_end_phase() -> void:
	var target := fixture.put(first, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	game.start()
	var mist := fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 2
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	assert_eq(game.state.phase, MatchState.Phase.END)
	assert_eq(game.awaited_player(), SECOND_PLAYER)
	assert_true(game.cast_spell(SECOND_PLAYER, mist, EffectTargets.on(target)).ok)
	assert_eq(game.state.active_player_index, SECOND_PLAYER, "plus rien à jouer : le tour passe")


func test_passing_in_a_phase_window_lets_the_turn_go_on() -> void:
	fixture.put(first, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 2
	game.start()
	_assert_refused(game.pass_priority(FIRST_PLAYER), "Il n'y a rien à passer : le moteur n'attend pas votre réponse.")
	assert_true(game.pass_priority(SECOND_PLAYER).ok)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_the_active_player_cannot_play_while_a_phase_window_waits() -> void:
	fixture.put(first, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 2
	game.start()
	_assert_refused(
		game.end_phase(FIRST_PLAYER),
		"Attendez la fin de la phase : les joueurs peuvent encore y jouer des sorts rapides."
	)


func test_a_player_without_a_castable_fast_spell_is_not_waited_for() -> void:
	fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 2
	game.start()
	assert_eq(game.state.phase, MatchState.Phase.MAIN, "Brume du Marais n'a aucune cible : personne n'attend")
	fixture.put(first, MatchFixture.creature(0, 0, 5), Board.Line.FRONT, 0)
	second.resources = 1
	fixture.end_turn()
	assert_eq(game.state.active_player_index, SECOND_PLAYER, "pas assez de ressources : personne n'attend")


## Aucun sort du POC ne porte d'allégeance : un Serres Lacérantes de l'Armée des prédateurs, fabriqué
## pour le test.
func test_a_spell_with_an_allegiance_targets_only_creatures_of_that_allegiance() -> void:
	game.start()
	first.resources = 10
	var frog := fixture.put_card(second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", Board.Line.FRONT, 0)
	var claws_data := fixture.spell_copy("serres_lacerantes")
	claws_data.allegiance = "Armée des prédateurs"
	var claws := CardInstance.new(claws_data)
	first.hand.append(claws)
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, claws, EffectTargets.on(frog)),
		"Ce sort ne cible qu'une créature de l'allégeance Armée des prédateurs."
	)
	assert_true(game.cast_spell(FIRST_PLAYER, claws, EffectTargets.on(bird)).ok)
	assert_eq(bird.damage, 2)


# --- Brume du Marais ------------------------------------------------------------------------------


func test_mist_taps_an_enemy_creature_that_skips_its_next_untap() -> void:
	game.start()
	first.resources = 5
	var enemy := fixture.put(second, MatchFixture.creature(1, 0, 5), Board.Line.FRONT, 0)
	assert_true(game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "brume_du_marais"), EffectTargets.on(enemy)).ok)
	assert_true(enemy.tapped)
	fixture.end_turn()
	assert_true(enemy.tapped, "elle ne se dégage pas au début du prochain tour de son propriétaire")
	fixture.end_turn()
	fixture.end_turn()
	assert_false(enemy.tapped, "elle se dégage au tour suivant de son propriétaire")


func test_mist_announces_that_the_creature_will_skip_its_next_untap() -> void:
	game.start()
	first.resources = 5
	var enemy := fixture.put(second, MatchFixture.creature(1, 0, 5), Board.Line.FRONT, 0)
	var locked: Array[CardInstance] = []
	game.events.entity_untap_skipped_next_turn.connect(
		func(player_index: int, entity: CardInstance) -> void:
			assert_eq(player_index, SECOND_PLAYER)
			locked.append(entity)
	)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "brume_du_marais"), EffectTargets.on(enemy))
	assert_eq_deep(locked, [enemy])


func test_mist_targets_only_an_enemy_creature() -> void:
	game.start()
	first.resources = 5
	var mine := fixture.put(first, MatchFixture.creature(1, 0, 5), Board.Line.FRONT, 0)
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "brume_du_marais"), EffectTargets.on(mine)),
		"Ciblez une créature adverse."
	)


# --- Outils ---------------------------------------------------------------------------------------


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok, "l'action aurait dû être refusée : " + reason)
	assert_eq(result.reason, reason)
