class_name WorldMap
extends RefCounted
## Une carte de l'exploration, lue dans data/maps/<id>.json : une grille de cases (une lettre chacune), ses
## sorties, ses habitants et ses panneaux. Aucun affichage ici.
##
## Le même fichier sert à dessiner le décor (tools/art/monde/) : changer une rangée demande de le régénérer.

## Les lettres où l'on marche : herbe, chemin, bois, marais, forêt, colline, porte, village de la carte du
## monde. Toutes les autres barrent la route.
const WALKABLE: String = ".:=,fnDV"
const DIRECTIONS: Dictionary[String, Vector2i] = {
	"haut": Vector2i.UP, "bas": Vector2i.DOWN, "gauche": Vector2i.LEFT, "droite": Vector2i.RIGHT,
}


class Exit:
	extends RefCounted
	var map_id: String = ""
	var arrival: Vector2i = Vector2i.ZERO
	var facing: Vector2i = Vector2i.DOWN


class Villager:
	extends RefCounted
	var id: String = ""
	var name: String = ""
	var look: String = ""
	var cell: Vector2i = Vector2i.ZERO
	var facing: Vector2i = Vector2i.DOWN
	## Jusqu'à combien de cases de chez lui il flâne ; 0 : il ne bouge pas.
	var stroll: int = 0
	var lines: Array[String] = []


var id: String = ""
var name: String = ""
var image: String = ""
var size: Vector2i = Vector2i.ZERO
var villagers: Array[Villager] = []
var exits: Dictionary[Vector2i, Exit] = {}
var signs: Dictionary[Vector2i, String] = {}
var _rows: PackedStringArray = PackedStringArray()


## La carte de cet id, ou null (avec une erreur) si son fichier manque ou se lit mal.
static func load_map(map_id: String) -> WorldMap:
	var path: String = WorldSettings.MAPS_FOLDER + map_id + ".json"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("Carte illisible : %s" % path)
		return null
	var data: Dictionary = parsed
	var map := WorldMap.new()
	map.id = data["id"]
	map.name = data["nom"]
	map.image = data["image"]
	for row: String in data["rangees"]:
		map._rows.append(row)
	map.size = Vector2i(map._rows[0].length(), map._rows.size())
	for entry: Dictionary in data["sorties"]:
		var way_out := Exit.new()
		way_out.map_id = entry["carte"]
		way_out.arrival = _cell(entry["arrivee"])
		way_out.facing = DIRECTIONS[entry["sens"]]
		map.exits[_cell(entry["case"])] = way_out
	for entry: Dictionary in data["pnj"]:
		var villager := Villager.new()
		villager.id = entry["id"]
		villager.name = entry["nom"]
		villager.look = entry["apparence"]
		villager.cell = _cell(entry["case"])
		villager.facing = DIRECTIONS[entry["sens"]]
		villager.stroll = int(entry["flane"])
		villager.lines.assign(entry["repliques"])
		map.villagers.append(villager)
	for entry: Dictionary in data["panneaux"]:
		map.signs[_cell(entry["case"])] = entry["texte"]
	return map


func tile(cell: Vector2i) -> String:
	if not Rect2i(Vector2i.ZERO, size).has_point(cell):
		return ""
	return _rows[cell.y][cell.x]


func is_walkable(cell: Vector2i) -> bool:
	var letter: String = tile(cell)
	return letter != "" and WALKABLE.contains(letter)


## Le chemin le plus court jusqu'à cette case, sans la case de départ ; `blocked` barre aussi la route.
## Vide s'il n'y en a pas.
func path_between(from: Vector2i, to: Vector2i, blocked: Array[Vector2i] = []) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if not Rect2i(Vector2i.ZERO, size).has_point(to):
		return path
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.update()
	for y: int in size.y:
		for x: int in size.x:
			var cell := Vector2i(x, y)
			# Une sortie ne se traverse pas par hasard : elle n'est qu'une destination.
			if not is_walkable(cell) or blocked.has(cell) or (exits.has(cell) and cell != to):
				grid.set_point_solid(cell)
	path.assign(grid.get_id_path(from, to))
	return path.slice(1)


static func _cell(pair: Array) -> Vector2i:
	return Vector2i(int(pair[0]), int(pair[1]))
