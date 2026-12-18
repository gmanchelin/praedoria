class_name CombatRules
extends RefCounted
## Les calculs du combat, sans état (GDD, Combat ; Portée et lignes).


## Distance entre la ligne de l'attaquant et la ligne visée : de front à front 1, de front à arrière 2,
## d'arrière à front 2, d'arrière à arrière 3. Chaque ligne arrière éloigne d'un cran ; une ligne vide
## ne raccourcit pas la distance.
static func distance(attacker_line: Board.Line, target_line: Board.Line) -> int:
	var lines_between: int = 1
	if attacker_line == Board.Line.BACK:
		lines_between += 1
	if target_line == Board.Line.BACK:
		lines_between += 1
	return lines_between


## Une créature n'atteint que la ligne adverse dont la distance est exactement sa portée : une portée
## de 2 atteint la distance 2, pas la distance 1 (GDD, Portée et lignes).
static func is_in_range(attacker_line: Board.Line, target_line: Board.Line, attack_range: int) -> bool:
	return distance(attacker_line, target_line) == attack_range


## Dégâts infligés = Attaque de l'attaquant − Défense du défenseur ; jamais négatifs.
static func damage(attack: int, defense: int) -> int:
	return maxi(attack - defense, 0)
