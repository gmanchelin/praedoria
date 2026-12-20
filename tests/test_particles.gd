extends GutTest
## Les particules du combat (T19) : des plumes quand un Oiseau est blessé ou tué, des bulles vertes quand
## le poison frappe ou prend. Les deux critères du ticket : elles restent sur la grille des pixels (des
## images de planche posées à des pixels entiers, sans rotation ni agrandissement), et elles ne cachent
## jamais une information (aucun de leurs pixels dans une zone protégée).
##
## Les zones protégées sont vérifiées deux fois : sur l'écran lui-même (chaque case de chaque carte du
## plateau, chaque zone affichée), et contre les pixels dessinés, avec un masque que ce test construit
## lui-même à partir des rectangles (il ne fait pas confiance au masque de ProtectedArea).

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
## Les particules vivent au plus FEATHER_LIFE_MAX ou BUBBLE_LIFE_MAX après leur attente : ce pas, ce temps.
const STEP_SECONDS: float = 1.0 / 30.0
const WATCH_SECONDS: float = 2.5
const WAIT_STEP_SECONDS: float = 0.01
const MAX_WAIT_SECONDS: float = 15.0
const PALETTE_PATH: String = "res://docs/art/praedoria.gpl"

var screen: MatchScreen
var layer: ParticleLayer
## Le masque des zones protégées, construit par ce test, rectangle par rectangle : un octet par pixel.
var protected_mask: PackedByteArray = PackedByteArray()
## L'écran des tests qui ne touchent qu'au calque (ils le vident avant de commencer) ; ceux qui changent
## la partie prennent un écran neuf (_use_fresh_screen). Monter un écran coûte plus que la plupart des
## tests de ce fichier.
var shared_screen: MatchScreen


func before_all() -> void:
	protected_mask = _mask_of_rects(ProtectedArea.rects())
	shared_screen = _new_screen(MatchScreen.NO_AI, 0.0, false)
	shared_screen.start_new_match(SEED)


func after_all() -> void:
	shared_screen.free()


func before_each() -> void:
	screen = shared_screen
	screen.animation_queue().time_scale = 0.0
	layer = screen.particle_layer()
	layer.clear()
	layer.set_process(false)


## Un écran neuf pour ce test, qui change la partie.
func _use_fresh_screen() -> void:
	screen = _new_screen(MatchScreen.NO_AI, 0.0)
	screen.start_new_match(SEED)
	layer = screen.particle_layer()
	layer.set_process(false)


func _new_screen(ai_index: int, time_scale: float, autofree: bool = true) -> MatchScreen:
	var created: MatchScreen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	created.ai_player_index = ai_index
	created.log_directory = ""
	created.animation_time_scale = time_scale
	if autofree:
		add_child_autofree(created)
	else:
		add_child(created)
	return created


## Les particules s'animent : l'échelle de temps n'est plus 0 (le calque avance quand le test le dit).
func _animate() -> void:
	screen.animation_queue().time_scale = AnimationSettings.TIME_SCALE


# --- Critère : elles ne cachent jamais une information --------------------------------------------------


## Chaque case de chaque carte du plateau (coût, portée, statuts, stats), commandants, emplacements et
## piles des deux joueurs, telle que l'écran la place, est protégée.
func test_every_information_cell_of_every_board_card_is_protected() -> void:
	var views: Array[CardView] = []
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var half: BoardHalf = screen.board_half(player_index)
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			views.append(half.commander_view(line))
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				views.append(half.slot_view(line, slot))
		views.append_array([half.deck_view(), half.discard_view()])
	assert_eq(views.size(), RulesConfig.PLAYER_COUNT * (2 * (RulesConfig.SLOTS_PER_LINE + 1) + 2))
	for view: CardView in views:
		var card_rect: Rect2i = _card_rect(view)
		for cell: Rect2i in ProtectedArea.card_cells():
			_assert_all_protected(Rect2i(card_rect.position + cell.position, cell.size), "%s, case %s" % [view.name, cell])


