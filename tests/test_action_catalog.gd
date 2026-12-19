extends GutTest
## ActionCatalog : toutes les actions qu'un joueur peut faire maintenant, prêtes à jouer (T08a). L'UI
## les propose ; l'IA (T09) choisira parmi elles. Chacune doit être acceptée par le moteur.

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
## Les graines des parties jouées au hasard, jusqu'au bout, avec les vraies données du POC.
const RANDOM_MATCH_SEEDS: Array[int] = [1, 2, 3, 4, 5]
## Garde-fou d'une partie au hasard : bien plus d'actions qu'il n'en faut pour la finir.
const MAX_RANDOM_ACTIONS: int = 5000

var fixture: MatchFixture
var game: Match
var first: PlayerState
var second: PlayerState


func before_each() -> void:
	_use(MatchFixture.new())


# --- Qui peut agir --------------------------------------------------------------------------------


func test_a_player_the_engine_does_not_await_has_no_action() -> void:
	assert_true(ActionCatalog.legal_actions(game, SECOND_PLAYER).is_empty())
	assert_false(ActionCatalog.legal_actions(game, FIRST_PLAYER).is_empty())


func test_a_match_not_started_offers_no_action() -> void:
	var waiting := MatchFixture.new()
	assert_true(ActionCatalog.legal_actions(waiting.game, FIRST_PLAYER).is_empty())


func test_with_nothing_to_play_only_the_end_of_the_phase_is_offered() -> void:
	first.hand.clear()
	assert_eq_deep(_kinds(ActionCatalog.legal_actions(game, FIRST_PLAYER)), [MatchAction.Kind.END_PHASE])


# --- Phase principale -----------------------------------------------------------------------------


func test_a_creature_in_hand_is_offered_on_each_free_place() -> void:
	first.hand.clear()
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	var summons := _of_kind(ActionCatalog.legal_actions(game, FIRST_PLAYER), MatchAction.Kind.SUMMON)
	assert_eq(summons.size(), 3)
	for summon: MatchAction in summons:
		assert_same(summon.card, falcon)
		assert_eq(summon.place.line, FRONT)
		assert_null(summon.tadpole)


func test_batramorphosis_is_offered_with_each_of_your_tadpoles() -> void:
	first.hand.clear()
	first.resources = 0
	var frog := fixture.to_hand(first, "grenouille_sentinelle")
	var tadpole := fixture.tadpole(first, FRONT, 1)
	fixture.put_card(first, "crecerelle_eclaireuse", FRONT, 0)
	var summons := _of_kind(ActionCatalog.legal_actions(game, FIRST_PLAYER), MatchAction.Kind.SUMMON)
	assert_eq(summons.size(), 5, "à la place du Têtard, sur F2, ou derrière : la Crécerelle reste devant")
	for summon: MatchAction in summons:
		assert_same(summon.card, frog)
		assert_same(summon.tadpole, tadpole, "sans ressources, seule Batramorphose permet de l'invoquer")


func test_the_axolotl_is_offered_from_the_discard() -> void:
	first.hand.clear()
	var axolotl := CardInstance.new(fixture.card("axolotl_regenerant"))
	first.discard.append(axolotl)
	var tadpole := fixture.tadpole(first, FRONT, 0)
	var summons := _of_kind(ActionCatalog.legal_actions(game, FIRST_PLAYER), MatchAction.Kind.SUMMON_FROM_DISCARD)
	assert_eq(summons.size(), 3)
	for summon: MatchAction in summons:
		assert_same(summon.card, axolotl)
		assert_same(summon.tadpole, tadpole)


func test_a_spell_is_offered_once_per_valid_target() -> void:
	first.hand.clear()
	var claws := fixture.to_hand(first, "serres_lacerantes")
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 1)
	var casts := _of_kind(ActionCatalog.legal_actions(game, FIRST_PLAYER), MatchAction.Kind.CAST_SPELL)
	assert_eq(casts.size(), game.valid_targets(FIRST_PLAYER, claws).size())
	assert_eq(casts.size(), 2)
	assert_ne(casts[0].targets.creature, casts[1].targets.creature)


