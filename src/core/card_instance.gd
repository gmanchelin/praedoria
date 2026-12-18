class_name CardInstance
extends RefCounted
## Un exemplaire d'une carte. Les exemplaires d'une même carte partagent son CardData ; chacun a son
## propre état en jeu.

var data: CardData
## Un jeton est créé par un effet, hors deck. Détruit, il disparaît : il ne va pas en défausse.
var is_token: bool = false
## Engagée (tap) : la carte a attaqué, changé de ligne ou produit un effet « Engager : ». Elle se
## dégage au début du tour de son propriétaire.
var tapped: bool = false


func _init(card_data: CardData) -> void:
	data = card_data
