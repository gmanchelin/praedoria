class_name BuffCreatureEffect
extends CardEffect
## L'une de vos créatures gagne un bonus temporaire : jusqu'à la fin du tour (Cri de chasse, Autel des
## Serres Lacérantes, Nid de guet), ou jusqu'à la fin du tour adverse (Palissade de roseaux).

enum Duration { THIS_TURN, UNTIL_END_OF_OPPONENT_TURN }

var attack: int
var defense: int
var attack_range: int
var duration: Duration


func _init(bonus_attack: int, bonus_defense: int, bonus_range: int, bonus_duration: Duration) -> void:
	attack = bonus_attack
	defense = bonus_defense
	attack_range = bonus_range
	duration = bonus_duration


func creature_target() -> CreatureTarget:
	return CreatureTarget.OWN


func resolve(context: EffectContext) -> void:
	var last_turn: int = context.end_of_this_turn()
	if duration == Duration.UNTIL_END_OF_OPPONENT_TURN:
		last_turn = context.end_of_opponent_turn()
	context.boost(context.targets.creature, attack, defense, attack_range, last_turn)
