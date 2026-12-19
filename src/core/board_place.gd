class_name BoardPlace
extends RefCounted
## Un emplacement du plateau d'un joueur : une ligne et un numéro d'emplacement (0 à 2).

var line: Board.Line
var slot: int


func _init(place_line: Board.Line, place_slot: int) -> void:
	line = place_line
	slot = place_slot


func equals(other: BoardPlace) -> bool:
	return line == other.line and slot == other.slot
