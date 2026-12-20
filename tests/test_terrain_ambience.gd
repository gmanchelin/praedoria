extends GutTest
## L'ambiance du terrain (T19) : sur le Marécage, des lucioles qui clignotent et des nappes de brume qui
## dérivent sur l'eau, juste au-dessus du décor. Les deux critères du ticket : sur la grille (des images
## et une trame de pixels posées à des pixels entiers, des couleurs de la palette sans transparence
## partielle), et rien de caché (jamais sur une zone protégée, ni sur la dalle du plateau ni sur la pierre
## de résolution ; et le calque est sous toutes les zones de l'écran).

const SWAMP: String = "marecage"
const WATCH_SECONDS: float = 30.0
const STEP_SECONDS: float = 0.37

var ambience: TerrainAmbience


func before_each() -> void:
	ambience = TerrainAmbience.new()
	add_child_autofree(ambience)
	ambience.set_process(false)
	ambience.show_terrain(SWAMP)


## Le Marécage a ses lucioles (AMBIENCE_FIREFLIES) et une nappe de brume par zone (MARECAGE_MIST), qui
## dessinent quelque chose dès la première image.
func test_the_swamp_has_its_fireflies_and_its_mist() -> void:
	ambience.advance(0.0)
	assert_eq(ambience.fireflies().size(), ParticleSettings.AMBIENCE_FIREFLIES[SWAMP])
	assert_eq(ambience.mist_sheets().size(), ParticleSettings.MARECAGE_MIST.size())
	var lit: int = 0
	for sheet: TerrainAmbience.MistSheet in ambience.mist_sheets():
		assert_gt(sheet.spots.size(), 0, "de l'eau sous la nappe %s" % sheet.zone)
		lit += sheet.lit.size()
	assert_gt(lit, 0, "de la brume")


## Un terrain sans ambiance ne dessine rien.
func test_a_terrain_without_ambience_draws_nothing() -> void:
	ambience.show_terrain("terrain_inconnu")
	ambience.advance(5.0)
	assert_eq(ambience.drawn_pixels().size(), 0)
	assert_eq(ambience.fireflies().size(), 0)
	assert_eq(ambience.mist_sheets().size(), 0)


## Critère : sur trente secondes, aucun pixel de l'ambiance ne tombe dans une zone protégée, sur la dalle
## du plateau, sur la pierre de résolution, ni hors de son aire. Le masque est construit ici, rectangle
## par rectangle.
func test_the_ambience_never_draws_on_information_the_board_or_the_resolution_stone() -> void:
	var forbidden: Array[Rect2i] = ProtectedArea.rects()
	forbidden.append_array(ParticleSettings.AMBIENCE_EXCLUDED)
	var mask: PackedByteArray = _mask_of_rects(forbidden)
	var width: int = ScreenLayout.SCREEN_SIZE.x
	var landed: Dictionary[Vector2i, bool] = {}
	var drawn: Dictionary[Vector2i, bool] = {}
	for _step: int in ceili(WATCH_SECONDS / STEP_SECONDS):
		ambience.advance(STEP_SECONDS)
		for pixel: Vector2i in ambience.drawn_pixels():
			drawn[pixel] = true
			if not ParticleSettings.AMBIENCE_AREA.has_point(pixel) or mask[pixel.y * width + pixel.x] != 0:
				landed[pixel] = true
	assert_gt(drawn.size(), 0, "l'ambiance a dessiné")
	assert_eq(landed.keys(), [], "pixels de l'ambiance sur une zone interdite")


## La brume éclaircit l'eau du décor d'un ton (MIST_LIGHTER) : chaque pixel de brume a, toujours, la
## couleur plus claire du pixel du décor qu'il recouvre ; son image n'a que des pixels opaques ou
## transparents.
func test_the_mist_lightens_the_water_of_the_backdrop_by_one_tone() -> void:
	var backdrop: Image = ParticleSprites.image_at("decors/%s.png" % SWAMP)
	backdrop.convert(Image.FORMAT_RGBA8)
	var checked: int = 0
	var wrong: Array[Vector2i] = []
	for _step: int in 8:
		ambience.advance(1.3)
		for sheet: TerrainAmbience.MistSheet in ambience.mist_sheets():
			for index: int in sheet.lit:
				var pixel: Vector2i = sheet.zone.position + sheet.spots[index]
				var water: Color = backdrop.get_pixelv(pixel - ScreenLayout.BACKDROP_POSITION)
				var expected: Variant = ParticleSettings.MIST_LIGHTER.get(Color8(water.r8, water.g8, water.b8))
				if sheet.colors[index] != expected:
					wrong.append(pixel)
				checked += 1
			if sheet.image != null:
				_assert_two_alphas(sheet.image, "nappe %s" % sheet.zone)
	assert_gt(checked, 0, "des pixels de brume vérifiés")
	assert_eq(wrong.slice(0, 10), [] as Array[Vector2i], "brume d'une autre couleur que l'eau éclaircie (%d pixels)" % wrong.size())


