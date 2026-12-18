class_name UntapKillerEffect
extends CardEffect
## L'une de vos créatures qui a tué une créature au combat ce tour se dégage (Seigneur des Serres,
## ligne arrière). Dégagée, elle retrouve ses actions de combat (GDD, Engagement).


func creature_target() -> CreatureTarget:
	return CreatureTarget.OWN


func why_targets_rejected(context: EffectContext) -> String:
	if context.targets.creature.killed_on_turn != context.turn_number():
		return "Cette créature n'a pas tué de créature ce tour."
	return ""


func resolve(context: EffectContext) -> void:
	context.untap(context.targets.creature)
