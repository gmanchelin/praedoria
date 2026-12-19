extends GutTest
## MatchRng : un mélange reproductible, tiré d'une graine.


func test_same_seed_gives_same_order() -> void:
	assert_eq_deep(_shuffled(_numbers(30), 7), _shuffled(_numbers(30), 7))


func test_different_seeds_give_different_orders() -> void:
	assert_ne(str(_shuffled(_numbers(30), 7)), str(_shuffled(_numbers(30), 8)))


func test_shuffle_keeps_every_item() -> void:
	var shuffled := _shuffled(_numbers(30), 7)
	assert_ne(str(shuffled), str(_numbers(30)), "le tableau doit avoir été mélangé")
	shuffled.sort()
	assert_eq_deep(shuffled, _numbers(30))


func test_shuffle_keeps_the_array_type() -> void:
	var cards: Array[CardInstance] = [CardInstance.new(CardData.new()), CardInstance.new(CardData.new())]
	MatchRng.new(1).shuffle(cards)
	assert_true(cards.is_typed())
	assert_eq(cards.get_typed_script(), CardInstance)


func _shuffled(items: Array[int], seed_value: int) -> Array[int]:
	MatchRng.new(seed_value).shuffle(items)
	return items


func _numbers(count: int) -> Array[int]:
	var numbers: Array[int] = []
	for number: int in count:
		numbers.append(number)
	return numbers
