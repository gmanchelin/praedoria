extends GutTest
## Match : état du match et déroulement du tour (T02).

## Comme dans le scénario du POC, c'est le second joueur de la liste qui commence : les tests
## vérifient ainsi que rien ne suppose que le joueur 0 joue en premier.
const FIRST_PLAYER: int = 1
const SECOND_PLAYER: int = 0
const SEED: int = 42

var game: Match


func before_each() -> void:
	game = _new_match(SEED)


# --- Début du match -------------------------------------------------------------------------------


func test_actions_are_refused_before_the_start() -> void:
	var result := game.end_phase(FIRST_PLAYER)
	assert_false(result.ok)
	assert_eq(result.reason, "Le match n'a pas encore commencé.")


func test_the_match_cannot_start_twice() -> void:
	assert_true(game.start().ok)
	var result := game.start()
	assert_false(result.ok)
	assert_eq(result.reason, "Le match a déjà commencé.")
	assert_eq(_player(FIRST_PLAYER).hand.size(), RulesConfig.STARTING_HAND_SIZE + 1)
	assert_eq(game.state.turn_number, 1)


func test_starting_hand_has_five_cards_and_the_first_player_draws_on_first_turn() -> void:
	game.start()
	assert_eq(_player(FIRST_PLAYER).hand.size(), RulesConfig.STARTING_HAND_SIZE + 1)
	assert_eq(_player(SECOND_PLAYER).hand.size(), RulesConfig.STARTING_HAND_SIZE)
	assert_eq(_player(FIRST_PLAYER).deck.size(), RulesConfig.DECK_SIZE - RulesConfig.STARTING_HAND_SIZE - 1)
	assert_eq(_player(SECOND_PLAYER).deck.size(), RulesConfig.DECK_SIZE - RulesConfig.STARTING_HAND_SIZE)


func test_first_turn_belongs_to_the_first_player_and_waits_in_main_phase() -> void:
	game.start()
	assert_eq(game.state.active_player_index, FIRST_PLAYER)
	assert_eq(game.state.turn_number, 1)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


func test_decks_are_shuffled() -> void:
	game.start()
	var deck_ids := _ids(_player(SECOND_PLAYER).deck)
	var unshuffled_ids := _ids(_numbered_deck(SECOND_PLAYER))
	# Sans mélange, la main aurait pris les dernières cartes et le deck garderait l'ordre d'origine.
	assert_ne(str(deck_ids), str(unshuffled_ids.slice(0, deck_ids.size())))


# --- Phases ---------------------------------------------------------------------------------------


func test_each_phase_change_emits_an_event() -> void:
	var phases: Array[Array] = []
	game.events.phase_changed.connect(
		func(player_index: int, phase: MatchState.Phase) -> void: phases.append([player_index, phase])
	)
	game.start()
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	var expected: Array[Array] = [
		[FIRST_PLAYER, MatchState.Phase.DRAW],
		[FIRST_PLAYER, MatchState.Phase.MAIN],
		[FIRST_PLAYER, MatchState.Phase.COMBAT],
		[FIRST_PLAYER, MatchState.Phase.END],
		[SECOND_PLAYER, MatchState.Phase.DRAW],
		[SECOND_PLAYER, MatchState.Phase.MAIN],
	]
	assert_eq_deep(phases, expected)


func test_ending_the_main_phase_leads_to_combat() -> void:
	game.start()
	assert_true(game.end_phase(FIRST_PLAYER).ok)
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	assert_eq(game.state.active_player_index, FIRST_PLAYER)


func test_ending_the_combat_phase_gives_the_turn_to_the_opponent() -> void:
	var ended_turns: Array[int] = []
	game.events.turn_ended.connect(
		func(player_index: int, _turn_number: int) -> void: ended_turns.append(player_index)
	)
	game.start()
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	assert_eq_deep(ended_turns, [FIRST_PLAYER])
	assert_eq(game.state.active_player_index, SECOND_PLAYER)
	assert_eq(game.state.turn_number, 2)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


func test_only_the_active_player_can_end_a_phase() -> void:
	game.start()
	var result := game.end_phase(SECOND_PLAYER)
	assert_false(result.ok)
	assert_eq(result.reason, "Ce n'est pas votre tour.")
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