func test_the_owl_moves_an_enemy_creature_on_its_owner_board() -> void:
	first.hand.clear()
	var owl := fixture.put_card(first, "chouette_tacticienne", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 1)
	var abilities := _of_kind(ActionCatalog.legal_actions(game, FIRST_PLAYER), MatchAction.Kind.ACTIVATE)
	assert_false(abilities.is_empty())
	for ability: MatchAction in abilities:
		assert_same(ability.card, owl)
		assert_eq(ability.targets_places_owner, SECOND_PLAYER, "la créature déplacée reste chez son propriétaire")


func test_tokens_go_on_the_board_of_the_player() -> void:
	first.hand.clear()
	fixture.put_card(first, "grappe_d_oeufs_du_grand_etang", BACK, 0)
	var abilities := _of_kind(ActionCatalog.legal_actions(game, FIRST_PLAYER), MatchAction.Kind.ACTIVATE)
	assert_eq(abilities.size(), 3, "le Têtard va sur l'un des emplacements libres du front")
	for ability: MatchAction in abilities:
		assert_eq(ability.targets_places_owner, FIRST_PLAYER)


func test_commander_actions_carry_their_line() -> void:
	_use(MatchFixture.new("", [], true))
	first.hand.clear()
	fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var commanders := _of_kind(ActionCatalog.legal_actions(game, FIRST_PLAYER), MatchAction.Kind.ACTIVATE_COMMANDER)
	assert_eq(commanders.size(), 2, "le Seigneur sur la Buse, le Grand-Duc sur la Grenouille")
	assert_eq(commanders[0].commander_line, FRONT)
	assert_eq(commanders[1].commander_line, BACK)
	assert_true(commanders[1].perform(game).ok)
	assert_true(first.back_commander.tapped)


# --- Phase de combat ------------------------------------------------------------------------------


func test_the_combat_phase_offers_attacks_line_changes_and_its_end() -> void:
	_use(MatchFixture.new("", [], true))
	first.hand.clear()
	var hawk := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.put_card(first, "buse_chasseresse", FRONT, 1)
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	var actions := ActionCatalog.legal_actions(game, FIRST_PLAYER)
	assert_eq(_of_kind(actions, MatchAction.Kind.ATTACK).size(), 2)
	assert_eq(_of_kind(actions, MatchAction.Kind.CHANGE_LINE).size(), 2 * 3)
	assert_eq(_of_kind(actions, MatchAction.Kind.SWAP_COMMANDERS).size(), 1)
	assert_eq(_of_kind(actions, MatchAction.Kind.END_PHASE).size(), 1)
	var attack: MatchAction = _of_kind(actions, MatchAction.Kind.ATTACK)[0]
	assert_same(attack.card, hawk)
	assert_same(attack.target, frog)


func test_a_replay_offers_the_new_targets_and_giving_up() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var newcomer := fixture.put_card(second, "grenouille_sentinelle", BACK, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(5, 0, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(newcomer, BoardPlace.new(FRONT, 1)))
	var actions := ActionCatalog.legal_actions(game, FIRST_PLAYER)
	assert_eq_deep(
		_kinds(actions),
		[MatchAction.Kind.CHOOSE_NEW_TARGET, MatchAction.Kind.CHOOSE_NEW_TARGET, MatchAction.Kind.PASS]
	)
	assert_same(actions[0].target, target)
	assert_same(actions[1].target, newcomer)


# --- Décisions ------------------------------------------------------------------------------------


func test_a_response_offers_the_fast_spells_and_passing() -> void:
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	fixture.to_hand(second, "grenouille_sentinelle")
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(frog))
	assert_true(ActionCatalog.legal_actions(game, FIRST_PLAYER).is_empty(), "il attend la réponse")
	var actions := ActionCatalog.legal_actions(game, SECOND_PLAYER)
	var casts := _of_kind(actions, MatchAction.Kind.CAST_SPELL)
	assert_eq(casts.size(), game.valid_targets(SECOND_PLAYER, retreat).size())
	assert_eq(_of_kind(actions, MatchAction.Kind.PASS).size(), 1)
	assert_eq(casts.size() + 1, actions.size(), "ni invocation ni fin de phase pendant une réponse")


