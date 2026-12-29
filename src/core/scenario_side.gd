class_name ScenarioSide
extends RefCounted
## L'un des deux camps d'un scénario : son peuple, son allégeance, son objectif, ses commandants (par
## leur id, voir CommanderLoader), et s'il joue en premier. L'écran d'avant-combat affiche aussi sa
## condition de victoire en clair, et ce qu'en prédit l'Oracle au camp adverse (GDD, Début et fin de
## partie).

## Les marques des chiffres de l'objectif dans ses textes, remplacées par leur valeur.
const THRESHOLD_MARK: String = "threshold"
const OPPONENT_START_TURN_MARK: String = "from_opponent_turn"
const OWN_START_TURN_MARK: String = "from_own_turn"

var people: String = ""
var allegiance: String = ""
var plays_first: bool = false
var objective: ObjectiveData = null
## Les commandants de départ, sur la ligne de front et sur la ligne arrière. Les deux, ou aucun (les
## bandits ordinaires : deux ids vides).
var front_commander_id: String = ""
var back_commander_id: String = ""
## La condition de victoire en clair, et la prédiction de l'Oracle (vide s'il n'en dit rien), avec
## leurs chiffres écrits {threshold}, {from_opponent_turn} et {from_own_turn} : ils restent justes si
## on les change.
var objective_text: String = ""
var oracle_text: String = ""


func has_commanders() -> bool:
	return front_commander_id != "" and back_commander_id != ""


## La condition de victoire en clair, chiffres compris.
func objective_description() -> String:
	return with_numbers(objective_text)


## Ce que l'Oracle prédit de cet objectif au camp adverse, chiffres compris ; vide s'il n'en dit rien.
func oracle_prediction() -> String:
	return with_numbers(oracle_text)


## Ce texte, ses marques remplacées par les chiffres de l'objectif.
func with_numbers(text: String) -> String:
	return text.format({
		THRESHOLD_MARK: objective.threshold, OPPONENT_START_TURN_MARK: objective.from_opponent_turn,
		OWN_START_TURN_MARK: objective.from_own_turn,
	})