## La brume dérive : ses pixels allumés changent avec le temps, mais chacun reste à sa place à l'écran
## (une trame fixe), et l'image de chaque nappe est posée à un pixel entier, à sa taille.
func test_the_mist_drifts_on_a_pattern_fixed_to_the_screen() -> void:
	ambience.advance(0.0)
	var before: Dictionary[Vector2i, Color] = _mist_pixels()
	ambience.advance(3.0)
	var after: Dictionary[Vector2i, Color] = _mist_pixels()
	# Des comparaisons directes : assert_ne écrirait les deux brumes, pixel par pixel, dans son message.
	assert_true(before != after, "la brume a bougé")
	for sheet: TerrainAmbience.MistSheet in ambience.mist_sheets():
		if sheet.image == null:
			assert_eq(sheet.lit.size(), 0, "une nappe sans image n'a rien d'allumé")
			continue
		assert_eq(sheet.image.get_size(), sheet.zone.size, "nappe %s à sa taille" % sheet.zone)
		var wrong: Array[Vector2i] = []
		for index: int in sheet.lit:
			if sheet.image.get_pixelv(sheet.spots[index]) != sheet.colors[index]:
				wrong.append(sheet.spots[index])
		assert_eq(wrong.slice(0, 10), [] as Array[Vector2i], "nappe %s : pixels allumés absents de son image (%d)" % [sheet.zone, wrong.size()])


## Une nappe s'amincit près d'une zone interdite : jamais de bord net le long du plateau, d'une zone
## protégée ou de la pierre de résolution.
func test_the_mist_fades_out_before_a_forbidden_pixel() -> void:
	ambience.advance(0.0)
	var full: float = ParticleSettings.MIST_MAX_DENSITY * ParticleSettings.MIST_BAYER.size()
	var edges: int = 0
	var thick: Array[Vector2i] = []
	for sheet: TerrainAmbience.MistSheet in ambience.mist_sheets():
		for index: int in sheet.spots.size():
			var pixel: Vector2i = sheet.zone.position + sheet.spots[index]
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not TerrainAmbience.allows(pixel + side) and sheet.zone.has_point(pixel + side):
					if sheet.strengths[index] > full / ParticleSettings.MIST_EDGE_FADE + 0.001:
						thick.append(pixel)
					edges += 1
					break
	assert_gt(edges, 0, "des pixels au bord d'une zone interdite")
	assert_eq(thick.slice(0, 10), [] as Array[Vector2i], "brume épaisse au bord d'une zone interdite (%d pixels)" % thick.size())


## Critère, sur la grille : une luciole allumée est l'image de luciole.png de son palier, telle quelle, à
## un pixel entier ; éteinte, elle ne dessine rien.
func test_a_firefly_is_a_whole_sheet_frame_at_a_whole_pixel() -> void:
	var lit: int = 0
	var wrong: Array[String] = []
	for step: int in 40:
		var time: float = step * 0.25
		ambience.advance(0.0 if step == 0 else 0.25)
		# Les lucioles, dans l'ordre : une luciole qui en croise une autre passe devant elle.
		var expected: Dictionary[Vector2i, Color] = {}
		for firefly: TerrainAmbience.Firefly in ambience.fireflies():
			var frame_index: int = TerrainAmbience.firefly_step(firefly, time)
			if frame_index < 0:
				continue
			var frame: ParticleSprites.Frame = ParticleSprites.frame(
				ParticleSettings.FIREFLY_SHEET, ParticleSettings.FIREFLY_FRAME_SIZE, frame_index
			)
			var corner: Vector2i = TerrainAmbience.firefly_center(firefly, time) - frame.size / 2
			for index: int in frame.offsets.size():
				expected[corner + frame.offsets[index]] = frame.colors[index]
			lit += 1
		var drawn: Dictionary[Vector2i, Color] = ambience.drawn_pixels()
		for pixel: Vector2i in expected:
			if drawn.get(pixel) != expected[pixel]:
				wrong.append("%s à %.2f s" % [pixel, time])
	assert_gt(lit, 0, "des lucioles allumées")
	assert_eq(wrong.slice(0, 10), [] as Array[String], "pixels de luciole absents ou d'une autre couleur (%d)" % wrong.size())


## Calme : peu de lucioles, qui dérivent de quelques pixels et clignotent en quelques secondes.
func test_the_fireflies_are_few_and_slow() -> void:
	ambience.advance(0.0)
	assert_lte(ambience.fireflies().size(), 30)
	for firefly: TerrainAmbience.Firefly in ambience.fireflies():
		assert_gte(firefly.period, ParticleSettings.FIREFLY_PERIOD_MIN)
		assert_lte(firefly.wander_hertz.x, ParticleSettings.FIREFLY_WANDER_HERTZ_MAX)
		assert_lte(firefly.wander_hertz.y, ParticleSettings.FIREFLY_WANDER_HERTZ_MAX)


## La même ambiance à chaque partie (ParticleSettings.SEED) : mêmes lucioles, même brume, tirées à nouveau
## (l'ambiance garde ses tirages d'une partie à l'autre : le test les oublie).
func test_the_ambience_is_the_same_every_match() -> void:
	ambience.advance(2.0)
	var first: Dictionary[Vector2i, Color] = ambience.drawn_pixels()
	TerrainAmbience._built_terrains.clear()
	ambience.show_terrain(SWAMP)
	ambience.advance(2.0)
	assert_gt(first.size(), 0, "l'ambiance dessine")
	assert_true(ambience.drawn_pixels() == first, "les mêmes pixels, des mêmes couleurs")


