class_name ScenarioSide
extends RefCounted
## L'un des deux camps d'un scénario : son peuple, son allégeance, son objectif, ses commandants (par
## leur id, voir CommanderLoader), et s'il joue en premier.

var people: String = ""
var allegiance: String = ""
var plays_first: bool = false
var objective: ObjectiveData = null
## Les commandants de départ, sur la ligne de front et sur la ligne arrière.
var front_commander_id: String = ""
var back_commander_id: String = ""
