class_name DrawOnDeathEffect
extends CardEffect
## Grenouille Sentinelle : « Quand cette créature meurt, piochez une carte. » Quelle que soit la cause
## de sa mort : combat, sort, poison.


func on_death(context: EffectContext) -> void:
	context.draw_card()
