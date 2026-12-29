class_name ScenarioData
extends RefCounted
## Un scénario tel que décrit dans data/scenarios.csv : le terrain de la bataille, et les deux camps,
## chacun avec son objectif. C'est le scénario qui décide qui joue en premier (GDD, Début et fin de
## partie).

var id: String = ""
var display_name: String = ""
## L'id du terrain, dans data/terrains.csv.
var terrain_id: String = ""
## Les camps, dans l'ordre du fichier : c'est aussi l'ordre des joueurs du match (voir
## MatchSetup.apply_scenario).
var sides: Array[ScenarioSide] = []
## Le maximum de ressources de chaque joueur à son premier tour (3 dans une escarmouche).
var starting_resources: int = RulesConfig.DEFAULT_STARTING_RESOURCES
## Le joueur peut échanger ses commandants sur l'écran d'avant-combat. Pas dans une embuscade (GDD,
## Escarmouche : les bandits).
var pre_combat_swap_allowed: bool = true


## L'index, dans `sides`, du camp qui joue en premier.
func first_player_index() -> int:
	for index: int in sides.size():
		if sides[index].plays_first:
			return index
	return 0
