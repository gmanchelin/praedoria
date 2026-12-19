class_name TerrainBonusEffect
extends CardEffect
## Sur ce terrain, la créature a un bonus (Grand Balbuzard Pêcheur : sur le terrain Marécage, +2/0).

var terrain_id: String
var attack: int
var defense: int


func _init(terrain: String, bonus_attack: int, bonus_defense: int) -> void:
	terrain_id = terrain
	attack = bonus_attack
	defense = bonus_defense


func continuous_bonus(game: Match, source: CardInstance, entity: CardInstance) -> StatModifier:
	if entity != source or game.terrain_id() != terrain_id:
		return null
	var bonus := StatModifier.new()
	bonus.attack = attack
	bonus.defense = defense
	return bonus
