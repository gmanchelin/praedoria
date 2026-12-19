class_name DrawThenDiscardEffect
extends CardEffect
## Piochez des cartes, puis défaussez-en autant, de votre choix : la carte piochée peut en être
## (Litoria, Prêtresse du Grand-Étang, ligne arrière).

var count: int


func _init(card_count: int) -> void:
	count = card_count


func resolve(context: EffectContext) -> void:
	for _draw: int in count:
		context.draw_card()
	context.discard_cards_of_choice(count)
