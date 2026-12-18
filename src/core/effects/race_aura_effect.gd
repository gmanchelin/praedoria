class_name RaceAuraEffect
extends CardEffect
## Tant que cette créature est en jeu, les autres créatures de son propriétaire qui sont de cette race
## (nom exact) ont un bonus (Grande Salamandre ancestrale : vos autres Batraciens ont +0/+1).

var race: String
var attack: int
var defense: int


func _init(race_name: String, bonus_attack: int, bonus_defense: int) -> void:
	race = race_name
	attack = bonus_attack
	defense = bonus_defense


func affects_other_entities() -> bool:
	return true


func continuous_bonus(game: Match, source: CardInstance, entity: CardInstance) -> StatModifier:
	if entity == source or not entity.data.is_creature() or not entity.data.is_of_race(race):
		return null
	if game.owner_index_of(entity) != game.owner_index_of(source):
		return null
	var bonus := StatModifier.new()
	bonus.attack = attack
	bonus.defense = defense
	return bonus