# --- Ressources -----------------------------------------------------------------------------------


func test_max_resources_on_turn_n_is_min_of_n_and_ten() -> void:
	game.start()
	for _turn: int in 24:
		var player := game.state.active_player()
		var expected: int = mini(player.turns_started, RulesConfig.MAX_RESOURCES)
		assert_eq(player.max_resources, expected, "tour %d du joueur %d" % [player.turns_started, player.index])
		assert_eq(player.resources, player.max_resources, "ressources rechargées en début de tour")
		_play_turn(game)
	assert_eq(_player(FIRST_PLAYER).max_resources, RulesConfig.MAX_RESOURCES)
	assert_eq(_player(SECOND_PLAYER).max_resources, RulesConfig.MAX_RESOURCES)


func test_unspent_resources_stay_available_during_the_opponent_turn() -> void:
	game.start()
	_play_turns(4)
	var first := _player(FIRST_PLAYER)
	assert_eq(first.max_resources, 3)
	first.resources = 1  # il a dépensé 2 points pendant son tour
	_play_turn(game)
	assert_eq(game.state.active_player_index, SECOND_PLAYER)
	assert_eq(first.resources, 1, "les points non dépensés restent pendant le tour adverse")
	_play_turn(game)
	assert_eq(first.resources, 4, "rechargées au début de son tour")
	assert_eq(first.max_resources, 4)


# --- Pioche et graine -----------------------------------------------------------------------------


func test_same_seed_gives_exactly_the_same_draws() -> void:
	var other_game := _new_match(SEED)
	var draws := _record_draws(game)
	var other_draws := _record_draws(other_game)
	_play_until_over(game)
	_play_until_over(other_game)
	assert_gt(draws.size(), 2 * RulesConfig.DECK_SIZE, "le match doit avoir remélangé des défausses")
	assert_eq_deep(draws, other_draws)


func test_different_seeds_give_different_draws() -> void:
	var other_game := _new_match(SEED + 1)
	var draws := _record_draws(game)
	var other_draws := _record_draws(other_game)
	game.start()
	other_game.start()
	assert_ne(str(draws), str(other_draws))


func test_empty_deck_reshuffles_the_discard_and_the_draw_succeeds() -> void:
	var reshuffled: Array[int] = []
	game.events.deck_reshuffled.connect(func(player_index: int) -> void: reshuffled.append(player_index))
	game.start()
	var second := _player(SECOND_PLAYER)
	second.discard.append_array(second.deck)
	second.deck.clear()
	var discard_size: int = second.discard.size()
	_play_turn(game)
	assert_eq_deep(reshuffled, [SECOND_PLAYER])
	assert_eq(second.hand.size(), RulesConfig.STARTING_HAND_SIZE + 1, "la pioche a réussi")
	assert_eq(second.deck.size(), discard_size - 1)
	assert_true(second.discard.is_empty())


func test_drawing_the_last_card_of_the_deck_reshuffles_the_discard_at_once() -> void:
	var reshuffled: Array[int] = []
	game.events.deck_reshuffled.connect(func(player_index: int) -> void: reshuffled.append(player_index))
	game.start()
	var second := _player(SECOND_PLAYER)
	var last: CardInstance = second.deck.back()
	second.discard.append_array(second.deck.slice(0, second.deck.size() - 1))
	second.deck.assign([last])
	var discard_size: int = second.discard.size()
	_play_turn(game)
	assert_has(second.hand, last)
	assert_eq(second.deck.size(), discard_size, "le deck n'est jamais vide")
	assert_true(second.discard.is_empty())
	assert_eq_deep(reshuffled, [SECOND_PLAYER])


func test_with_an_empty_deck_a_card_put_in_the_discard_becomes_the_new_deck() -> void:
	var fixture := MatchFixture.new()
	fixture.game.start()
	var defender: PlayerState = fixture.second
	defender.deck.clear()
	var victim := fixture.put(defender, MatchFixture.creature(0, 0, 1), Board.Line.FRONT, 0)
	var bird := fixture.put_card(fixture.first, "buse_chasseresse", Board.Line.FRONT, 0)
	fixture.game.end_phase(MatchFixture.FIRST_PLAYER)
	assert_true(fixture.game.attack(MatchFixture.FIRST_PLAYER, bird, victim).ok)
	assert_eq(defender.deck.size(), 1, "le deck n'est jamais vide")
	assert_same(defender.deck[0], victim)
	assert_true(defender.discard.is_empty())


