class_name FollowUpEffect
extends CardEffect
## Un effet, puis une suite sur les mêmes cibles (Garde haute : « la créature que renforce votre épée
## gagne aussi +0/+1 jusqu'à votre prochain tour »). Les cibles, les choix et le coût sont ceux du
## premier effet : la suite ne demande rien de plus et ne coûte rien.

var effect: CardEffect
var follow_up: CardEffect


func _init(first_effect: CardEffect, then_effect: CardEffect) -> void:
	effect = first_effect
	follow_up = then_effect


func activation_resource_cost() -> int:
	return effect.activation_resource_cost()


func creature_target() -> CreatureTarget:
	return effect.creature_target()


func place_target() -> PlaceTarget:
	return effect.place_target()


func place_count() -> int:
	return effect.place_count()


func modes() -> Array[CardEffect]:
	return effect.modes()


func why_targets_rejected(context: EffectContext) -> String:
	return effect.why_targets_rejected(context)


func resolve(context: EffectContext) -> void:
	effect.resolve(context)
	follow_up.resolve(context)


func wrapped_effect() -> CardEffect:
	return effect


func wrapping(inner: CardEffect) -> CardEffect:
	return FollowUpEffect.new(inner, follow_up)
