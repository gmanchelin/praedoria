class_name MoveCreatureEffect
extends CardEffect
## Changez de ligne une créature : elle va sur l'emplacement libre choisi de son autre ligne, sans
## s'engager. Repli dans le Grand-Étang déplace l'une de vos créatures et lui donne +0/+2 jusqu'à la fin du
## tour.

var side: CreatureTarget
var defense_bonus: int


func _init(target_side: CreatureTarget, bonus_defense: int) -> void:
	side = target_side
	defense_bonus = bonus_defense


func creature_target() -> CreatureTarget:
	return side


func place_target() -> PlaceTarget:
	return PlaceTarget.OTHER_LINE_OF_TARGET


func resolve(context: EffectContext) -> void:
	var creature: CardInstance = context.targets.creature
	context.move(creature, context.targets.places[0])
	if defense_bonus != 0:
		context.boost(creature, 0, defense_bonus, 0, context.end_of_this_turn())
