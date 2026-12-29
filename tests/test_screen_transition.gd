extends GutTest
## Les transitions entre les écrans (T19) : l'avant-combat qui laisse place au match, le match qui laisse
## place à la fenêtre de fin, une nouvelle partie. Une capture de l'écran se défait par blocs carrés
## alignés sur la grille ; le changement d'écran, lui, reste instantané et synchrone. Pendant la
## transition, aucune entrée ne passe ; une durée nulle (l'échelle de temps 0 des tests), et il n'y a
## pas de transition du tout.
##
## En headless, l'écran ne se capture pas : ces tests donnent eux-mêmes la capture (snapshot_source).

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
const SNAPSHOT_COLOR: Color = Color8(14, 12, 22)
const WAIT_STEP_SECONDS: float = 0.01
const MAX_WAIT_SECONDS: float = 15.0

var transition: ScreenTransition


func before_each() -> void:
	transition = ScreenTransition.new()
	transition.snapshot_source = _snapshot
	add_child_autofree(transition)
	transition.set_process(false)


## Une durée nulle : pas de transition, rien n'est dessiné, les entrées passent.
func test_a_zero_duration_makes_no_transition() -> void:
	transition.dissolve(0.0)
	assert_false(transition.is_active())
	assert_false(transition.visible)
	assert_eq(transition.mouse_filter, Control.MOUSE_FILTER_IGNORE)


## Sans capture possible (en headless, l'écran ne se capture pas), pas de transition.
func test_without_a_snapshot_there_is_no_transition() -> void:
	var headless := ScreenTransition.new()
	add_child_autofree(headless)
	headless.dissolve(1.0)
	assert_false(headless.is_active())
	assert_false(headless.visible)
	# Une capture vide (une fenêtre réduite, une lecture ratée) : pas de transition non plus.
	transition.snapshot_source = func() -> Image: return Image.new()
	transition.dissolve(1.0)
	assert_false(transition.is_active(), "capture vide")
	assert_eq(transition.mouse_filter, Control.MOUSE_FILTER_IGNORE, "capture vide : les entrées passent")


