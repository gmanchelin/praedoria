class_name MasteryImprovement
extends RefCounted
## Ce qu'une maîtrise d'amélioration fait à l'effet d'un équipement (GDD, L'équipement et les
## maîtrises) : elle le renforce, sans en augmenter le coût. Chaque sous-classe ne dit que comment elle
## renforce l'effet lui-même ; son coût (ResourceCostEffect) reste autour, inchangé. Retrouvée par l'id
## de la maîtrise (EffectRegistry.improvement_of). Quels équipements une maîtrise améliore : c'est une
## donnée (MasteryData.improved_equipment_ids).


## L'effet renforcé, ou `effect` tel quel si cette amélioration ne s'y applique pas.
func improve(effect: CardEffect) -> CardEffect:
	if effect == null:
		return null
	var inner: CardEffect = effect.wrapped_effect()
	if inner == null:
		var improved: CardEffect = _improve_core(effect)
		return improved if improved != null else effect
	var improved_inner: CardEffect = improve(inner)
	return effect if improved_inner == inner else effect.wrapping(improved_inner)


## L'effet lui-même, renforcé ; null si l'amélioration ne s'y applique pas.
@warning_ignore("unused_parameter")
func _improve_core(effect: CardEffect) -> CardEffect:
	return null
