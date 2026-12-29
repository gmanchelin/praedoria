class_name MasteryChoice
extends RefCounted
## La maîtrise active d'un commandant : laquelle, pour qui, et sur quelle ligne pour une technique (sans
## objet pour une amélioration). Les maîtrises actives d'un match sont une liste de choix (voir
## MatchSetup.active_masteries et MatchSetup.learn).

var commander_id: String = ""
var mastery_id: String = ""
var line: Board.Line = Board.Line.FRONT


func _init(
	chosen_commander_id: String = "", chosen_mastery_id: String = "", technique_line: Board.Line = Board.Line.FRONT
) -> void:
	commander_id = chosen_commander_id
	mastery_id = chosen_mastery_id
	line = technique_line
