class_name DamageCreatureEffect
extends CardEffect
## Infligez N dégâts à une créature, l'une des vôtres ou une adverse (Serres Lacérantes). Ces dégâts
## ignorent la Défense.

var amount: int


func _init(damage_amount: int) -> void:
	amount = damage_amount


func creature_target() -> CreatureTarget:
	return CreatureTarget.ANY


func resolve(context: EffectContext) -> void:
	context.deal_damage(context.targets.creature, amount)
