class_name Walker
extends Node2D
## Un personnage sur la carte : le héros ou un habitant. Il va d'une case à la voisine, sans s'arrêter entre
## les deux ; sa case est déjà la nouvelle dès qu'il part.
##
## Sa planche (data/images/monde/personnages/<apparence>.png) : debout, un pas, l'autre pas ; de face, de dos,
## vers la droite, vers la gauche.

const FRAMES: Vector2i = Vector2i(3, 4)
const ROW_BY_FACING: Dictionary[Vector2i, int] = {
	Vector2i.DOWN: 0, Vector2i.UP: 1, Vector2i.RIGHT: 2, Vector2i.LEFT: 3,
}

var cell: Vector2i = Vector2i.ZERO
var facing: Vector2i = Vector2i.DOWN
var speed: float = WorldSettings.HERO_SPEED
## L'habitant qu'il montre ; null pour le héros.
var villager: WorldMap.Villager = null
## Le temps avant son prochain pas de flânerie.
var pause: float = 0.0
var _from: Vector2i = Vector2i.ZERO
var _progress: float = 1.0
var _left_foot: bool = false
var _sprite: Sprite2D = Sprite2D.new()


func _init(look: String) -> void:
	_sprite.texture = load("%spersonnages/%s.png" % [WorldSettings.IMAGES_FOLDER, look]) as Texture2D
	_sprite.centered = false
	_sprite.offset = WorldSettings.WALKER_OFFSET
	_sprite.hframes = FRAMES.x
	_sprite.vframes = FRAMES.y
	add_child(_sprite)


func place(at: Vector2i, toward: Vector2i) -> void:
	cell = at
	_from = at
	_progress = 1.0
	turn(toward)


func turn(toward: Vector2i) -> void:
	facing = toward
	_show()


func is_moving() -> bool:
	return _progress < 1.0


## Part vers la case voisine, dans ce sens.
func step(toward: Vector2i) -> void:
	_from = cell
	cell += toward
	_progress = 0.0
	_left_foot = not _left_foot
	turn(toward)


## Avance de ce temps ; vrai à l'instant où il arrive sur sa case.
func advance(seconds: float) -> bool:
	if not is_moving():
		return false
	_progress = minf(_progress + seconds * speed, 1.0)
	_show()
	return not is_moving()


func _show() -> void:
	position = (Vector2(_from).lerp(Vector2(cell), _progress) * WorldSettings.TILE).round()
	var stride: int = 0
	if _progress < 0.6:
		stride = 1 if _left_foot else 2
	_sprite.frame_coords = Vector2i(stride, ROW_BY_FACING[facing])
