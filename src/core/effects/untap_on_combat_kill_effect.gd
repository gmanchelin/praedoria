class_name UntapOnCombatKillEffect
extends CardEffect
## Aigle Royal : « Une fois par tour, quand cette créature tue une créature au combat, elle se
## dégage. » Dégagée, elle retrouve ses actions de combat (GDD, Engagement) ; une fois par tour
## seulement, sinon elle pourrait décimer à elle seule toutes les créatures adverses.


@warning_ignore("unused_parameter")
func on_combat_kill(context: EffectContext, victim: CardInstance) -> void:
	if context.source.once_per_turn_used_on_turn == context.turn_number():
		return
	context.source.once_per_turn_used_on_turn = context.turn_number()
	context.untap(context.source)