func test_no_draw_and_no_penalty_when_deck_and_discard_are_empty() -> void:
	game.start()
	var second := _player(SECOND_PLAYER)
	second.deck.clear()
	_play_turn(game)
	assert_eq(second.hand.size(), RulesConfig.STARTING_HAND_SIZE)
	assert_eq(game.state.active_player_index, SECOND_PLAYER)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)
	assert_false(game.state.is_over())


# --- Limite de main -------------------------------------------------------------------------------


func test_nine_cards_at_end_of_turn_the_player_discards_one_of_their_choice() -> void:
	var required: Array[int] = []
	game.events.hand_limit_discard_required.connect(
		func(_player_index: int, count: int) -> void: required.append(count)
	)
	game.start()
	_play_turns(6)  # au 4e tour du premier joueur, il a 5 + 4 = 9 cartes
	var first := _player(FIRST_PLAYER)
	assert_eq(first.hand.size(), RulesConfig.MAX_HAND_SIZE + 1)
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	assert_eq_deep(required, [1])
	assert_eq(game.state.phase, MatchState.Phase.END, "le tour attend le choix du joueur")
	assert_eq(game.state.active_player_index, FIRST_PLAYER)

	var chosen: CardInstance = first.hand[3]
	assert_true(game.discard_for_hand_limit(FIRST_PLAYER, chosen).ok)
	assert_eq(first.hand.size(), RulesConfig.MAX_HAND_SIZE)
	assert_false(first.hand.has(chosen))
	assert_true(first.discard.has(chosen))
	assert_eq(game.state.active_player_index, SECOND_PLAYER, "le tour passe une fois la défausse faite")


func test_the_turn_waits_until_the_hand_is_back_to_eight() -> void:
	game.start()
	var first := _player(FIRST_PLAYER)
	_move_cards_from_deck_to_hand(first, 4)  # 6 + 4 = 10 cartes : 2 à défausser
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	game.discard_for_hand_limit(FIRST_PLAYER, first.hand[0])
	assert_eq(game.state.active_player_index, FIRST_PLAYER, "il reste une carte à défausser")
	game.discard_for_hand_limit(FIRST_PLAYER, first.hand[0])
	assert_eq(first.hand.size(), RulesConfig.MAX_HAND_SIZE)
	assert_eq(game.state.active_player_index, SECOND_PLAYER)


func test_the_discard_count_follows_the_hand_while_waiting() -> void:
	game.start()
	var first := _player(FIRST_PLAYER)
	_move_cards_from_deck_to_hand(first, 4)  # 10 cartes : 2 à défausser
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	assert_eq(game.pending_hand_discards(), 2)
	first.hand.pop_back()  # la main perd une carte autrement (un sort rapide, plus tard)
	assert_eq(game.pending_hand_discards(), 1)
	game.discard_for_hand_limit(FIRST_PLAYER, first.hand[0])
	assert_eq(first.hand.size(), RulesConfig.MAX_HAND_SIZE, "on ne défausse jamais sous 8")
	assert_eq(game.state.active_player_index, SECOND_PLAYER)


func test_cannot_end_the_phase_while_a_discard_is_pending() -> void:
	game.start()
	_move_cards_from_deck_to_hand(_player(FIRST_PLAYER), 3)
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	var result := game.end_phase(FIRST_PLAYER)
	assert_false(result.ok)
	assert_eq(result.reason, "Défaussez d'abord jusqu'à n'avoir que 8 cartes en main.")


func test_discarding_a_card_that_is_not_in_hand_is_refused() -> void:
	game.start()
	var first := _player(FIRST_PLAYER)
	_move_cards_from_deck_to_hand(first, 3)
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	var result := game.discard_for_hand_limit(FIRST_PLAYER, first.deck[0])
	assert_false(result.ok)
	assert_eq(result.reason, "Cette carte n'est pas dans votre main.")
	assert_eq(first.hand.size(), RulesConfig.MAX_HAND_SIZE + 1)


