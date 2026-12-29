class_name HealBonusImprovement
extends MasteryImprovement
## Main douce : « Vos soins rendent 1 PV de plus. »

var amount: int


func _init(bonus_amount: int) -> void:
	amount = bonus_amount


func _improve_core(effect: CardEffect) -> CardEffect:
	var heal: HealCreatureEffect = effect as HealCreatureEffect
	return HealCreatureEffect.new(heal.amount + amount) if heal != null else null
