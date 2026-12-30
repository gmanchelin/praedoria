class_name ResourceCostEffect
extends CardEffect
## L'effet d'un commandant qui coûte des ressources en plus de l'engagement (« Engager, 1 ressource :
## … », les héros d'une escarmouche ; GDD, Escarmouche : les bandits). Il enveloppe l'effet produit :
## ses cibles et sa résolution sont les siennes, seul le coût s'ajoute. Le coût se paie à l'activation,
## avant l'effet (voir Match.activate_commander).

var effect: CardEffect
var resource_cost: int


func _init(wrapped_effect: CardEffect, cost_in_resources: int) -> void:
	assert(cost_in_resources > 0, "un effet sans coût ne s'enveloppe pas.")
	effect = wrapped_effect
	resource_cost = cost_in_resources


func activation_resource_cost() -> int:
	return resource_cost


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


func wrapped_effect() -> CardEffect:
	return effect


func wrapping(inner: CardEffect) -> CardEffect:
	return ResourceCostEffect.new(inner, resource_cost)
