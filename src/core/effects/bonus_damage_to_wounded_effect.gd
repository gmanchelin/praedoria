class_name BonusDamageToWoundedEffect
extends CardEffect
## Buse Chasseresse : « Cette créature inflige 1 dégât de plus aux créatures déjà blessées. » Le bonus
## vaut pour ses dégâts de combat (attaque et riposte), d'un coup qui fait déjà au moins 1 dégât : un
## coup inférieur ou égal à la Défense n'en fait aucun (GDD, Combat). Il se cumule avec Curée.

var amount: int


func _init(bonus_damage: int) -> void:
	amount = bonus_damage


func bonus_damage_to_wounded() -> int:
	return amount
