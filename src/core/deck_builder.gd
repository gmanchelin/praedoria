class_name DeckBuilder
extends RefCounted
## Construit un deck : un CardInstance par exemplaire de chaque carte.


static func build(cards: Array[CardData]) -> Array[CardInstance]:
	var deck: Array[CardInstance] = []
	for card: CardData in cards:
		for _copy_index: int in card.copies:
			deck.append(CardInstance.new(card))
	return deck
