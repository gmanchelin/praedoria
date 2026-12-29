extends GutTest
## L'exploration (ébauche) : les cartes de data/maps/ se tiennent (tout est atteignable, chaque sortie mène
## quelque part), et le héros marche, parle, entre et sort.

const TICK: float = 0.05
const START_CELLS: Dictionary[String, Vector2i] = {
	"village": Vector2i(24, 17), "monde": Vector2i(20, 23), "maison_doyenne": Vector2i(6, 7),
	"maison_forge": Vector2i(6, 7), "maison_pecheurs": Vector2i(6, 7), "maison_soins": Vector2i(6, 7),
}

var _screen: WorldScreen


func before_each() -> void:
	_screen = (load("res://src/world/world.tscn") as PackedScene).instantiate() as WorldScreen
	_screen.settings_path = ""
	add_child_autofree(_screen)
	# Le temps n'avance que par le test.
	_screen.set_process(false)


func test_maps_are_rectangular_and_have_their_images() -> void:
	for map_id: String in START_CELLS:
		var map: WorldMap = WorldMap.load_map(map_id)
		var texture := load(WorldSettings.IMAGES_FOLDER + map.image + ".png") as Texture2D
		assert_eq(Vector2i(texture.get_size()), map.size * WorldSettings.TILE, "décor de %s" % map_id)
		for y: int in map.size.y:
			assert_ne(map.tile(Vector2i(map.size.x - 1, y)), "", "%s, rangée %d" % [map_id, y])
			assert_eq(map.tile(Vector2i(map.size.x, y)), "", "%s, rangée %d" % [map_id, y])


func test_everything_can_be_reached() -> void:
	for map_id: String in START_CELLS:
		var map: WorldMap = WorldMap.load_map(map_id)
		var start: Vector2i = START_CELLS[map_id]
		var people: Array[Vector2i] = []
		for villager: WorldMap.Villager in map.villagers:
			people.append(villager.cell)
			assert_true(map.is_walkable(villager.cell), "%s est dans un mur" % villager.id)
		for exit_cell: Vector2i in map.exits:
			assert_false(map.path_between(start, exit_cell, people).is_empty(), "%s : sortie %s" % [map_id, exit_cell])
		for cell: Vector2i in people + map.signs.keys():
			var reached: bool = false
			for direction: Vector2i in WorldMap.DIRECTIONS.values():
				var beside: Vector2i = cell + direction
				reached = reached or beside == start or not map.path_between(start, beside, people).is_empty()
			assert_true(reached, "%s : rien ne mène à %s" % [map_id, cell])


func test_exits_arrive_on_free_ground() -> void:
	for map_id: String in START_CELLS:
		for way_out: WorldMap.Exit in WorldMap.load_map(map_id).exits.values():
			var target: WorldMap = WorldMap.load_map(way_out.map_id)
			assert_true(target.is_walkable(way_out.arrival), "%s vers %s" % [map_id, way_out.map_id])
			assert_false(target.exits.has(way_out.arrival), "%s vers %s repart aussitôt" % [map_id, way_out.map_id])


func test_population_of_the_village() -> void:
	var village: WorldMap = WorldMap.load_map("village")
	assert_eq(village.villagers.size(), 8, "huit habitants dehors")
	var houses: Array[String] = []
	for way_out: WorldMap.Exit in village.exits.values():
		if way_out.map_id != "monde":
			houses.append(way_out.map_id)
			assert_eq(WorldMap.load_map(way_out.map_id).villagers.size(), 2, way_out.map_id)
	assert_eq(houses.size(), 4)


func test_hero_walks_one_cell_and_stops_at_a_wall() -> void:
	assert_true(_screen.try_step(Vector2i.DOWN))
	_let_time_pass(1.0)
	assert_eq(_screen.hero.cell, WorldSettings.START_CELL + Vector2i.DOWN)
	_screen.hero.place(Vector2i(24, 14), Vector2i.DOWN)
	assert_false(_screen.try_step(Vector2i.UP), "le bassin barre la route")
	assert_eq(_screen.hero.cell, Vector2i(24, 14))
	assert_eq(_screen.hero.facing, Vector2i.UP)


func test_running_is_faster_than_walking() -> void:
	var durations: Array[int] = []
	for running: bool in [false, true]:
		_screen.hero.place(WorldSettings.START_CELL, Vector2i.DOWN)
		_screen.set_running(running)
		_screen.try_step(Vector2i.DOWN)
		var ticks: int = 0
		while _screen.hero.is_moving():
			_screen.advance(0.01)
			ticks += 1
		durations.append(ticks)
	assert_lt(durations[1], durations[0])


