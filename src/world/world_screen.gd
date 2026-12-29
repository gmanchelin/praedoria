class_name WorldScreen
extends Control
## L'exploration (ébauche) : le héros marche dans le village, entre dans les maisons, parle aux habitants et
## sort sur la carte du monde. Aucun combat, aucune sauvegarde : le match n'en sait rien.
##
## Lancer : godot --path . res://src/world/world.tscn
##
## Au clavier, ou d'un clic (ou d'un toucher) : le héros va jusqu'à la case, et parle à l'habitant ou lit
## l'objet cliqué. Le temps n'avance que par `advance`, que les tests appellent eux-mêmes.

const NOWHERE: Vector2i = Vector2i(-1, -1)

## Le fichier des volumes du joueur ; vide, rien n'est lu (les tests).
var settings_path: String = AudioSettings.DEFAULT_PATH
var map: WorldMap = null
var hero: Walker = Walker.new(WorldSettings.HERO_LOOK)
var dialogue: DialogueBox = DialogueBox.new()
var _world: Node2D = Node2D.new()
var _ground: Sprite2D = Sprite2D.new()
var _people: Node2D = Node2D.new()
var _above: Sprite2D = Sprite2D.new()
var _fireflies: WorldFireflies = WorldFireflies.new()
var _overlay: Control = Control.new()
var _transition: ScreenTransition = ScreenTransition.new()
var _sound: SoundPlayer = null
var _villagers: Array[Walker] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## La case où mène le dernier clic, et ce qu'il faut y regarder en arrivant.
var _target: Vector2i = NOWHERE
var _look_at: Vector2i = NOWHERE
var _place_time: float = 0.0
var _has_moved: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var night := ColorRect.new()
	night.color = PixelTheme.OUTLINE
	night.size = Vector2(ScreenLayout.SCREEN_SIZE)
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(night)
	_ground.centered = false
	_above.centered = false
	_people.y_sort_enabled = true
	_people.add_child(hero)
	for layer: Node2D in [_ground, _people, _above, _fireflies]:
		_world.add_child(layer)
	add_child(_world)
	_overlay.size = Vector2(ScreenLayout.SCREEN_SIZE)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	add_child(dialogue)
	add_child(_transition)
	_sound = SoundPlayer.new(settings_path)
	add_child(_sound)
	_sound.play_music(SoundTable.Sound.PRE_COMBAT_MUSIC)
	open_map(WorldSettings.START_MAP, WorldSettings.START_CELL, Vector2i.DOWN)


## Montre cette carte, le héros sur cette case.
func open_map(map_id: String, cell: Vector2i, facing: Vector2i) -> void:
	var opened: WorldMap = WorldMap.load_map(map_id)
	if opened == null:
		return
	if map != null:
		_transition.dissolve(WorldSettings.TRANSITION_SECONDS)
	map = opened
	_ground.texture = load(WorldSettings.IMAGES_FOLDER + map.image + ".png") as Texture2D
	_above.texture = load(WorldSettings.IMAGES_FOLDER + map.image + "_dessus.png") as Texture2D
	for walker: Walker in _villagers:
		walker.queue_free()
	_villagers.clear()
	for villager: WorldMap.Villager in map.villagers:
		var walker := Walker.new(villager.look)
		walker.villager = villager
		walker.speed = WorldSettings.VILLAGER_SPEED
		walker.pause = _rng.randf_range(WorldSettings.STROLL_PAUSE_MIN, WorldSettings.STROLL_PAUSE_MAX)
		walker.place(villager.cell, villager.facing)
		_people.add_child(walker)
		_villagers.append(walker)
	hero.place(cell, facing)
	_forget_target()
	_fireflies.show_map(map)
	_place_time = WorldSettings.PLACE_NAME_SECONDS
	_follow_hero()


func villagers() -> Array[Walker]:
	return _villagers.duplicate()


func villager_at(cell: Vector2i) -> Walker:
	for walker: Walker in _villagers:
		if walker.cell == cell:
			return walker
	return null