## T20 : une carte engagée se couche ; ses cases tournent avec elle et restent protégées, sur les
## commandants et les emplacements des deux joueurs (le deck et la défausse ne s'engagent jamais).
func test_the_cells_of_a_lying_card_are_protected_too() -> void:
	for row: int in ScreenLayout.ROW_TOPS.size():
		for column: int in RulesConfig.SLOTS_PER_LINE + 1:
			var slot: Vector2i = ScreenLayout.board_slot(row, column).position
			for cell: Rect2i in ProtectedArea.card_cells():
				var lying: Rect2i = ScreenLayout.lying_cell(cell)
				_assert_all_protected(Rect2i(slot + lying.position, lying.size), "rangée %d, colonne %d couchée, case %s" % [row, column, cell])


## T20 : les bulles d'une créature couchée montent de son illustration, couchée avec elle (à droite de la
## carte) ; ses plumes naissent de part et d'autre de la carte couchée.
func test_particles_follow_a_lying_card() -> void:
	_animate()
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	var slot: Rect2i = ScreenLayout.board_slot(2, 1)
	var lying := Rect2i(slot.position + ScreenLayout.LYING_CARD_IN_SLOT, ScreenLayout.LYING_CARD_SIZE)
	layer.on_moment(AnimationMoment.new(AnimationMoment.POISON_TICK, lying, frog, BATRACHIANS))
	var art: Rect2i = ScreenLayout.in_lying_card(ScreenLayout.MINI_ART)
	var art_on_screen := Rect2i(lying.position + art.position, art.size)
	assert_eq(art, Rect2i(18, 2, 36, 36), "l'illustration couchée, à droite de la carte")
	assert_eq(_count(Particle.Kind.BUBBLE), ParticleSettings.POISON_TICK_BUBBLES)
	for particle: Particle in layer.particles():
		assert_true(art_on_screen.has_point(Vector2i(particle.origin)), "née dans l'illustration couchée")
	layer.clear()
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	layer.on_moment(AnimationMoment.new(AnimationMoment.DEATH_START, lying, bird, BIRDS))
	var shaken: Rect2i = lying.grow(AnimationSettings.HIT_SHAKE_PIXELS)
	assert_gt(layer.particles().size(), 0)
	for particle: Particle in layer.particles():
		assert_false(shaken.has_point(particle.pixel_center()), "%s hors de la carte couchée qui tremble" % particle.pixel_center())


## La main, les compteurs, le bandeau de phase, l'en-tête, la zone de résolution et le panneau de droite,
## là où l'écran les affiche, sont protégés.
func test_the_hand_counters_bands_header_resolution_and_side_panel_are_protected() -> void:
	for view: CardView in screen.hand_views(screen.viewer_index):
		_assert_all_protected(_card_rect(view), "carte de la main")
		var lifted: Rect2i = _card_rect(view)
		lifted.position.y -= AnimationSettings.HOVER_LIFT_PIXELS
		_assert_all_protected(lifted, "carte de la main soulevée au survol")
	for player_index: int in RulesConfig.PLAYER_COUNT:
		_assert_all_protected(_rect_of(screen.counters(player_index)), "compteurs du joueur %d" % player_index)
	_assert_all_protected(ScreenLayout.PHASE_BAND, "bandeau de phase")
	_assert_all_protected(ScreenLayout.HEADER, "en-tête")
	_assert_all_protected(ScreenLayout.END_PHASE_BUTTON, "fin de phase")
	_assert_all_protected(ScreenLayout.INSTRUCTION_BOX, "consigne")
	_assert_all_protected(ScreenLayout.HELP_BOX, "aide")
	_assert_all_protected(ScreenLayout.LOG_BUTTON, "bouton du journal")
	_assert_all_protected(ScreenLayout.MENU_BUTTON, "bouton du menu")
	for upper_row: int in [0, 2]:
		_assert_all_protected(ScreenLayout.swap_button(upper_row), "bouton d'échange")
	_assert_all_protected(ScreenLayout.RESOLUTION_SLOT, "zone de résolution")
	_assert_all_protected(_rect_of(screen.side_panel()), "panneau de droite")


## Le masque de ProtectedArea est exactement l'union de ses rectangles (et hors de l'écran, tout est
## protégé).
func test_the_protected_mask_is_the_union_of_the_protected_rects() -> void:
	var screen_size: Vector2i = ScreenLayout.SCREEN_SIZE
	var mismatches: int = 0
	for y: int in screen_size.y:
		for x: int in screen_size.x:
			if ProtectedArea.is_protected(Vector2i(x, y)) != (protected_mask[y * screen_size.x + x] != 0):
				mismatches += 1
	assert_eq(mismatches, 0, "pixels où le masque et les rectangles diffèrent")
	for outside: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), screen_size, Vector2i(screen_size.x, 0)]:
		assert_true(ProtectedArea.is_protected(outside), "hors de l'écran : %s" % outside)


