class_name SimulationReport
extends RefCounted
## Le bilan d'une simulation IA contre IA (T09) : les victoires par allégeance, les matchs nuls avec
## leur graine, pour les rejouer (un nul est un bug à étudier : GDD, Matchs nuls), et les parties qui
## n'ont pas pu aller au bout (action refusée, partie sans fin).

var games: int = 0
## Les allégeances des camps, dans l'ordre des joueurs.
var allegiances: Array[String] = []
var wins: Dictionary[String, int] = {}
var tie_seeds: Array[int] = []
## « graine N : raison », une ligne par partie qui n'a pas pu aller au bout.
var failures: Array[String] = []
## Les tours joués (ceux des deux joueurs) dans les parties terminées.
var total_turns: int = 0


func set_allegiances(names: Array[String]) -> void:
	if not allegiances.is_empty():
		return
	allegiances = names.duplicate()
	for allegiance: String in allegiances:
		wins[allegiance] = 0


func add_victory(allegiance: String, turns: int) -> void:
	games += 1
	wins[allegiance] = wins.get(allegiance, 0) + 1
	total_turns += turns


func add_tie(seed_value: int, turns: int) -> void:
	games += 1
	tie_seeds.append(seed_value)
	total_turns += turns


func add_failure(seed_value: int, reason: String) -> void:
	failures.append("graine %d : %s" % [seed_value, reason])


## La part des parties terminées que cette allégeance a gagnées, entre 0 et 1.
func win_rate(allegiance: String) -> float:
	return float(wins.get(allegiance, 0)) / games if games > 0 else 0.0


func average_turns() -> float:
	return float(total_turns) / games if games > 0 else 0.0


func is_clean() -> bool:
	return tie_seeds.is_empty() and failures.is_empty()


## Le bilan, en français, prêt à afficher.
func summary() -> String:
	var lines: Array[String] = []
	lines.append("Simulation IA contre IA : %d parties terminées." % games)
	for allegiance: String in allegiances:
		lines.append("%s : %d victoires (%s %%)" % [
			allegiance, wins[allegiance], _decimal(win_rate(allegiance) * 100.0)
		])
	var tie_list: Array[String] = []
	for seed_value: int in tie_seeds:
		tie_list.append(str(seed_value))
	if tie_seeds.is_empty():
		lines.append("Matchs nuls : 0")
	else:
		lines.append("Matchs nuls : %d, graines à rejouer : %s" % [tie_seeds.size(), ", ".join(tie_list)])
	lines.append("Durée moyenne : %s tours (ceux des deux joueurs)" % _decimal(average_turns()))
	lines.append("Parties en erreur : %d" % failures.size())
	for failure: String in failures:
		lines.append("  " + failure)
	return "\n".join(lines)


## Un nombre à une décimale, avec la virgule française.
static func _decimal(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")
