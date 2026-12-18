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


## GDD, Portée et lignes : la portée est une distance exacte. Une portée de 2 atteint la distance 2,
## pas la distance 1.
func test_range_2_reaches_exactly_the_distance_2() -> void:
	assert_true(CombatRules.is_in_range(Board.Line.FRONT, Board.Line.BACK, 2))
	assert_true(CombatRules.is_in_range(Board.Line.BACK, Board.Line.FRONT, 2))
	assert_false(CombatRules.is_in_range(Board.Line.FRONT, Board.Line.FRONT, 2))
	assert_false(CombatRules.is_in_range(Board.Line.BACK, Board.Line.BACK, 2))


func test_range_3_only_reaches_the_enemy_back_line_from_our_back_line() -> void:
	assert_true(CombatRules.is_in_range(Board.Line.BACK, Board.Line.BACK, 3))
	assert_false(CombatRules.is_in_range(Board.Line.FRONT, Board.Line.BACK, 3))
	assert_false(CombatRules.is_in_range(Board.Line.BACK, Board.Line.FRONT, 3))
	assert_false(CombatRules.is_in_range(Board.Line.FRONT, Board.Line.FRONT, 3))


func test_damage_is_attack_minus_defense() -> void:
	assert_eq(CombatRules.damage(3, 2), 1)
	assert_eq(CombatRules.damage(4, 2), 2)


func test_damage_is_never_negative() -> void:
	assert_eq(CombatRules.damage(2, 2), 0)
	assert_eq(CombatRules.damage(1, 4), 0)