## Critère : des plumes et des bulles sur chaque carte du plateau, suivies image par image : aucun pixel
## dessiné ne tombe dans une zone protégée. Le test échoue si un seul pixel y tombe.
func test_no_particle_pixel_ever_lands_in_a_protected_rect() -> void:
	_animate()
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "faucon_pelerin"))
	for player_index: int in RulesConfig.PLAYER_COUNT:
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				var rect: Rect2i = _card_rect(screen.board_half(player_index).slot_view(line, slot))
				layer.on_moment(AnimationMoment.new(AnimationMoment.DEATH_START, rect, bird, player_index))
				layer.on_moment(AnimationMoment.new(AnimationMoment.POISON_TICK, rect, bird, player_index))
	assert_gt(layer.particles().size(), 0, "des particules sont nées")
	var drawn: int = 0
	var clipped: int = 0
	var landed: Array[Vector2i] = []
	for _step: int in ceili(WATCH_SECONDS / STEP_SECONDS):
		layer.advance(STEP_SECONDS)
		var pixels: Dictionary[Vector2i, Color] = layer.drawn_pixels()
		drawn += pixels.size()
		for pixel: Vector2i in pixels:
			if _is_in_protected_rect(pixel):
				landed.append(pixel)
		for particle: Particle in layer.particles():
			for pixel: Vector2i in ParticleLayer.sprite_pixels(particle):
				if _is_in_protected_rect(pixel):
					clipped += 1
	assert_gt(drawn, 0, "des pixels ont été dessinés")
	assert_gt(clipped, 0, "des particules sont passées sur des zones protégées (et y ont été coupées)")
	assert_eq(landed, [] as Array[Vector2i], "pixels de particule dans une zone protégée")


## Le calque des particules passe au-dessus du plateau, des mains et de la zone de résolution, mais
## sous les animations (les cartes qui volent, la carte touchée qui tremble, les chiffres), le panneau de
## droite, les fenêtres et la transition.
func test_the_particle_layer_is_above_the_board_and_below_the_animations_and_panels() -> void:
	var below: Array[Node] = [screen.resolution_zone(), screen.phase_bar(), screen.header()]
	for player_index: int in RulesConfig.PLAYER_COUNT:
		below.append_array([screen.board_half(player_index), screen.hand_row(player_index), screen.counters(player_index)])
	for node: Node in below:
		assert_true(layer.is_greater_than(node), "au-dessus de %s" % node.name)
	var above: Array[Node] = [
		screen.animator(), screen.side_panel(), screen.response_panel(), screen.attack_arrow(),
		screen.pre_combat_screen(), screen.screen_transition(),
	]
	for node: Node in above:
		assert_true(node.is_greater_than(layer), "sous %s" % node.name)
	assert_eq(layer.mouse_filter, Control.MOUSE_FILTER_IGNORE, "les clics passent au travers")


# --- Critère : elles restent sur la grille des pixels ----------------------------------------------------