func test_a_hand_discard_offers_each_card_of_the_hand() -> void:
	for _card_index: int in 6:
		fixture.to_hand(first, "faucon_pelerin")
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	assert_eq(game.awaited_decision(), MatchState.Decision.HAND_DISCARD)
	var discards := ActionCatalog.legal_actions(game, FIRST_PLAYER)
	assert_eq(discards.size(), first.hand.size())
	for index: int in discards.size():
		assert_eq(discards[index].kind, MatchAction.Kind.DISCARD_FOR_HAND_LIMIT)
		assert_same(discards[index].card, first.hand[index])


## La Litoria, Prêtresse du Grand-Étang, en ligne de front, fait piocher puis défausser.
func test_an_effect_discard_offers_each_card_of_the_hand() -> void:
	_use(MatchFixture.new("", [], true), false)
	second.swap_commanders()
	game.start()
	fixture.end_turn()
	game.activate_commander(SECOND_PLAYER, FRONT)
	assert_eq(game.awaited_decision(), MatchState.Decision.EFFECT_DISCARD)
	var discards := ActionCatalog.legal_actions(game, SECOND_PLAYER)
	assert_eq(discards.size(), second.hand.size())
	assert_eq(discards[0].kind, MatchAction.Kind.DISCARD_FOR_EFFECT)


