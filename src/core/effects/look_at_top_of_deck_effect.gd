class_name LookAtTopOfDeckEffect
extends CardEffect
## Regardez les N cartes du dessus de votre deck et remettez-les dans l'ordre de votre choix (Grand-Duc
## stratège, ligne de front). S'il en reste moins, on regarde celles qui restent.

var count: int


func _init(card_count: int) -> void:
	count = card_count


func resolve(context: EffectContext) -> void:
	context.look_at_top_of_deck(count)