func test_the_help_line_fits_on_screen() -> void:
	assert_lt(PixelTheme.text_width(WorldSettings.HELP_TEXT), float(ScreenLayout.SCREEN_SIZE.x))


func test_talking_shows_every_line_then_closes() -> void:
	var guard: Walker = _villager("garde")
	_screen.hero.place(guard.cell + Vector2i.LEFT, Vector2i.RIGHT)
	_screen.interact()
	assert_eq(_screen.dialogue.current_line(), guard.villager.lines[0])
	assert_true(_screen.dialogue.is_writing())
	assert_eq(guard.facing, Vector2i.LEFT, "il se tourne vers le héros")
	assert_false(_screen.try_step(Vector2i.LEFT), "on ne marche pas pendant un dialogue")
	_screen.interact()
	assert_false(_screen.dialogue.is_writing(), "le premier appui finit d'écrire")
	_screen.interact()
	assert_eq(_screen.dialogue.current_line(), guard.villager.lines[1])
	_let_time_pass(5.0)
	_screen.interact()
	assert_false(_screen.dialogue.visible)


func test_the_dialogue_box_stays_on_screen() -> void:
	_screen.hero.place(Vector2i(24, 24), Vector2i.RIGHT)
	_screen.interact()
	await wait_process_frames(3)
	assert_eq(Rect2i(_screen.dialogue.get_global_rect()), WorldSettings.DIALOGUE_BOX)


func test_every_line_fits_in_the_box() -> void:
	var width: float = WorldSettings.DIALOGUE_BOX.size.x - 2.0 * WorldSettings.DIALOGUE_MARGIN
	var room: float = WorldSettings.DIALOGUE_BOX.size.y - 2.0 * WorldSettings.DIALOGUE_MARGIN - PixelTheme.LINE_HEIGHT - 3
	for map_id: String in START_CELLS:
		var map: WorldMap = WorldMap.load_map(map_id)
		var texts: Array[String] = []
		texts.assign(map.signs.values())
		for villager: WorldMap.Villager in map.villagers:
			texts.append_array(villager.lines)
		for text: String in texts:
			assert_lte(float(PixelTheme.wrapped_height(text, width)), room, text)


func test_a_click_walks_to_a_villager_and_talks() -> void:
	var monk: Walker = _villager("moine")
	_screen.walk_to(monk.cell)
	_let_time_pass(6.0)
	assert_eq(_screen.dialogue.current_line(), monk.villager.lines[0])


func test_into_a_house_and_back() -> void:
	_screen.walk_to(Vector2i(23, 6))
	_let_time_pass(8.0)
	assert_eq(_screen.map.id, "maison_doyenne")
	_screen.walk_to(Vector2i(6, 8))
	_let_time_pass(3.0)
	assert_eq(_screen.map.id, "village")
	assert_eq(_screen.hero.cell, Vector2i(23, 7))


func test_out_to_the_world_and_back() -> void:
	_screen.walk_to(Vector2i(24, 29))
	_let_time_pass(6.0)
	assert_eq(_screen.map.id, "monde")
	_screen.walk_to(Vector2i(20, 22))
	_let_time_pass(3.0)
	assert_eq(_screen.map.id, "village")


func test_strollers_stay_near_home_on_free_cells() -> void:
	for index: int in 600:
		_screen.advance(TICK * 4)
		var cells: Dictionary[Vector2i, bool] = {_screen.hero.cell: true}
		for walker: Walker in _screen.villagers():
			var away: Vector2i = (walker.cell - walker.villager.cell).abs()
			if maxi(away.x, away.y) > walker.villager.stroll or cells.has(walker.cell) or not _screen.map.is_walkable(walker.cell):
				fail_test("%s s'égare en %s" % [walker.villager.id, walker.cell])
				return
			cells[walker.cell] = true
	assert_ne(_villager("enfant_courageux").pause, 0.0)


func _villager(villager_id: String) -> Walker:
	for walker: Walker in _screen.villagers():
		if walker.villager.id == villager_id:
			return walker
	return null


func _let_time_pass(seconds: float) -> void:
	for index: int in ceili(seconds / TICK):
		_screen.advance(TICK)
