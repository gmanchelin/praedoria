class_name BuffCreatureEffect
extends CardEffect
## Une créature gagne un bonus temporaire, ou un malus : jusqu'à la fin du tour (Cri de Chasse, Autel
## des Serres Lacérantes, Nid de Guet, Eprex, Seigneur des Serres ; Bubos, Grand-Duc Stratège, −1 de Défense pour une
## créature adverse), ou jusqu'à la fin du tour adverse (Palissade de Roseaux). Par défaut, l'une de
## vos créatures, de toute race ; l'effet peut demander une race (le Eprex, Seigneur des Serres : un Oiseau).

enum Duration { THIS_TURN, UNTIL_END_OF_OPPONENT_TURN }

var attack: int
var defense: int
var attack_range: int
var duration: Duration
var target: CreatureTarget
## La race (nom exact) que doit avoir la créature ciblée, ou "" pour toutes.
var race: String


func _init(
	bonus_attack: int, bonus_defense: int, bonus_range: int, bonus_duration: Duration,
	targeted: CreatureTarget = CreatureTarget.OWN, race_name: String = ""
) -> void:
	attack = bonus_attack
	defense = bonus_defense
	attack_range = bonus_range
	duration = bonus_duration
	target = targeted
	race = race_name


func creature_target() -> CreatureTarget:
	return target


func why_targets_rejected(context: EffectContext) -> String:
	if race != "" and not context.targets.creature.data.is_of_race(race):
		return "Cet effet ne cible qu'une créature de race %s." % race
	return ""


func resolve(context: EffectContext) -> void:
	var last_turn: int = context.end_of_this_turn()
	if duration == Duration.UNTIL_END_OF_OPPONENT_TURN:
		last_turn = context.end_of_opponent_turn()
	context.boost(context.targets.creature, attack, defense, attack_range, last_turn)
