class_name DiveEffect
extends CardEffect
## Chevalier Faucon Pèlerin, Piqué : « si cette créature a changé de ligne avant d'attaquer ce tour, elle gagne
## +2/0 pour cette attaque. » Le bonus compte pour les dégâts de son attaque, pas pour ceux qu'elle
## subit.

var attack: int


func _init(bonus_attack: int) -> void:
	attack = bonus_attack


func attack_bonus_when_attacking(attacker: CardInstance) -> int:
	return attack if attacker.has_changed_line else 0