## Critère : chaque particule se dessine comme une image de sa planche, telle quelle (mêmes pixels, mêmes
## couleurs), décalée d'un nombre entier de pixels : ni rotation, ni agrandissement, ni lissage. Le
## calque ne dessine rien d'autre.
func test_every_particle_is_an_unrotated_sheet_frame_at_a_whole_pixel() -> void:
	_animate()
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "faucon_pelerin"))
	var rect: Rect2i = _card_rect(screen.board_half(BIRDS).slot_view(Board.Line.FRONT, 1))
	layer.on_moment(AnimationMoment.new(AnimationMoment.DEATH_START, rect, bird, BIRDS))
	layer.on_moment(AnimationMoment.new(AnimationMoment.POISON_TICK, rect, bird, BIRDS))
	var checked: int = 0
	var deformed: Array[Vector2i] = []
	var strays: Array[Vector2i] = []
	for _step: int in ceili(WATCH_SECONDS / STEP_SECONDS):
		layer.advance(STEP_SECONDS)
		var all_sprites: Dictionary[Vector2i, Color] = {}
		for particle: Particle in layer.particles():
			var sprite: Dictionary[Vector2i, Color] = ParticleLayer.sprite_pixels(particle)
			if sprite.is_empty():
				continue
			var frame: ParticleSprites.Frame = _frame_of(particle)
			var corner: Vector2i = particle.top_left(frame.size)
			var expected: Dictionary[Vector2i, Color] = {}
			for index: int in frame.offsets.size():
				expected[corner + frame.offsets[index]] = frame.colors[index]
			if sprite != expected:
				deformed.append(corner)
			all_sprites.merge(sprite, true)
			checked += 1
		for pixel: Vector2i in layer.drawn_pixels():
			if not all_sprites.has(pixel):
				strays.append(pixel)
	assert_gt(checked, 0, "des particules vérifiées")
	assert_eq(deformed.slice(0, 10), [] as Array[Vector2i], "particules qui ne sont pas l'image de leur planche, décalée (%d)" % deformed.size())
	assert_eq(strays.slice(0, 10), [] as Array[Vector2i], "pixels dessinés qui ne viennent d'aucune particule (%d)" % strays.size())
	assert_eq(layer.position, Vector2.ZERO, "le calque est posé au pixel 0")
	assert_eq(layer.scale, Vector2.ONE, "sans agrandissement")
	assert_eq(layer.rotation, 0.0, "sans rotation")


## Une plume qui se balance change d'image (penchée, à plat), elle ne tourne pas ; une bulle éclate à la
## fin de sa vie.
func test_a_swaying_feather_changes_frame_and_a_bubble_pops_at_the_end() -> void:
	var feather := Particle.new()
	feather.kind = Particle.Kind.FEATHER
	feather.sway_hertz = 1.0
	feather.life = 10.0
	var frames: Dictionary[int, bool] = {}
	for step: int in 40:
		feather.age = step * 0.025
		frames[feather.frame_index()] = true
	assert_eq_deep(frames.keys().size(), ParticleSettings.FEATHER_FRAMES)
	var bubble := Particle.new()
	bubble.kind = Particle.Kind.BUBBLE
	bubble.life = 1.0
	bubble.bubble_frame = ParticleSettings.BUBBLE_BIG
	assert_eq(bubble.frame_index(), ParticleSettings.BUBBLE_BIG)
	bubble.age = bubble.life - ParticleSettings.BUBBLE_POP_SECONDS / 2.0
	assert_eq(bubble.frame_index(), ParticleSettings.BUBBLE_POP)


## Une particule est au même pixel au même âge, quel que soit le rythme des images.
func test_a_particle_is_at_the_same_pixel_at_the_same_age_whatever_the_frame_rate() -> void:
	_animate()
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "faucon_pelerin"))
	var rect: Rect2i = _card_rect(screen.board_half(BIRDS).slot_view(Board.Line.FRONT, 1))
	layer.on_moment(_impact(rect, bird, 2))
	var slow: Array[Vector2i] = []
	var fast: Array[Vector2i] = []
	for particle: Particle in layer.particles():
		var twin: Particle = _twin(particle)
		particle.age = 0.6
		slow.append(particle.pixel_center())
		for _step: int in 60:
			twin.age += 0.01
		fast.append(twin.pixel_center())
	assert_eq(slow, fast)


# --- Quand elles naissent ---------------------------------------------------------------------------------


## Un Oiseau blessé (des dégâts) perd FEATHERS_ON_HIT plumes ; tué, FEATHERS_ON_DEATH. Une autre race
## n'en perd pas ; un coup arrêté par la Défense non plus.
func test_only_a_wounded_or_killed_bird_loses_feathers() -> void:
	_animate()
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	var rect: Rect2i = _card_rect(screen.board_half(BIRDS).slot_view(Board.Line.FRONT, 0))
	layer.on_moment(_impact(rect, frog, 2))
	layer.on_moment(_impact(rect, bird, 0))
	layer.on_moment(AnimationMoment.new(AnimationMoment.BLOCKED, rect, bird, BIRDS))
	layer.on_moment(AnimationMoment.new(AnimationMoment.DEATH_START, rect, frog, BATRACHIANS))
	assert_eq(layer.particles().size(), 0, "ni grenouille, ni coup sans dégâts, ni coup arrêté")
	layer.on_moment(_impact(rect, bird, 1))
	assert_eq(_count(Particle.Kind.FEATHER), ParticleSettings.FEATHERS_ON_HIT, "un Oiseau blessé")
	layer.clear()
	layer.on_moment(AnimationMoment.new(AnimationMoment.DEATH_START, rect, bird, BIRDS))
	assert_eq(_count(Particle.Kind.FEATHER), ParticleSettings.FEATHERS_ON_DEATH, "un Oiseau tué")


