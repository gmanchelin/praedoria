class_name CardInstance
extends RefCounted
## Un exemplaire d'une carte. Les exemplaires d'une même carte partagent son CardData ;
## l'état propre à chacun (dégâts, engagement…) viendra avec les tickets du match.

var data: CardData


func _init(card_data: CardData) -> void:
	data = card_data
