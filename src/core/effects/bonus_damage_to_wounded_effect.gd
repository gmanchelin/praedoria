class_name BonusDamageToWoundedEffect
extends CardEffect
## Curée : « Jusqu'à la fin du tour, vos créatures infligent 1 dégât de plus aux créatures déjà
## blessées. » Le bonus vaut pour les dégâts de combat (attaque et riposte) et s'ajoute même à une
## attaque qui n'en ferait aucun. Deux Curée le même tour se cumulent.

var amount: int


func _init(bonus_damage: int) -> void:
	amount = bonus_damage


func resolve(context: EffectContext) -> void:
	context.add_bonus_damage_to_wounded(amount)
