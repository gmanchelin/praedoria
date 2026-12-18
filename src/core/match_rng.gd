class_name MatchRng
extends RefCounted
## L'aléatoire d'un match, tiré d'une graine (CLAUDE.md, règle 4) : la même graine donne exactement
## le même match, ce qui rend les tests et les simulations reproductibles.
##
## Tout l'aléatoire du moteur passe par ici. Array.shuffle() est interdit : il utilise le générateur
## global de Godot, qui n'a pas de graine.

var _generator: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_generator.seed = seed_value


## Mélange le tableau sur place (algorithme de Fisher-Yates).
func shuffle(items: Array) -> void:
	for last_index: int in range(items.size() - 1, 0, -1):
		var picked_index: int = _generator.randi_range(0, last_index)
		var picked: Variant = items[picked_index]
		items[picked_index] = items[last_index]
		items[last_index] = picked
