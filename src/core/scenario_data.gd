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


## L'index, dans `sides`, du camp qui joue en premier.
func first_player_index() -> int:
	for index: int in sides.size():
		if sides[index].plays_first:
			return index
	return 0
