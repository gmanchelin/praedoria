extends GutTest
## DeckBuilder : un exemplaire par copie de chaque carte.


func test_one_instance_per_copy() -> void:
	var frog := _card("grenouille", 3)
	var toad := _card("crapaud", 1)
	var deck := DeckBuilder.build([frog, toad])
	assert_eq(deck.size(), 4)
	assert_eq(deck.filter(func(instance: CardInstance) -> bool: return instance.data == frog).size(), 3)


func test_copies_are_distinct_instances_sharing_their_card() -> void:
	var frog := _card("grenouille", 2)
	var deck := DeckBuilder.build([frog])
	assert_ne(deck[0], deck[1])
	assert_eq(deck[0].data, deck[1].data)


func _card(id: String, copies: int) -> CardData:
	var card := CardData.new()
	card.id = id
	card.copies = copies
	return card
