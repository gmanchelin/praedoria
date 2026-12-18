class_name TapAndLockEffect
extends CardEffect
## Engagez une créature adverse : elle ne se dégage pas au début du prochain tour de son propriétaire
## (Brume du marais, Ombre des ailes).


func creature_target() -> CreatureTarget:
	return CreatureTarget.ENEMY


func resolve(context: EffectContext) -> void:
	context.tap_and_lock(context.targets.creature)