func test_a_deck_order_offers_every_order_of_the_cards_looked_at() -> void:
	_use(MatchFixture.new("", [], true), false)
	first.swap_commanders()
	game.start()
	game.activate_commander(FIRST_PLAYER, FRONT)
	assert_eq(game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	var orders := ActionCatalog.legal_actions(game, FIRST_PLAYER)
	assert_eq(orders.size(), 6, "3 cartes : 3 × 2 × 1 ordres")
	var seen: Dictionary[String, bool] = {}
	for order: MatchAction in orders:
		assert_eq(order.kind, MatchAction.Kind.PUT_BACK_ON_DECK)
		assert_eq(order.order.size(), 3)
		seen[str(order.order.map(func(card: CardInstance) -> int: return card.get_instance_id()))] = true
	assert_eq(seen.size(), 6, "tous différents")
	assert_true(orders[5].perform(game).ok)


func test_the_terrain_token_offers_its_places_and_passing() -> void:
	_use(MatchFixture.new(CardIds.SWAMP_TERRAIN))
	var token: MatchAction.Kind = MatchAction.Kind.SUMMON_TERRAIN_TOKEN
	assert_eq_deep(
		_kinds(ActionCatalog.legal_actions(game, FIRST_PLAYER)), [token, token, token, MatchAction.Kind.PASS]
	)


# --- Chaque action proposée est acceptée ----------------------------------------------------------


## Critère T08a : l'UI ne propose que des actions légales. Chaque action est jouée sur un match
## identique, rebâti pour elle.
func test_every_action_offered_in_a_busy_main_phase_is_accepted() -> void:
	_assert_each_action_accepted(_busy_board.bind(false))


func test_every_action_offered_in_a_busy_combat_phase_is_accepted() -> void:
	_assert_each_action_accepted(_busy_board.bind(true))


## Des parties entières du POC, jouées au hasard avec les vraies données : à chaque pas, le joueur
## attendu a au moins une action, toutes celles qu'on lui propose sont acceptées, et l'autre n'en a
## aucune.
func test_random_matches_of_the_poc_only_offer_legal_actions() -> void:
	for seed_value: int in RANDOM_MATCH_SEEDS:
		var poc: Match = MatchFactory.new().create_poc(seed_value)
		poc.start()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var steps: int = 0
		while not poc.state.is_over() and steps < MAX_RANDOM_ACTIONS:
			var player_index: int = poc.awaited_player()
			var actions := ActionCatalog.legal_actions(poc, player_index)
			if actions.is_empty():
				fail_test("graine %d : le joueur %d n'a aucune action (décision %d)." % [
					seed_value, player_index, poc.awaited_decision()
				])
				return
			if not ActionCatalog.legal_actions(poc, 1 - player_index).is_empty():
				fail_test("graine %d : le joueur qui n'a pas la main a des actions." % seed_value)
				return
			var action: MatchAction = actions[rng.randi_range(0, actions.size() - 1)]
			var result := action.perform(poc)
			if not result.ok:
				fail_test("graine %d, action %d (%d) refusée : %s" % [seed_value, steps, action.kind, result.reason])
				return
			steps += 1
		assert_true(poc.state.is_over(), "graine %d : la partie se termine" % seed_value)
		assert_true(ActionCatalog.legal_actions(poc, 0).is_empty())
		assert_true(ActionCatalog.legal_actions(poc, 1).is_empty())


# --- Outils ---------------------------------------------------------------------------------------


func _use(match_fixture: MatchFixture, started: bool = true) -> void:
	fixture = match_fixture
	game = fixture.game
	first = fixture.first
	second = fixture.second
	if started:
		game.start()
		first.resources = 10
		second.resources = 10


## Un plateau chargé, avec des cartes de toutes sortes en main, en jeu et en défausse, et les
## commandants. `in_combat` : en phase de combat plutôt qu'en phase principale.
func _busy_board(in_combat: bool) -> MatchFixture:
	var busy := MatchFixture.new("", [], true)
	busy.game.start()
	var player: PlayerState = busy.first
	var opponent: PlayerState = busy.second
	player.resources = 4
	opponent.resources = 10
	for id: String in ["faucon_pelerin", "nid_de_guet", "serres_lacerantes", "curee", "grenouille_sentinelle"]:
		busy.to_hand(player, id)
	busy.fast_spell_to_hand(player, "cri_de_chasse")
	player.discard.append(CardInstance.new(busy.card("axolotl_regenerant")))
	busy.put_card(player, "chouette_tacticienne", FRONT, 0)
	busy.put_card(player, "buse_chasseresse", FRONT, 1)
	busy.tadpole(player, FRONT, 2)
	busy.put_card(player, "grappe_d_oeufs_du_grand_etang", BACK, 0)
	busy.put_card(opponent, "crapaud_a_peau_toxique", FRONT, 0)
	busy.put_card(opponent, "salamandre_gardienne", FRONT, 1)
	busy.put_card(opponent, "grenouille_sentinelle", BACK, 2)
	busy.to_hand(opponent, "repli_dans_le_grand_etang")
	if in_combat:
		busy.game.end_phase(FIRST_PLAYER)
	return busy


func _assert_each_action_accepted(build: Callable) -> void:
	var reference: MatchFixture = build.call()
	var count: int = ActionCatalog.legal_actions(reference.game, FIRST_PLAYER).size()
	assert_gt(count, 10, "un plateau chargé offre bien des actions")
	for index: int in count:
		var copy: MatchFixture = build.call()
		var action: MatchAction = ActionCatalog.legal_actions(copy.game, FIRST_PLAYER)[index]
		var result := action.perform(copy.game)
		assert_true(result.ok, "action %d (%d) : %s" % [index, action.kind, result.reason])


static func _kinds(actions: Array[MatchAction]) -> Array[MatchAction.Kind]:
	var result: Array[MatchAction.Kind] = []
	for action: MatchAction in actions:
		result.append(action.kind)
	return result


static func _of_kind(actions: Array[MatchAction], kind: MatchAction.Kind) -> Array[MatchAction]:
	var result: Array[MatchAction] = []
	result.assign(actions.filter(func(action: MatchAction) -> bool: return action.kind == kind))
	return result