## Une nouvelle partie reprend les lucioles et les nappes déjà tirées (les tirer à nouveau coûtait une
## saccade au début de la transition), mais chaque nappe repart neuve, sans la brume peinte avant elle.
func test_a_new_match_reuses_the_rolled_ambience_with_fresh_mist() -> void:
	ambience.advance(1.0)
	var first: Array[TerrainAmbience.MistSheet] = ambience.mist_sheets()
	ambience.show_terrain(SWAMP)
	var again: Array[TerrainAmbience.MistSheet] = ambience.mist_sheets()
	assert_eq(again.size(), 0, "rien avant la première image")
	ambience.advance(0.0)
	again = ambience.mist_sheets()
	assert_eq(again.size(), first.size())
	for index: int in first.size():
		assert_true(is_same(again[index].spots, first[index].spots), "nappe %s : les mêmes pixels d'eau, pas recalculés" % first[index].zone)
		assert_false(is_same(again[index], first[index]), "nappe %s : une nappe neuve" % first[index].zone)
		assert_false(is_same(again[index].image, first[index].image), "nappe %s : sa propre image" % first[index].zone)


# --- Sur l'écran ----------------------------------------------------------------------------------------


## Critère : le calque de l'ambiance est juste au-dessus du décor, sous toutes les zones de l'écran.
func test_on_the_screen_the_ambience_is_just_above_the_backdrop() -> void:
	var screen: MatchScreen = _new_screen(0.0)
	var screen_ambience: TerrainAmbience = screen.terrain_ambience()
	assert_true(screen.get_child(screen_ambience.get_index() - 1) is TextureRect, "juste au-dessus du décor")
	var zones: Array[Node] = [
		screen.resolution_zone(), screen.phase_bar(), screen.header(), screen.side_panel(), screen.particle_layer(),
		screen.animator(),
	]
	for player_index: int in RulesConfig.PLAYER_COUNT:
		zones.append_array([screen.board_half(player_index), screen.hand_row(player_index), screen.counters(player_index)])
	for zone: Node in zones:
		assert_true(zone.is_greater_than(screen_ambience), "sous %s" % zone.name)
	assert_eq(screen_ambience.mouse_filter, Control.MOUSE_FILTER_IGNORE, "les clics passent au travers")


## À l'échelle de temps 0 (les tests de l'écran), l'ambiance ne construit rien et ne dessine rien.
func test_on_the_screen_at_time_scale_0_the_ambience_draws_nothing() -> void:
	var screen: MatchScreen = _new_screen(0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(screen.terrain_ambience().drawn_pixels().size(), 0)
	assert_eq(screen.terrain_ambience().fireflies().size(), 0)


## À une échelle de temps non nulle, l'ambiance du Marécage vit sur l'écran.
func test_on_the_screen_the_swamp_ambience_lives() -> void:
	var screen: MatchScreen = _new_screen(AnimationSettings.TIME_SCALE)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(screen.terrain_ambience().fireflies().size(), ParticleSettings.AMBIENCE_FIREFLIES[SWAMP])
	assert_gt(screen.terrain_ambience().drawn_pixels().size(), 0)


# --- Outils ------------------------------------------------------------------------------------------------


func _new_screen(time_scale: float) -> MatchScreen:
	var created: MatchScreen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	created.ai_player_index = MatchScreen.NO_AI
	created.log_directory = ""
	created.animation_time_scale = time_scale
	add_child_autofree(created)
	created.start_new_match(7)
	return created


func _mist_pixels() -> Dictionary[Vector2i, Color]:
	var pixels: Dictionary[Vector2i, Color] = {}
	for sheet: TerrainAmbience.MistSheet in ambience.mist_sheets():
		for index: int in sheet.lit:
			pixels[sheet.zone.position + sheet.spots[index]] = sheet.colors[index]
	return pixels


func _assert_two_alphas(image: Image, what: String) -> void:
	var data: PackedByteArray = image.get_data()
	var partial: int = 0
	for index: int in range(3, data.size(), 4):
		if data[index] != 0 and data[index] != 255:
			partial += 1
	assert_eq(partial, 0, "%s : pixels à demi transparents" % what)


## Un masque de l'écran (un octet par pixel), rempli rectangle par rectangle, pixel par pixel.
static func _mask_of_rects(rects: Array[Rect2i]) -> PackedByteArray:
	var screen_size: Vector2i = ScreenLayout.SCREEN_SIZE
	var mask := PackedByteArray()
	mask.resize(screen_size.x * screen_size.y)
	for rect: Rect2i in rects:
		var clipped: Rect2i = rect.intersection(Rect2i(Vector2i.ZERO, screen_size))
		for y: int in range(clipped.position.y, clipped.end.y):
			for x: int in range(clipped.position.x, clipped.end.x):
				mask[y * screen_size.x + x] = 1
	return mask
