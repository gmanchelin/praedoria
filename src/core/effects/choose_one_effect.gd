class_name ChooseOneEffect
extends CardEffect
## « … ou … » : le joueur choisit l'un des effets, et ses cibles (Tritus, Général Batracien, ligne de front :
## invoquez un jeton Têtard, ou détruisez un jeton Têtard pour piocher une carte). Le choix est
## EffectTargets.mode ; les règles de ciblage sont celles de l'effet choisi (voir TargetRules).

var _modes: Array[CardEffect] = []


func _init(choices: Array[CardEffect]) -> void:
	_modes = choices


func modes() -> Array[CardEffect]:
	return _modes


func resolve(context: EffectContext) -> void:
	_modes[context.targets.mode].resolve(context)
