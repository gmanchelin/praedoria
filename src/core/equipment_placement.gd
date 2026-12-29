class_name EquipmentPlacement
extends RefCounted
## Un équipement posé : quel objet, sur quelle ligne de quel commandant. Une tenue est une liste de
## placements (voir MatchSetup.worn_equipment et MatchSetup.wear).

var commander_id: String = ""
var line: Board.Line = Board.Line.FRONT
var equipment_id: String = ""


func _init(placed_commander_id: String = "", placed_line: Board.Line = Board.Line.FRONT, placed_equipment_id: String = "") -> void:
	commander_id = placed_commander_id
	line = placed_line
	equipment_id = placed_equipment_id