## Les plumes naissent à côté de la carte touchée, hors de son tremblement (la carte qui tremble passe
## au-dessus des particules).
func test_feathers_are_born_beside_the_hit_card() -> void:
	_animate()
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	var rect: Rect2i = _card_rect(screen.board_half(BIRDS).slot_view(Board.Line.FRONT, 1))
	layer.on_moment(AnimationMoment.new(AnimationMoment.DEATH_START, rect, bird, BIRDS))
	var shaken: Rect2i = rect.grow(AnimationSettings.HIT_SHAKE_PIXELS)
	for particle: Particle in layer.particles():
		assert_false(shaken.has_point(particle.pixel_center()), "%s hors de la carte qui tremble" % particle.pixel_center())


## Le poison qui frappe fait monter POISON_TICK_BUBBLES bulles de l'illustration, une fois l'éclair vert
## passé ; le poison qui prend, POISON_APPLIED_BUBBLES. Une hémorragie, rien.
func test_poison_makes_bubbles_rise_after_its_flash() -> void:
	_animate()
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	var rect: Rect2i = _card_rect(screen.board_half(BATRACHIANS).slot_view(Board.Line.FRONT, 0))
	var bleeding := AnimationMoment.new(AnimationMoment.STATUS_APPLIED, rect, frog, BATRACHIANS)
	bleeding.event = &"entity_hemorrhaging"
	layer.on_moment(bleeding)
	assert_eq(layer.particles().size(), 0, "une hémorragie ne fait pas de bulles")
	layer.on_moment(AnimationMoment.new(AnimationMoment.POISON_TICK, rect, frog, BATRACHIANS))
	assert_eq(_count(Particle.Kind.BUBBLE), ParticleSettings.POISON_TICK_BUBBLES)
	layer.advance(ParticleSettings.POISON_TICK_DELAY / 2.0)
	assert_eq(layer.drawn_pixels().size(), 0, "rien pendant l'éclair vert")
	var spawn := Rect2i(rect.position + ParticleSettings.BUBBLE_SPAWN_IN_CARD.position, ParticleSettings.BUBBLE_SPAWN_IN_CARD.size)
	for particle: Particle in layer.particles():
		assert_true(spawn.has_point(Vector2i(particle.origin)), "née dans l'illustration")
	layer.advance(ParticleSettings.POISON_TICK_DELAY)
	assert_gt(layer.drawn_pixels().size(), 0, "les bulles montent")
	layer.clear()
	var poisoned := AnimationMoment.new(AnimationMoment.STATUS_APPLIED, rect, frog, BATRACHIANS)
	poisoned.event = &"entity_poisoned"
	layer.on_moment(poisoned)
	assert_eq(_count(Particle.Kind.BUBBLE), ParticleSettings.POISON_APPLIED_BUBBLES)


## Au repos, une créature empoisonnée laisse monter de loin en loin une petite bulle ; une créature saine,
## jamais.
func test_a_poisoned_creature_at_rest_bubbles_now_and_then() -> void:
	_use_fresh_screen()
	var game: Match = screen.game
	var sick := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	var healthy := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	game.state.players[BIRDS].board.place(sick, Board.Line.FRONT, 0)
	game.state.players[BIRDS].board.place(healthy, Board.Line.FRONT, 2)
	sick.poisoned = true
	screen.call("_refresh")
	_animate()
	var sick_rect: Rect2i = _card_rect(screen.board_half(BIRDS).slot_view(Board.Line.FRONT, 0))
	var spawn := Rect2i(sick_rect.position + ParticleSettings.BUBBLE_SPAWN_IN_CARD.position, ParticleSettings.BUBBLE_SPAWN_IN_CARD.size)
	var chances: int = 20
	var born: Dictionary[int, bool] = {}
	for _step: int in ceili(chances * ParticleSettings.REST_BUBBLE_SECONDS / STEP_SECONDS):
		layer.advance(STEP_SECONDS)
		for particle: Particle in layer.particles():
			assert_true(spawn.has_point(Vector2i(particle.origin)), "seule la créature empoisonnée fait des bulles")
			born[particle.get_instance_id()] = true
	assert_gt(born.size(), 0, "des bulles au repos")
	assert_lt(born.size(), chances, "de loin en loin")


