class_name HealCreatureEffect
extends CardEffect
## Soignez N PV à l'une de vos créatures (Guérisseuse de la Couveuse, Litoria, Prêtresse du Grand-Étang).
## Une créature qui subit Hémorragie ne peut plus être soignée : elle ne peut pas être ciblée. Une
## créature qui n'a perdu aucun PV non plus (T38) : sans créature blessée, le soin n'est pas proposé.

var amount: int


func _init(heal_amount: int) -> void:
	amount = heal_amount


func creature_target() -> CreatureTarget:
	return CreatureTarget.OWN


func why_targets_rejected(context: EffectContext) -> String:
	if context.targets.creature.hemorrhaging:
		return "Cette créature subit Hémorragie : elle ne peut plus être soignée."
	if context.targets.creature.damage == 0:
		return "Cette créature n'a perdu aucun PV."
	return ""


func resolve(context: EffectContext) -> void:
	context.heal(context.targets.creature, amount)