## Le héros fait un pas dans ce sens, ou se tourne seulement si la route est barrée.
func try_step(direction: Vector2i) -> bool:
	if hero.is_moving() or dialogue.visible:
		return false
	var next: Vector2i = hero.cell + direction
	if not map.is_walkable(next) or villager_at(next) != null:
		hero.turn(direction)
		return false
	hero.step(direction)
	_has_moved = true
	return true


## Le héros court, ou marche ; valable aussi quand il suit un clic.
func set_running(running: bool) -> void:
	hero.speed = WorldSettings.HERO_RUN_SPEED if running else WorldSettings.HERO_SPEED


## Parle à l'habitant d'en face, ou lit l'objet d'en face ; pendant un dialogue, passe à la suite.
func interact() -> void:
	if dialogue.visible:
		dialogue.next()
		_sound.play(SoundTable.Sound.BUTTON)
		return
	if hero.is_moving():
		return
	var faced: Vector2i = hero.cell + hero.facing
	var walker: Walker = villager_at(faced)
	if walker != null and not walker.is_moving():
		walker.turn(-hero.facing)
		dialogue.open(walker.villager.name, walker.villager.lines)
	elif map.signs.has(faced):
		dialogue.open("", [map.signs[faced]] as Array[String])
	if dialogue.visible:
		_forget_target()
		_sound.play(SoundTable.Sound.BUTTON)


## Le héros ira jusqu'à cette case ; si un habitant ou un objet s'y trouve, juste à côté, puis il l'aborde.
func walk_to(cell: Vector2i) -> void:
	_forget_target()
	if villager_at(cell) == null and not map.signs.has(cell):
		_target = cell
		return
	_look_at = cell
	var shortest: int = -1
	for direction: Vector2i in WorldMap.DIRECTIONS.values():
		var beside: Vector2i = cell + direction
		var length: int = map.path_between(hero.cell, beside, _blocked_cells()).size()
		if beside == hero.cell or (length > 0 and not map.exits.has(beside)):
			if shortest < 0 or length < shortest:
				shortest = length
				_target = beside
	if shortest < 0:
		_forget_target()


func advance(seconds: float) -> void:
	_fireflies.advance(seconds)
	dialogue.advance(seconds)
	_place_time = maxf(_place_time - seconds, 0.0)
	if not dialogue.visible:
		_stroll(seconds)
		if hero.advance(seconds) and map.exits.has(hero.cell):
			var way_out: WorldMap.Exit = map.exits[hero.cell]
			open_map(way_out.map_id, way_out.arrival, way_out.facing)
		_follow_target()
	_follow_hero()
	_overlay.queue_redraw()


func _process(delta: float) -> void:
	if _transition.is_active():
		return
	set_running(Input.is_physical_key_pressed(WorldSettings.RUN_KEY))
	var held: Vector2i = _held_direction()
	if held != Vector2i.ZERO and not dialogue.visible:
		_forget_target()
		try_step(held)
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_F11:
			WindowMode.toggle()
		elif key.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		elif key.physical_keycode in WorldSettings.TALK_KEYS:
			interact()
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if dialogue.visible:
			interact()
		else:
			walk_to(_cell_under(click.position))


## La case cliquée ; le haut d'un habitant dépasse un peu sur la case du dessus, un clic dessus le vise aussi.
func _cell_under(point: Vector2) -> Vector2i:
	var on_map: Vector2 = point - _world.position
	var cell := Vector2i((on_map / WorldSettings.TILE).floor())
	var drawn_over := Vector2i(((on_map - WorldSettings.WALKER_OFFSET) / WorldSettings.TILE).floor())
	return drawn_over if villager_at(cell) == null and villager_at(drawn_over) != null else cell


static func _held_direction() -> Vector2i:
	for key: Key in WorldSettings.DIRECTION_KEYS:
		if Input.is_physical_key_pressed(key):
			return WorldSettings.DIRECTION_KEYS[key]
	return Vector2i.ZERO


func _follow_target() -> void:
	if _target == NOWHERE or hero.is_moving():
		return
	if hero.cell != _target:
		var path: Array[Vector2i] = map.path_between(hero.cell, _target, _blocked_cells())
		if path.is_empty() or not try_step(path[0] - hero.cell):
			_forget_target()
		return
	var looked: Vector2i = _look_at
	_forget_target()
	# L'habitant a pu s'éloigner entre-temps : le héros ne se tourne que vers une case voisine.
	if looked != NOWHERE and WorldMap.DIRECTIONS.values().has(looked - hero.cell):
		hero.turn(looked - hero.cell)
		interact()