## Au plus MAX_PARTICLES particules à la fois.
func test_there_are_never_more_than_max_particles() -> void:
	_animate()
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	var rect: Rect2i = _card_rect(screen.board_half(BIRDS).slot_view(Board.Line.FRONT, 1))
	for _index: int in ParticleSettings.MAX_PARTICLES:
		layer.on_moment(AnimationMoment.new(AnimationMoment.DEATH_START, rect, bird, BIRDS))
	assert_eq(layer.particles().size(), ParticleSettings.MAX_PARTICLES)


## Les particules meurent : passé leur vie, plus rien n'est dessiné.
func test_particles_die_and_leave_nothing() -> void:
	_animate()
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	var rect: Rect2i = _card_rect(screen.board_half(BIRDS).slot_view(Board.Line.FRONT, 1))
	layer.on_moment(AnimationMoment.new(AnimationMoment.DEATH_START, rect, bird, BIRDS))
	layer.on_moment(AnimationMoment.new(AnimationMoment.POISON_TICK, rect, bird, BIRDS))
	layer.advance(ParticleSettings.POISON_TICK_DELAY + ParticleSettings.BUBBLE_SPREAD_SECONDS + ParticleSettings.FEATHER_LIFE_MAX + ParticleSettings.BUBBLE_LIFE_MAX)
	assert_eq(layer.particles().size(), 0)
	assert_eq(layer.drawn_pixels().size(), 0)


## Une nouvelle partie efface les particules de la précédente.
func test_a_new_match_clears_the_particles() -> void:
	_use_fresh_screen()
	_animate()
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	var rect: Rect2i = _card_rect(screen.board_half(BIRDS).slot_view(Board.Line.FRONT, 1))
	layer.on_moment(AnimationMoment.new(AnimationMoment.DEATH_START, rect, bird, BIRDS))
	screen.start_new_match(SEED + 1)
	assert_eq(layer.particles().size(), 0)


# --- Avec la file d'animations ------------------------------------------------------------------------------


