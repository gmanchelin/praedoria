class_name RaceBoostEffect
extends CardEffect
## Vos créatures en jeu de cette race (nom exact) gagnent un bonus jusqu'à votre prochain tour
## (Tritus, Général Batracien, ligne arrière : vos Batraciens en jeu gagnent +1/+2). Seules celles qui sont en
## jeu au moment de l'effet en profitent ; les Têtards, de race Bébé Batracien, n'en sont pas.

var race: String
var attack: int
var defense: int


func _init(race_name: String, bonus_attack: int, bonus_defense: int) -> void:
	race = race_name
	attack = bonus_attack
	defense = bonus_defense


## « Jusqu'à votre prochain tour » : le bonus dure jusqu'à la fin du tour adverse qui suit.
func resolve(context: EffectContext) -> void:
	for entity: CardInstance in context.controller.board.entities():
		if entity.data.is_creature() and entity.data.is_of_race(race):
			context.boost(entity, attack, defense, 0, context.end_of_opponent_turn())
