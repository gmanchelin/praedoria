class_name LookAtTopOfDeckEffect
extends CardEffect
## Regardez les N cartes du dessus de votre deck et remettez-les dans l'ordre de votre choix (Grand-Duc
## stratège, ligne de front). S'il en reste moins, on regarde celles qui restent. Avec
## `may_put_under` : « regardez la carte du dessus de votre deck ; vous pouvez la mettre en dessous »
## (le lettré, ligne de front), le joueur la remet dessus ou la met sous son deck. Avec
## `rest_goes_under` : « remettez-en une dessus, l'autre dessous » (Œil vif, voir keeping_one_on_top).

var count: int
var may_put_under: bool
## Le joueur ne remet qu'une carte sur le dessus : les autres vont sous le deck.
var rest_goes_under: bool = false


func _init(card_count: int, can_go_under: bool = false) -> void:
	assert(not can_go_under or card_count == 1, "une seule carte regardée peut aller sous le deck.")
	count = card_count
	may_put_under = can_go_under


## Le même effet, où une seule des cartes regardées revient sur le dessus, au choix du joueur ; les
## autres vont sous le deck : LookAtTopOfDeckEffect.new(2).keeping_one_on_top().
func keeping_one_on_top() -> LookAtTopOfDeckEffect:
	assert(not may_put_under, "la carte gardée reste sur le dessus.")
	rest_goes_under = true
	return self


func resolve(context: EffectContext) -> void:
	context.look_at_top_of_deck(count, may_put_under, rest_goes_under)
