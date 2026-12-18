class_name ForbidHealingEffect
extends CardEffect
## Milan dépeceur : « Les créatures blessées par cette créature ne peuvent plus être soignées. »
## Blessée : elle a subi au moins 1 dégât de son attaque ou de sa riposte.


func on_combat_damage_dealt(context: EffectContext, victim: CardInstance) -> void:
	if victim.data.is_creature():
		context.forbid_healing(victim)
