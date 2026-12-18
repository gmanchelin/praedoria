class_name BonusDamageToWoundedEffect
extends CardEffect
## Curée : « Jusqu'à la fin du tour, vos créatures infligent 1 dégât de plus aux créatures déjà
## blessées. » Le bonus vaut pour les dégâts de combat (attaque et riposte), d'une attaque qui fait
## au moins 1 dégât : une attaque inférieure ou égale à la Défense n'en fait aucun (GDD, Combat).
## Deux Curée le même tour se cumulent. Curée est un sort de race Oiseau : « vos créatures » ne désigne
## que vos Oiseaux (décision de Gabriel ; un sort sans race toucherait toutes vos créatures).

var amount: int


func _init(bonus_damage: int) -> void:
	amount = bonus_damage


func resolve(context: EffectContext) -> void:
	context.add_bonus_damage_to_wounded(amount, context.source.data.race)