func test_discarding_without_a_pending_discard_is_refused() -> void:
	game.start()
	var first := _player(FIRST_PLAYER)
	var result := game.discard_for_hand_limit(FIRST_PLAYER, first.hand[0])
	assert_false(result.ok)
	assert_eq(result.reason, "Vous n'avez aucune carte à défausser.")


func test_the_hand_limit_only_applies_to_the_active_player() -> void:
	game.start()
	var second := _player(SECOND_PLAYER)
	_move_cards_from_deck_to_hand(second, 5)  # 10 cartes, mais ce n'est pas son tour
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	assert_eq(game.state.active_player_index, SECOND_PLAYER)
	assert_eq(second.hand.size(), 11, "il garde ses cartes : sa limite ne compte qu'à la fin de son tour")


# --- Limite de tours ------------------------------------------------------------------------------


func test_the_match_is_a_tie_after_two_hundred_turns() -> void:
	var endings: Array[Array] = []
	game.events.match_ended.connect(
		func(outcome: MatchState.Outcome, winner_index: int) -> void: endings.append([outcome, winner_index])
	)
	_play_until_over(game)
	var expected: Array[Array] = [[MatchState.Outcome.TIE, -1]]
	assert_eq_deep(endings, expected)
	assert_eq(game.state.turn_number, RulesConfig.TURN_LIMIT)
	assert_eq(_player(FIRST_PLAYER).turns_started, RulesConfig.TURN_LIMIT / 2)
	assert_eq(_player(SECOND_PLAYER).turns_started, RulesConfig.TURN_LIMIT / 2)
	var result := game.end_phase(game.state.active_player_index)
	assert_false(result.ok)
	assert_eq(result.reason, "Le match est terminé.")


# --- Outils ---------------------------------------------------------------------------------------


func _new_match(seed_value: int) -> Match:
	var setup := MatchSetup.new()
	for player_index: int in RulesConfig.PLAYER_COUNT:
		setup.decks.append(_numbered_deck(player_index))
	setup.first_player_index = FIRST_PLAYER
	setup.seed_value = seed_value
	return Match.new(setup)


## Le deck d'un joueur, dans l'ordre d'origine : des cartes toutes différentes (« j0_01 », « j0_02 »…
## pour le joueur 0), pour suivre chaque pioche.
func _numbered_deck(player_index: int) -> Array[CardInstance]:
	var cards: Array[CardData] = []
	for number: int in range(1, RulesConfig.DECK_SIZE + 1):
		var card := CardData.new()
		card.id = "j%d_%02d" % [player_index, number]
		card.copies = 1
		cards.append(card)
	return DeckBuilder.build(cards)


func _player(player_index: int) -> PlayerState:
	return game.state.players[player_index]


func _ids(cards: Array[CardInstance]) -> Array[String]:
	var ids: Array[String] = []
	for card: CardInstance in cards:
		ids.append(card.data.id)
	return ids


## Les pioches des deux joueurs, dans l'ordre, sous la forme « joueur:carte ».
func _record_draws(a_game: Match) -> Array[String]:
	var draws: Array[String] = []
	a_game.events.card_drawn.connect(
		func(player_index: int, card: CardInstance) -> void: draws.append("%d:%s" % [player_index, card.data.id])
	)
	return draws


func _move_cards_from_deck_to_hand(player: PlayerState, count: int) -> void:
	for _card: int in count:
		player.hand.append(player.deck.pop_back())


## Le joueur actif termine son tour sans rien jouer ; s'il doit défausser, il défausse ses
## premières cartes.
func _play_turn(a_game: Match) -> void:
	var player_index: int = a_game.state.active_player_index
	a_game.end_phase(player_index)
	a_game.end_phase(player_index)
	while a_game.pending_hand_discards() > 0:
		a_game.discard_for_hand_limit(player_index, a_game.state.active_player().hand[0])


func _play_turns(count: int) -> void:
	for _turn: int in count:
		_play_turn(game)


func _play_until_over(a_game: Match) -> void:
	a_game.start()
	for _turn: int in RulesConfig.TURN_LIMIT:
		_play_turn(a_game)
	assert_true(a_game.state.is_over(), "le match aurait dû se terminer")
