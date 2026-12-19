class_name RegenerationEffect
extends CardEffect
## Axolotl Régénérant : « Fin de votre tour : cette créature récupère 1 PV. Si cette créature est dans
## votre défausse, vous pouvez l'invoquer en détruisant un jeton Têtard. » L'invocation depuis la
## défausse passe par Match.summon_from_discard().

var heal_amount: int


func _init(healed_at_end_of_turn: int) -> void:
	heal_amount = healed_at_end_of_turn


func can_be_summoned_from_discard() -> bool:
	return true


func on_end_of_owner_turn(context: EffectContext) -> void:
	context.heal(context.source, heal_amount)
