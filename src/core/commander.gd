class_name Commander
extends RefCounted
## Un commandant en jeu : une carte passive, hors du plateau, qui ne peut être ni attaquée ni tuée
## (GDD, Commandants). Son effet dépend de la ligne qu'il commande ; il s'engage pour le produire.

var data: CommanderData
## Engagé : il a produit son effet ce tour. Il se dégage au début du tour de son propriétaire.
var tapped: bool = false


func _init(commander_data: CommanderData) -> void:
	data = commander_data
