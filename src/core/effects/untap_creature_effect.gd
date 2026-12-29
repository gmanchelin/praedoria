class_name UntapCreatureEffect
extends CardEffect
## Dégagez l'une de vos créatures engagées (Main Leste) : elle retrouve ses actions de combat, et peut
## de nouveau attaquer ou changer de ligne ; dégagée sur sa ligne de front, elle peut voler (GDD,
## Escarmouche : les bandits). Une créature dégagée n'est pas une cible : le sort ne se gaspille pas.
## Le sort dit quand il se joue (`play_window`).

var play_window: PlayWindow


func _init(window_of_the_card: PlayWindow = PlayWindow.ANY) -> void:
	play_window = window_of_the_card


func window() -> PlayWindow:
	return play_window


func creature_target() -> CreatureTarget:
	return CreatureTarget.OWN


func why_targets_rejected(context: EffectContext) -> String:
	if not context.targets.creature.tapped:
		return "Cette créature n'est pas engagée."
	return ""


func resolve(context: EffectContext) -> void:
	context.untap(context.targets.creature)
