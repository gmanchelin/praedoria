class_name KeepOneOnTopImprovement
extends MasteryImprovement
## Œil vif : « Votre Longue-vue regarde 2 cartes : remettez-en une dessus, l'autre dessous. »

var count: int


func _init(card_count: int) -> void:
	count = card_count


func _improve_core(effect: CardEffect) -> CardEffect:
	if effect is not LookAtTopOfDeckEffect:
		return null
	return LookAtTopOfDeckEffect.new(count).keeping_one_on_top()
