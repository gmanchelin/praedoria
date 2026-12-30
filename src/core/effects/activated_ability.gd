class_name ActivatedAbility
extends CardEffect
## Une capacité « Engager : » : la carte s'engage, paie son coût éventuel en PV, puis produit l'effet
## qu'elle enveloppe, aussitôt et sans réponse possible (GDD, Engagement ; Réponses). Voir
## Match.activate().

var effect: CardEffect
var hp_cost: int


func _init(wrapped_effect: CardEffect, cost_in_hp: int = 0) -> void:
	effect = wrapped_effect
	hp_cost = cost_in_hp


func is_activated_ability() -> bool:
	return true


func activation_hp_cost() -> int:
	return hp_cost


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
	return ActivatedAbility.new(inner, hp_cost)
