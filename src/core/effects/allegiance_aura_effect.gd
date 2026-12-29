class_name AllegianceAuraEffect
extends CardEffect
## Tant que cette créature est en jeu, les autres créatures de son propriétaire qui sont de cette
## allégeance (nom exact) ont un bonus (Glouton, Chef de Bande : vos autres Détrousseurs ont +1/0).
## L'allégeance relie des races différentes : un Rat, une Belette et une Pie en profitent ; un jeton
## ou une créature d'une autre allégeance, non.

var allegiance: String
var attack: int
var defense: int


func _init(allegiance_name: String, bonus_attack: int, bonus_defense: int) -> void:
	allegiance = allegiance_name
	attack = bonus_attack
	defense = bonus_defense


func affects_other_entities() -> bool:
	return true


func continuous_bonus(game: Match, source: CardInstance, entity: CardInstance) -> StatModifier:
	if entity == source or not entity.data.is_creature() or not entity.data.is_of_allegiance(allegiance):
		return null
	if game.owner_index_of(entity) != game.owner_index_of(source):
		return null
	var bonus := StatModifier.new()
	bonus.attack = attack
	bonus.defense = defense
	return bonus
