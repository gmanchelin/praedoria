class_name SimulationReport
extends RefCounted
## Le bilan d'une simulation IA contre IA (T09) : les victoires par allégeance, les matchs nuls avec
## leur graine, pour les rejouer (un nul est un bug à étudier : GDD, Matchs nuls), et les parties qui
## n'ont pas pu aller au bout (action refusée, partie sans fin).

## Le terrain des parties jouées, si on le sait.
const NO_TERRAIN: String = "aucun"

var games: int = 0
## Le nom du terrain des parties (NO_TERRAIN sans terrain), vide si on ne le sait pas.
var terrain_name: String = ""
## Les allégeances des camps, dans l'ordre des joueurs.
var allegiances: Array[String] = []
var wins: Dictionary[String, int] = {}
var tie_seeds: Array[int] = []
## « graine N : raison », une ligne par partie qui n'a pas pu aller au bout.
var failures: Array[String] = []
## Les tours joués (ceux des deux joueurs) dans les parties terminées.
var total_turns: int = 0
## Par allégeance : la somme de ses compteurs d'objectif à la fin des parties qu'elle a perdues, le
## nombre de ces parties, et son seuil. Son compteur moyen dans ses défaites dit si elle est passée
## près de la victoire (T11).
var defeat_counter_totals: Dictionary[String, int] = {}
var defeats: Dictionary[String, int] = {}
var thresholds: Dictionary[String, int] = {}
## T34 : la simulation compte aussi, carte par carte, les exemplaires piochés, joués (invoqués ou
## lancés) et les capacités « Engager : » activées, pour voir quelles cartes l'IA joue.
var collects_card_statistics: bool = false
var cards_drawn: Dictionary[String, int] = {}
var cards_played: Dictionary[String, int] = {}
var abilities_activated: Dictionary[String, int] = {}
## Le nom affiché de chaque carte comptée, par id.
var card_names: Dictionary[String, String] = {}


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


## Le compteur d'objectif de cette allégeance à la fin d'une partie qu'elle a perdue.
func add_defeat_counter(allegiance: String, counter: int, threshold: int) -> void:
	defeat_counter_totals[allegiance] = defeat_counter_totals.get(allegiance, 0) + counter
	defeats[allegiance] = defeats.get(allegiance, 0) + 1
	thresholds[allegiance] = threshold


func add_failure(seed_value: int, reason: String) -> void:
	failures.append("graine %d : %s" % [seed_value, reason])


## Un exemplaire de cette carte a été pioché (main de départ comprise).
func add_card_drawn(card: CardData) -> void:
	_count(cards_drawn, card)


## Un exemplaire de cette carte a été joué : invoqué (de la main ou de la défausse) ou lancé.
func add_card_played(card: CardData) -> void:
	_count(cards_played, card)


## La capacité « Engager : » de cette carte a été activée.
func add_ability_activated(card: CardData) -> void:
	_count(abilities_activated, card)


## La part des exemplaires piochés de cette carte qui ont été joués, entre 0 et 1 ; 0 si aucun ne l'a été.
func play_rate(card_id: String) -> float:
	var drawn: int = cards_drawn.get(card_id, 0)
	return float(cards_played.get(card_id, 0)) / drawn if drawn > 0 else 0.0


## Les statistiques des cartes, une ligne par carte piochée, par ordre alphabétique des ids : la part
## des exemplaires piochés qui ont été joués, et les capacités activées par partie.
func card_statistics() -> String:
	var lines: Array[String] = ["Cartes jouées / piochées (capacités activées par partie) :"]
	var ids: Array[String] = []
	ids.assign(cards_drawn.keys())
	ids.sort()
	for card_id: String in ids:
		var line: String = "  %s : %s %% (%d / %d)" % [
			card_names[card_id], _decimal(play_rate(card_id) * 100.0), cards_played.get(card_id, 0),
			cards_drawn[card_id]
		]
		if abilities_activated.has(card_id) and games > 0:
			line += ", %s activations par partie" % _decimal(float(abilities_activated[card_id]) / games)
		lines.append(line)
	return "\n".join(lines)


func _count(table: Dictionary[String, int], card: CardData) -> void:
	table[card.id] = table.get(card.id, 0) + 1
	card_names[card.id] = card.display_name


## La part des parties terminées que cette allégeance a gagnées, entre 0 et 1.
func win_rate(allegiance: String) -> float:
	return float(wins.get(allegiance, 0)) / games if games > 0 else 0.0


func average_turns() -> float:
	return float(total_turns) / games if games > 0 else 0.0


## Le compteur d'objectif moyen de cette allégeance à la fin des parties qu'elle a perdues.
func average_defeat_counter(allegiance: String) -> float:
	var defeat_count: int = defeats.get(allegiance, 0)
	return float(defeat_counter_totals.get(allegiance, 0)) / defeat_count if defeat_count > 0 else 0.0


func is_clean() -> bool:
	return tie_seeds.is_empty() and failures.is_empty()


## Le bilan, en français, prêt à afficher.
func summary() -> String:
	var lines: Array[String] = []
	lines.append("Simulation IA contre IA : %d parties terminées." % games)
	if terrain_name != "":
		lines.append("Terrain : " + terrain_name)
	for allegiance: String in allegiances:
		var line: String = "%s : %d victoires (%s %%)" % [
			allegiance, wins[allegiance], _decimal(win_rate(allegiance) * 100.0)
		]
		if defeats.get(allegiance, 0) > 0:
			line += ", compteur moyen dans ses défaites : %s / %d" % [
				_decimal(average_defeat_counter(allegiance)), thresholds[allegiance]
			]
		lines.append(line)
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
