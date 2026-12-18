class_name BuffCreatureEffect
extends CardEffect
## Une créature gagne un bonus temporaire, ou un malus : jusqu'à la fin du tour (Cri de chasse, Autel
## des Serres Lacérantes, Nid de guet, Seigneur des Serres ; Grand-Duc stratège, −1 de Défense pour une
## créature adverse), ou jusqu'à la fin du tour adverse (Palissade de roseaux). Par défaut, l'une de
## vos créatures.

enum Duration { THIS_TURN, UNTIL_END_OF_OPPONENT_TURN }

var attack: int
var defense: int
var attack_range: int
var duration: Duration
var target: CreatureTarget


func _init(
	bonus_attack: int, bonus_defense: int, bonus_range: int, bonus_duration: Duration,
	targeted: CreatureTarget = CreatureTarget.OWN
) -> void:
	attack = bonus_attack
	defense = bonus_defense
	attack_range = bonus_range
	duration = bonus_duration
	target = targeted


func creature_target() -> CreatureTarget:
	return target


func resolve(context: EffectContext) -> void:
	var last_turn: int = context.end_of_this_turn()
	if duration == Duration.UNTIL_END_OF_OPPONENT_TURN:
		last_turn = context.end_of_opponent_turn()
	context.boost(context.targets.creature, attack, defense, attack_range, last_turn)
