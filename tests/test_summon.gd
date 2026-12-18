extends GutTest
## Match : invocation, artéfacts et engagement (T03).

## Comme dans le scénario du POC, c'est le second joueur de la liste qui commence.
const FIRST_PLAYER: int = 1
const SECOND_PLAYER: int = 0

var game: Match
var first: PlayerState


func before_each() -> void:
	var setup := MatchSetup.new()
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var filler := _card_data("pioche_%d" % player_index, CardData.CardType.CREATURE, 1)
		filler.copies = RulesConfig.DECK_SIZE
		setup.decks.append(DeckBuilder.build([filler]))
	setup.first_player_index = FIRST_PLAYER
	game = Match.new(setup)
	game.start()
	first = game.state.players[FIRST_PLAYER]
	first.resources = 5


# --- Invocation -----------------------------------------------------------------------------------


func test_summoning_a_creature_pays_its_cost_and_puts_it_on_the_board() -> void:
	var summoned: Array[Array] = []
	game.events.entity_summoned.connect(
		func(player_index: int, entity: CardInstance, line: Board.Line, slot: int) -> void:
			summoned.append([player_index, entity, line, slot])
	)
	var frog := _creature_in_hand(2)
	var result := game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 1)
	assert_true(result.ok, result.reason)
	assert_eq(first.resources, 3)
	assert_false(first.hand.has(frog))
	assert_eq(first.board.entity_at(Board.Line.FRONT, 1), frog)
	assert_false(frog.tapped, "une créature arrive en jeu dégagée")
	var expected: Array[Array] = [[FIRST_PLAYER, frog, Board.Line.FRONT, 1]]
	assert_eq_deep(summoned, expected)


func test_cannot_summon_without_enough_resources() -> void:
	first.resources = 1
	var frog := _creature_in_hand(2)
	_assert_refused(
		game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 0),
		"Pas assez de ressources : cette carte coûte 2, vous en avez 1."
	)
	assert_eq(first.resources, 1)
	assert_true(first.hand.has(frog))
	assert_true(first.board.entities().is_empty())


func test_cannot_summon_on_an_occupied_slot() -> void:
	game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.FRONT, 0)
	var toad := _creature_in_hand(1)
	_assert_refused(game.summon(FIRST_PLAYER, toad, Board.Line.FRONT, 0), "Cet emplacement est occupé.")
	assert_true(first.hand.has(toad))
	assert_eq(first.resources, 4, "seule la première invocation a été payée")


func test_cannot_summon_in_the_back_line_without_a_creature_in_front() -> void:
	_assert_refused(
		game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.BACK, 0),
		"Il faut au moins une créature en ligne de front pour invoquer en ligne arrière."
	)


func test_can_summon_in_the_back_line_with_a_creature_in_front() -> void:
	game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.FRONT, 0)
	var frog := _creature_in_hand(1)
	assert_true(game.summon(FIRST_PLAYER, frog, Board.Line.BACK, 2).ok)
	assert_eq(first.board.entity_at(Board.Line.BACK, 2), frog)


func test_summoning_is_only_possible_in_the_main_phase() -> void:
	game.end_phase(FIRST_PLAYER)
	_assert_refused(
		game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.FRONT, 0),
		"On n'invoque que pendant sa phase principale."
	)


func test_cannot_summon_during_the_opponent_turn() -> void:
	var opponent: PlayerState = game.state.players[SECOND_PLAYER]
	var bird := _card_in_hand(opponent, CardData.CardType.CREATURE, 0)
	_assert_refused(game.summon(SECOND_PLAYER, bird, Board.Line.FRONT, 0), "Ce n'est pas votre tour.")


func test_cannot_summon_a_card_that_is_not_in_hand() -> void:
	var frog := CardInstance.new(_card_data("grenouille", CardData.CardType.CREATURE, 1))
	_assert_refused(
		game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 0), "Cette carte n'est pas dans votre main."
	)


func test_a_spell_cannot_be_summoned() -> void:
	var spell := _card_in_hand(first, CardData.CardType.SPELL, 1)
	_assert_refused(
		game.summon(FIRST_PLAYER, spell, Board.Line.FRONT, 0), "Un sort ne s'invoque pas : il se lance."
	)


func test_cannot_summon_on_a_slot_that_does_not_exist() -> void:
	var frog := _creature_in_hand(1)
	_assert_refused(
		game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, RulesConfig.SLOTS_PER_LINE),
		"Cet emplacement n'existe pas."
	)
	_assert_refused(game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, -1), "Cet emplacement n'existe pas.")


# --- Artéfacts ------------------------------------------------------------------------------------


func test_cannot_put_an_artifact_in_the_front_line() -> void:
	var eggs := _card_in_hand(first, CardData.CardType.ARTIFACT, 1)
	_assert_refused(game.summon(FIRST_PLAYER, eggs, Board.Line.FRONT, 0), "Un artéfact se pose en ligne arrière.")
	assert_true(first.hand.has(eggs))


func test_an_artifact_goes_in_the_back_line() -> void:
	game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.FRONT, 0)
	var eggs := _card_in_hand(first, CardData.CardType.ARTIFACT, 2)
	assert_true(game.summon(FIRST_PLAYER, eggs, Board.Line.BACK, 1).ok)
	assert_eq(first.board.entity_at(Board.Line.BACK, 1), eggs)
	assert_eq(first.resources, 2)


# --- Engagement -----------------------------------------------------------------------------------


func test_tapped_entities_untap_at_the_start_of_their_owner_turn_not_before() -> void:
	var untapped: Array[Array] = []
	game.events.entity_untapped.connect(
		func(player_index: int, entity: CardInstance) -> void: untapped.append([player_index, entity])
	)
	var frog := _creature_in_hand(1)
	game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 0)
	frog.tapped = true  # elle a attaqué (T04)
	_end_turn()
	assert_eq(game.state.active_player_index, SECOND_PLAYER)
	assert_true(frog.tapped, "le tour adverse ne la dégage pas")
	assert_true(untapped.is_empty())
	_end_turn()
	assert_eq(game.state.active_player_index, FIRST_PLAYER)
	assert_false(frog.tapped, "dégagée au début du tour de son propriétaire")
	var expected: Array[Array] = [[FIRST_PLAYER, frog]]
	assert_eq_deep(untapped, expected)


# --- Outils ---------------------------------------------------------------------------------------


func _card_data(id: String, card_type: CardData.CardType, cost: int) -> CardData:
	var data := CardData.new()
	data.id = id
	data.card_type = card_type
	data.cost = cost
	data.copies = 1
	return data


func _card_in_hand(player: PlayerState, card_type: CardData.CardType, cost: int) -> CardInstance:
	var card := CardInstance.new(_card_data("carte_testee", card_type, cost))
	player.hand.append(card)
	return card


func _creature_in_hand(cost: int) -> CardInstance:
	return _card_in_hand(first, CardData.CardType.CREATURE, cost)


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok, "l'action aurait dû être refusée : " + reason)
	assert_eq(result.reason, reason)


func _end_turn() -> void:
	var player_index: int = game.state.active_player_index
	game.end_phase(player_index)
	game.end_phase(player_index)
