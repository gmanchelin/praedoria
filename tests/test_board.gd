extends GutTest
## Board : deux lignes de 3 emplacements par joueur.

var board: Board


func before_each() -> void:
	board = Board.new()


func test_a_new_board_has_two_empty_lines_of_three_slots() -> void:
	for line: Board.Line in Board.Line.values():
		assert_eq(board.slots_of(line).size(), RulesConfig.SLOTS_PER_LINE)
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			assert_true(board.is_free(line, slot))
	assert_true(board.entities().is_empty())


func test_valid_slots_go_from_zero_to_two() -> void:
	assert_true(Board.is_valid_slot(0))
	assert_true(Board.is_valid_slot(RulesConfig.SLOTS_PER_LINE - 1))
	assert_false(Board.is_valid_slot(-1))
	assert_false(Board.is_valid_slot(RulesConfig.SLOTS_PER_LINE))


func test_place_and_remove_an_entity() -> void:
	var frog := _entity(CardData.CardType.CREATURE)
	board.place(frog, Board.Line.BACK, 2)
	assert_eq(board.entity_at(Board.Line.BACK, 2), frog)
	assert_true(board.contains(frog))
	board.remove(frog)
	assert_true(board.is_free(Board.Line.BACK, 2))
	assert_false(board.contains(frog))


func test_an_empty_slot_is_not_an_entity_of_the_board() -> void:
	assert_false(board.contains(null))


func test_entities_skip_free_slots_and_list_the_front_line_first() -> void:
	var back_frog := _entity(CardData.CardType.CREATURE)
	var front_frog := _entity(CardData.CardType.CREATURE)
	board.place(back_frog, Board.Line.BACK, 0)
	board.place(front_frog, Board.Line.FRONT, 2)
	assert_eq_deep(board.entities_in(Board.Line.FRONT), [front_frog])
	assert_eq_deep(board.entities(), [front_frog, back_frog])


func test_an_artifact_is_not_a_creature_of_its_line() -> void:
	board.place(_entity(CardData.CardType.ARTIFACT), Board.Line.BACK, 0)
	assert_false(board.has_creature_in(Board.Line.BACK))
	board.place(_entity(CardData.CardType.CREATURE), Board.Line.BACK, 1)
	assert_true(board.has_creature_in(Board.Line.BACK))
	assert_false(board.has_creature_in(Board.Line.FRONT))


func _entity(card_type: CardData.CardType) -> CardInstance:
	var data := CardData.new()
	data.card_type = card_type
	return CardInstance.new(data)
