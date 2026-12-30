class_name ExtraBuffImprovement
extends MasteryImprovement
## Garde haute : « La créature que renforce votre épée gagne aussi +0/+1 jusqu'à votre prochain tour. »
## La créature renforcée reçoit, en plus, un second bonus.

var attack: int
var defense: int
var duration: BuffCreatureEffect.Duration


func _init(bonus_attack: int, bonus_defense: int, bonus_duration: BuffCreatureEffect.Duration) -> void:
	attack = bonus_attack
	defense = bonus_defense
	duration = bonus_duration


func _improve_core(effect: CardEffect) -> CardEffect:
	if effect is not BuffCreatureEffect:
		return null
	return FollowUpEffect.new(effect, BuffCreatureEffect.new(attack, defense, 0, duration))
