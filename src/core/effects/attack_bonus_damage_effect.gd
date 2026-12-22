class_name AttackBonusDamageEffect
extends CardEffect
## Curée : « Jusqu'à la fin du tour, quand l'attaque de l'une de vos créatures inflige des dégâts, elle
## en inflige 1 de plus. » Le bonus vaut pour les attaques, pas pour les ripostes, contre une créature
## comme contre un artéfact, et pour les créatures invoquées après le sort. Il s'ajoute à une attaque
## qui fait déjà au moins 1 dégât (GDD, Combat). Deux Curées le même tour se cumulent. Curée est un sort
## de race Oiseau : « vos créatures » ne désigne que vos Oiseaux (GDD, Types de cartes).

var amount: int


func _init(bonus_damage: int) -> void:
	amount = bonus_damage


func resolve(context: EffectContext) -> void:
	context.add_bonus_attack_damage(amount, context.source.data.race)
