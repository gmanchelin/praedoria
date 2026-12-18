extends GutTest
## CombatRules : distances entre lignes et calcul des dégâts.


func test_distances_between_lines() -> void:
	assert_eq(CombatRules.distance(Board.Line.FRONT, Board.Line.FRONT), 1)
	assert_eq(CombatRules.distance(Board.Line.FRONT, Board.Line.BACK), 2)
	assert_eq(CombatRules.distance(Board.Line.BACK, Board.Line.FRONT), 2)
	assert_eq(CombatRules.distance(Board.Line.BACK, Board.Line.BACK), 3)


func test_range_1_only_reaches_the_enemy_front_line_from_our_front_line() -> void:
	assert_true(CombatRules.is_in_range(Board.Line.FRONT, Board.Line.FRONT, 1))
	assert_false(CombatRules.is_in_range(Board.Line.FRONT, Board.Line.BACK, 1))
	assert_false(CombatRules.is_in_range(Board.Line.BACK, Board.Line.FRONT, 1))


func test_range_2_reaches_one_line_further() -> void:
	assert_true(CombatRules.is_in_range(Board.Line.FRONT, Board.Line.BACK, 2))
	assert_true(CombatRules.is_in_range(Board.Line.BACK, Board.Line.FRONT, 2))
	assert_false(CombatRules.is_in_range(Board.Line.BACK, Board.Line.BACK, 2))


func test_damage_is_attack_minus_defense() -> void:
	assert_eq(CombatRules.damage(3, 2), 1)
	assert_eq(CombatRules.damage(4, 2), 2)


func test_damage_is_never_negative() -> void:
	assert_eq(CombatRules.damage(2, 2), 0)
	assert_eq(CombatRules.damage(1, 4), 0)
