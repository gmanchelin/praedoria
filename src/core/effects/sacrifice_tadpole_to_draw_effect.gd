class_name SacrificeTadpoleToDrawEffect
extends CardEffect
## Détruisez l'un de vos jetons Têtard pour piocher une carte (Tritus, Général Batracien, ligne de front).


func creature_target() -> CreatureTarget:
	return CreatureTarget.OWN


func why_targets_rejected(context: EffectContext) -> String:
	var target: CardInstance = context.targets.creature
	if not target.is_token or target.data.id != CardIds.TADPOLE_TOKEN:
		return "Ciblez l'un de vos jetons Têtard."
	return ""


func resolve(context: EffectContext) -> void:
	context.sacrifice(context.targets.creature)
	context.draw_card()
