class_name DrawOnCombatKillEffect
extends CardEffect
## Pie-grièche écorcheuse : « Quand cette créature tue une créature au combat, piochez une carte. »


@warning_ignore("unused_parameter")
func on_combat_kill(context: EffectContext, victim: CardInstance) -> void:
	context.draw_card()