func _forget_target() -> void:
	_target = NOWHERE
	_look_at = NOWHERE


func _blocked_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for walker: Walker in _villagers:
		cells.append(walker.cell)
	return cells


## Les habitants qui flânent font un pas de temps en temps, sans s'éloigner de chez eux ; celui que le héros
## vient voir l'attend.
func _stroll(seconds: float) -> void:
	for walker: Walker in _villagers:
		walker.advance(seconds)
		if walker.villager.stroll == 0 or walker.is_moving() or walker.cell == _look_at:
			continue
		walker.pause -= seconds
		if walker.pause > 0.0:
			continue
		walker.pause = _rng.randf_range(WorldSettings.STROLL_PAUSE_MIN, WorldSettings.STROLL_PAUSE_MAX)
		var direction: Vector2i = WorldMap.DIRECTIONS.values()[_rng.randi_range(0, 3)]
		var next: Vector2i = walker.cell + direction
		var away: Vector2i = (next - walker.villager.cell).abs()
		var free: bool = map.is_walkable(next) and not map.exits.has(next) and next != hero.cell and villager_at(next) == null
		if free and maxi(away.x, away.y) <= walker.villager.stroll:
			walker.step(direction)


## Le héros au milieu de l'écran, sans montrer l'extérieur de la carte ; une petite carte est centrée.
func _follow_hero() -> void:
	var screen := Vector2(ScreenLayout.SCREEN_SIZE)
	var extent := Vector2(map.size * WorldSettings.TILE)
	var wanted: Vector2 = screen / 2.0 - hero.position - Vector2.ONE * WorldSettings.TILE / 2.0
	for axis: int in 2:
		if extent[axis] <= screen[axis]:
			wanted[axis] = (screen[axis] - extent[axis]) / 2.0
		else:
			wanted[axis] = clampf(wanted[axis], screen[axis] - extent[axis], 0.0)
	_world.position = wanted.floor()


## Le nom du lieu en arrivant, l'aide tant que le héros n'a pas bougé, et une bulle sur ce qu'on peut aborder.
func _draw_overlay() -> void:
	if _place_time > 0.0:
		var font: Font = PixelTheme.title_font()
		var width: float = PixelTheme.text_width(map.name, font, PixelTheme.TITLE_FONT_SIZE)
		var left: float = floorf((ScreenLayout.SCREEN_SIZE.x - width) / 2.0)
		PixelTheme.draw_outlined_text(
			_overlay, Vector2(left, WorldSettings.PLACE_NAME_TOP), map.name, PixelTheme.GOLD_LIGHT, PixelTheme.OUTLINE,
			font, PixelTheme.TITLE_FONT_SIZE
		)
	if dialogue.visible:
		return
	if not _has_moved:
		var help_rect := Rect2(0, WorldSettings.HELP_TOP, ScreenLayout.SCREEN_SIZE.x, PixelTheme.LINE_HEIGHT)
		PixelTheme.draw_centered_text(_overlay, help_rect, WorldSettings.HELP_TEXT, PixelTheme.TEXT)
	var faced: Vector2i = hero.cell + hero.facing
	if not hero.is_moving() and (villager_at(faced) != null or map.signs.has(faced)):
		var corner: Vector2 = _world.position + Vector2(faced * WorldSettings.TILE) + WorldSettings.BUBBLE_OFFSET
		_overlay.draw_rect(Rect2(corner, Vector2(13, 8)), PixelTheme.OUTLINE)
		_overlay.draw_rect(Rect2(corner + Vector2(5, 8), Vector2(3, 1)), PixelTheme.OUTLINE)
		_overlay.draw_rect(Rect2(corner + Vector2.ONE, Vector2(11, 6)), PixelTheme.TEXT)
		for dot: int in 3:
			_overlay.draw_rect(Rect2(corner + Vector2(2 + dot * 3, 3), Vector2(2, 2)), PixelTheme.OUTLINE)
