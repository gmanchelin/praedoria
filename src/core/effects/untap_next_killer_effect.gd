class_name UntapNextKillerEffect
extends CardEffect
## Ce tour, la première de vos créatures de cette race (nom exact) qui tue une créature au combat se
## dégage (Eprex, Seigneur des Serres, ligne arrière : vos créatures Oiseau). Activé en phase principale,
## l'effet agit plus tard, pendant le combat ; dégagée, la créature retrouve ses actions de combat
## (GDD, Engagement). C'est le moteur qui guette cette mort (voir Match._untap_awaited_killer).

var race: String


func _init(race_name: String) -> void:
	race = race_name


func resolve(context: EffectContext) -> void:
	context.untap_next_killer_this_turn(race)
