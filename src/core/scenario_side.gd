class_name ScenarioSide
extends RefCounted
## L'un des deux camps d'un scénario : son peuple, son allégeance, son objectif, et s'il joue en
## premier.

var people: String = ""
var allegiance: String = ""
var plays_first: bool = false
var objective: ObjectiveData = null