## À l'échelle de temps 0 (les tests de l'écran), un Oiseau blessé et tué ne fait naître aucune particule,
## et les images suivantes n'en dessinent aucune : rien ne coûte, rien ne reste.
func test_at_time_scale_0_nothing_is_born_nor_drawn() -> void:
	_use_fresh_screen()
	layer.set_process(true)
	var fighters: Array[CardInstance] = _bird_against_a_counter_attacking_guard()
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	assert_gt(fighters[0].damage, 0, "la Buse a été blessée")
	assert_eq(layer.particles().size(), 0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(layer.particles().size(), 0)
	assert_eq(layer.drawn_pixels().size(), 0)


## Les plumes partent du moment où la file anime le coup (moment_reached), pas de l'événement du
## moteur : la riposte qui blesse la Buse les fait naître quand elle s'anime.
func test_feathers_are_born_when_the_queue_animates_the_hit() -> void:
	_use_fresh_screen()
	layer.set_process(true)
	var fighters: Array[CardInstance] = _bird_against_a_counter_attacking_guard()
	screen.animation_queue().time_scale = 0.1
	var feathers_at_the_hit: Array[int] = []
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.name == AnimationMoment.IMPACT and moment.card == fighters[0]:
				feathers_at_the_hit.append(_count(Particle.Kind.FEATHER))
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	assert_eq(layer.particles().size(), 0, "rien quand le moteur résout l'attaque")
	for _step: int in ceili(MAX_WAIT_SECONDS / WAIT_STEP_SECONDS):
		if not screen.is_animating():
			break
		await wait_seconds(WAIT_STEP_SECONDS)
	assert_eq_deep(feathers_at_the_hit, [ParticleSettings.FEATHERS_ON_HIT] as Array[int])


# --- Couleurs ------------------------------------------------------------------------------------------------


## Les couleurs des réglages (la brume, l'image provisoire) viennent de la palette.
func test_every_color_of_the_settings_is_in_the_palette() -> void:
	var palette: Dictionary[int, bool] = _palette()
	var colors: Array[Color] = [ParticleSettings.PLACEHOLDER_COLOR]
	for water: Color in ParticleSettings.MIST_LIGHTER:
		colors.append_array([water, ParticleSettings.MIST_LIGHTER[water]])
	for color: Color in colors:
		assert_true(palette.has((color.r8 << 16) | (color.g8 << 8) | color.b8), "%s dans la palette" % color.to_html(false))
		assert_eq(color.a8, 255, "opaque")


# --- Outils ------------------------------------------------------------------------------------------------


## Les Oiseaux en phase de combat, une Buse Chasseresse au front 1 ; en face, une Salamandre Gardien
## (Contre-attaque) au front 1, qui arrête le coup et riposte. Renvoie la Buse et la Salamandre.
func _bird_against_a_counter_attacking_guard() -> Array[CardInstance]:
	var game: Match = screen.game
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	var guard := CardInstance.new(_card("res://data/deck_batrachians.csv", "salamandre_gardienne"))
	game.state.players[BATRACHIANS].board.place(guard, Board.Line.FRONT, 0)
	game.state.players[BATRACHIANS].hand.clear()
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	return [bird, guard]


func _impact(rect: Rect2i, card: CardInstance, amount: int) -> AnimationMoment:
	var moment := AnimationMoment.new(AnimationMoment.IMPACT, rect, card, BIRDS)
	moment.amount = amount
	return moment


func _count(kind: Particle.Kind) -> int:
	var count: int = 0
	for particle: Particle in layer.particles():
		if particle.kind == kind:
			count += 1
	return count


func _twin(particle: Particle) -> Particle:
	var twin := Particle.new()
	for property: String in ["kind", "origin", "velocity", "delay", "life", "sway_pixels", "sway_hertz", "sway_phase", "row", "bubble_frame"]:
		twin.set(property, particle.get(property))
	return twin


static func _frame_of(particle: Particle) -> ParticleSprites.Frame:
	if particle.kind == Particle.Kind.FEATHER:
		return ParticleSprites.frame(ParticleSettings.FEATHER_SHEET, ParticleSettings.FEATHER_FRAME_SIZE, particle.frame_index(), particle.row)
	return ParticleSprites.frame(ParticleSettings.BUBBLE_SHEET, ParticleSettings.BUBBLE_FRAME_SIZE, particle.frame_index())


## La carte (40×56) d'une vue du plateau, à l'écran.
static func _card_rect(view: CardView) -> Rect2i:
	return Rect2i(Vector2i(view.get_global_rect().position) + ScreenLayout.CARD_IN_SLOT, ScreenLayout.CARD_SIZE)


static func _rect_of(control: Control) -> Rect2i:
	var rect: Rect2 = control.get_global_rect()
	return Rect2i(Vector2i(rect.position.round()), Vector2i(rect.size.round()))


func _assert_all_protected(rect: Rect2i, what: String) -> void:
	assert_true(rect.has_area(), "%s : une zone" % what)
	var exposed: int = 0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if not ProtectedArea.is_protected(Vector2i(x, y)):
				exposed += 1
	assert_eq(exposed, 0, "%s %s : pixels non protégés" % [what, rect])


func _is_in_protected_rect(pixel: Vector2i) -> bool:
	var screen_size: Vector2i = ScreenLayout.SCREEN_SIZE
	if pixel.x < 0 or pixel.y < 0 or pixel.x >= screen_size.x or pixel.y >= screen_size.y:
		return true
	return protected_mask[pixel.y * screen_size.x + pixel.x] != 0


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


func _action_of(kind: MatchAction.Kind, card: CardInstance, target: CardInstance) -> MatchAction:
	for action: MatchAction in screen.picker.actions:
		if action.kind == kind and action.card == card and action.target == target:
			return action
	return null


static func _card(path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(path):
		if card.id == id:
			return card
	return null


static func _palette() -> Dictionary[int, bool]:
	var colors: Dictionary[int, bool] = {}
	for line: String in FileAccess.get_file_as_string(PALETTE_PATH).split("\n"):
		var fields: PackedStringArray = line.replace("\t", " ").strip_edges().split(" ", false)
		if fields.size() < 3 or not (fields[0].is_valid_int() and fields[1].is_valid_int() and fields[2].is_valid_int()):
			continue
		colors[(fields[0].to_int() << 16) | (fields[1].to_int() << 8) | fields[2].to_int()] = true
	return colors