## La transition commence par la capture entière, par-dessus tout, et arrête les clics.
func test_a_transition_starts_with_the_whole_snapshot_and_stops_the_mouse() -> void:
	transition.dissolve(1.0)
	assert_true(transition.is_active())
	assert_true(transition.visible)
	assert_eq(transition.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(transition.step(), 0)
	# Une comparaison directe : assert_eq écrirait les deux images octet par octet dans son message.
	assert_true(transition.shown_image().get_data() == _snapshot().get_data(), "toute la capture")


## Critère, sur la grille : à chaque palier, chaque bloc de TRANSITION_BLOCK pixels, aligné sur la grille,
## est entier (la capture) ou vide ; les blocs vides ne font qu'augmenter, palier après palier, jusqu'à la
## fin. Chaque pixel est opaque ou transparent, jamais à demi.
func test_the_snapshot_comes_apart_in_whole_grid_aligned_blocks() -> void:
	var duration: float = 1.0
	transition.dissolve(duration)
	var steps: int = ParticleSettings.TRANSITION_STEPS
	var previous_gone: int = 0
	var seen_steps: Dictionary[int, bool] = {}
	for frame: int in 60:
		transition.advance(duration / 60.0)
		if not transition.is_active():
			break
		# L'image ne change qu'avec le palier : chacun est vérifié une fois.
		if seen_steps.has(transition.step()):
			continue
		seen_steps[transition.step()] = true
		var gone: int = _check_blocks(transition.shown_image())
		assert_gte(gone, previous_gone, "les blocs défaits ne reviennent pas")
		previous_gone = gone
	assert_false(transition.is_active(), "la transition finit")
	assert_eq(seen_steps.size(), steps, "tous les paliers, chacun à son tour")


## Une image lente qui saute des paliers défait aussi les blocs des paliers sautés.
func test_a_slow_frame_skipping_steps_still_removes_their_blocks() -> void:
	transition.dissolve(1.0)
	transition.advance(0.99)
	var block: int = ParticleSettings.TRANSITION_BLOCK
	var block_steps: PackedInt32Array = ScreenTransition.block_steps()
	var columns: int = ceili(float(ScreenLayout.SCREEN_SIZE.x) / block)
	var image: Image = transition.shown_image()
	var wrong: Array[Vector2i] = []
	for index: int in block_steps.size():
		var corner := Vector2i(index % columns, index / columns) * block
		var gone: bool = image.get_pixelv(corner).a8 == 0
		if gone != (block_steps[index] <= transition.step()):
			wrong.append(corner)
	assert_eq(wrong, [] as Array[Vector2i], "blocs mal défaits (leur coin)")


## L'ordre des blocs : une diagonale tramée, du haut à gauche (les premiers) vers le bas à droite (les
## derniers) ; chaque palier défait des blocs.
func test_the_blocks_go_from_top_left_to_bottom_right() -> void:
	var block_steps: PackedInt32Array = ScreenTransition.block_steps()
	var steps: int = ParticleSettings.TRANSITION_STEPS
	var used: Dictionary[int, bool] = {}
	for value: int in block_steps:
		assert_between(value, 1, steps)
		used[value] = true
	assert_eq(used.size(), steps, "chaque palier défait des blocs")
	assert_lt(block_steps[0], block_steps[block_steps.size() - 1], "le haut à gauche avant le bas à droite")


## La transition finit au bout de sa durée : plus rien n'est dessiné, les entrées passent.
func test_the_transition_ends_after_its_duration() -> void:
	transition.dissolve(0.5)
	transition.advance(0.5)
	assert_false(transition.is_active())
	assert_false(transition.visible)
	assert_eq(transition.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(transition.step(), -1)


## Critère : pendant la transition, aucune entrée (clic, touche) n'atteint le reste de l'écran ; une fois
## finie, elles passent. La sonde est avant la transition dans l'arbre : elle reçoit les entrées après
## elle.
func test_input_is_blocked_during_the_transition() -> void:
	var holder := Control.new()
	add_child_autofree(holder)
	var probe_script := GDScript.new()
	probe_script.source_code = "extends Node\nvar received: int = 0\nfunc _input(_event: InputEvent) -> void:\n\treceived += 1\n"
	probe_script.reload()
	var probe: Node = probe_script.new() as Node
	holder.add_child(probe)
	var blocking := ScreenTransition.new()
	blocking.snapshot_source = _snapshot
	holder.add_child(blocking)
	blocking.set_process(false)
	blocking.dissolve(1.0)
	assert_eq(blocking.mouse_filter, Control.MOUSE_FILTER_STOP, "la transition arrête la souris")
	_click_at(Vector2(100, 100))
	_press_escape()
	assert_eq(probe.get("received"), 0, "ni le clic ni la touche ne sont passés")
	blocking.advance(1.0)
	_click_at(Vector2(100, 100))
	_press_escape()
	assert_eq(probe.get("received"), 3, "après la transition, le clic (appui, relâche) et la touche passent")


# --- Sur l'écran ----------------------------------------------------------------------------------------


## À l'échelle de temps 0 (les tests de l'écran), « Lancer le combat » lance le match tout de suite, sans
## transition.
func test_at_time_scale_0_launching_the_combat_has_no_transition() -> void:
	var screen: MatchScreen = _new_screen(BIRDS, 0.0)
	screen.screen_transition().snapshot_source = _snapshot
	screen.start_new_match(SEED)
	screen.pre_combat_screen().launch()
	assert_false(screen.screen_transition().is_active())
	assert_false(screen.pre_combat_screen().visible)
	assert_ne(screen.game.state.phase, MatchState.Phase.NOT_STARTED, "le match a commencé")


## Avec une capture et une échelle de temps non nulle : « Lancer le combat » lance le match aussitôt
## (synchrone), et l'avant-combat capturé se défait par-dessus tout l'écran, entrées arrêtées.
func test_launching_the_combat_dissolves_the_pre_combat_screen_over_the_match() -> void:
	var screen: MatchScreen = _new_screen(BIRDS, AnimationSettings.TIME_SCALE)
	screen.screen_transition().snapshot_source = _snapshot
	screen.start_new_match(SEED)
	assert_false(screen.screen_transition().is_active(), "rien avant le lancement")
	screen.pre_combat_screen().launch()
	assert_ne(screen.game.state.phase, MatchState.Phase.NOT_STARTED, "le match a commencé tout de suite")
	assert_false(screen.pre_combat_screen().visible)
	assert_true(screen.screen_transition().is_active(), "la transition se défait")
	assert_eq(screen.screen_transition().mouse_filter, Control.MOUSE_FILTER_STOP)
	_assert_on_top_of_everything(screen)


## « Nouvelle partie » : la partie suivante est montée aussitôt, sous la transition.
func test_a_new_match_starts_at_once_under_the_transition() -> void:
	var screen: MatchScreen = _new_screen(MatchScreen.NO_AI, AnimationSettings.TIME_SCALE)
	screen.screen_transition().snapshot_source = _snapshot
	screen.start_new_match(SEED)
	var previous: Match = screen.game
	screen.call("_on_new_match_pressed")
	assert_ne(screen.game, previous, "une nouvelle partie")
	assert_true(screen.screen_transition().is_active())


## La fin du match : la fenêtre de fin attend la fin des animations ; elle s'ouvre alors, sous la
## transition qui commence au même instant.
func test_the_end_panel_opens_under_a_transition_once_the_animations_are_over() -> void:
	var screen: MatchScreen = _new_screen(MatchScreen.NO_AI, 0.0)
	screen.screen_transition().snapshot_source = _snapshot
	screen.start_new_match(SEED)
	var game: Match = screen.game
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	game.state.players[BATRACHIANS].board.place(frog, Board.Line.FRONT, 0)
	frog.damage = game.max_hp_of(frog) - 1
	game.state.players[BATRACHIANS].hand.clear()
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	var objective: Objective = game.objective_of(BIRDS)
	objective.counter = objective.threshold - 1
	screen.animation_queue().time_scale = 0.1
	var at_idle: Array[bool] = []
	screen.animation_queue().idle.connect(
		func() -> void: at_idle.append_array([screen.is_end_panel_open(), screen.screen_transition().is_active()])
	)
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.ATTACK and action.card == bird and action.target == frog:
			screen.perform(action)
			break
	assert_true(game.state.is_over(), "le coup a fini le match")
	assert_false(screen.screen_transition().is_active(), "pas de transition pendant les animations")
	for _step: int in ceili(MAX_WAIT_SECONDS / WAIT_STEP_SECONDS):
		if not screen.is_animating():
			break
		await wait_seconds(WAIT_STEP_SECONDS)
	assert_eq_deep(at_idle.slice(0, 2), [true, true] as Array[bool])


# --- Outils ------------------------------------------------------------------------------------------------


func _new_screen(ai_index: int, time_scale: float) -> MatchScreen:
	var created: MatchScreen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	created.ai_player_index = ai_index
	created.log_directory = ""
	created.animation_time_scale = time_scale
	add_child_autofree(created)
	return created


## Une capture de l'écran : une image unie, à la taille de l'écran.
func _snapshot() -> Image:
	var image := Image.create(ScreenLayout.SCREEN_SIZE.x, ScreenLayout.SCREEN_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(SNAPSHOT_COLOR)
	return image


## Vérifie que chaque bloc aligné est entier ou vide, et que chaque pixel est opaque ou transparent ;
## renvoie le nombre de blocs vides.
func _check_blocks(image: Image) -> int:
	var block: int = ParticleSettings.TRANSITION_BLOCK
	var gone: int = 0
	for top: int in range(0, ScreenLayout.SCREEN_SIZE.y, block):
		for left: int in range(0, ScreenLayout.SCREEN_SIZE.x, block):
			var alphas: Dictionary[int, bool] = {}
			for y: int in range(top, mini(top + block, ScreenLayout.SCREEN_SIZE.y)):
				for x: int in range(left, mini(left + block, ScreenLayout.SCREEN_SIZE.x)):
					alphas[image.get_pixel(x, y).a8] = true
			if alphas.size() != 1 or not (alphas.has(0) or alphas.has(255)):
				fail_test("bloc (%d, %d) : alphas %s" % [left, top, alphas.keys()])
			elif alphas.has(0):
				gone += 1
	return gone


## La transition est devant tout ce que l'écran affiche.
func _assert_on_top_of_everything(screen: MatchScreen) -> void:
	for child: Node in screen.get_children():
		if child is CanvasItem and child != screen.screen_transition():
			assert_true(screen.screen_transition().is_greater_than(child), "devant %s" % child.name)


func _press_escape() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)


func _click_at(where: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = where
		click.global_position = where
		get_viewport().push_input(click, true)


static func _card(path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(path):
		if card.id == id:
			return card
	return null
