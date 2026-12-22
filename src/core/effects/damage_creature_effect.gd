class_name DamageCreatureEffect
extends CardEffect
## Infligez N dégâts à une créature : n'importe laquelle, l'une des vôtres comprise (Serres Lacérantes),
## ou seulement une créature adverse (Magicienne Rainette, T38). Ces dégâts ignorent la Défense.

var amount: int
var scope: CreatureTarget


func _init(damage_amount: int, target_scope: CreatureTarget = CreatureTarget.ANY) -> void:
	amount = damage_amount
	scope = target_scope


func creature_target() -> CreatureTarget:
	return scope


func resolve(context: EffectContext) -> void:
	context.deal_damage(context.targets.creature, amount)
