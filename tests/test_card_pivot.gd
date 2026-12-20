extends GutTest
## T23 : la carte qui se couche et se redresse. Une carte (ou un commandant) qui s'engage pivote d'un quart
## de tour dans le sens horaire jusqu'à être couchée ; qui se dégage, dans l'autre sens jusqu'à être debout.
## Le pivot passe par la file d'animations, au moment de l'événement qui engage ou dégage ; au début du
## tour, toutes les cartes du joueur se redressent ensemble. Ses angles et sa durée viennent
## d'AnimationSettings ; à l'échelle de temps 0, il est fini dès l'action jouée, avec les mêmes moments.
##
## La première partie teste la vue seule (CardView) ; la seconde, l'écran du match, en temps réel à une
## échelle réduite (TIME_SCALE), comme tests/test_match_screen_animations.gd.

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
const TIME_SCALE: float = 0.5
const WAIT_STEP_SECONDS: float = 0.01
const MAX_WAIT_SECONDS: float = 15.0
const MAX_ACTIONS: int = 200
## Le pivot de la vue seule : assez long pour que plusieurs images le montrent, même lentes.
const PIVOT_TEST_SECONDS: float = 1.0

var glossary: CardGlossary
var fixture: MatchFixture
var screen: MatchScreen
var performed: Array[MatchAction] = []
## Ce que voit chaque image affichée, pendant un enregistrement (_record_each_frame).
var _frames: Array[Callable] = []


func before_all() -> void:
	var factory := MatchFactory.new()
	assert_not_null(factory.create_poc(SEED), ", ".join(factory.errors))
	glossary = CardGlossary.new()
	glossary.set_data(factory.traits, factory.races, factory.allegiances)


func before_each() -> void:
	fixture = MatchFixture.new()
	performed.clear()
	screen = null


func after_each() -> void:
	for watcher: Callable in _frames:
		if get_tree().process_frame.is_connected(watcher):
			get_tree().process_frame.disconnect(watcher)
	_frames.clear()


# --- La vue : angles, sens, durée -------------------------------------------------------------------------


## Critère : les angles et la durée du pivot viennent des réglages. Il passe par PIVOT_STEPS images
## intermédiaires à angles égaux, chacune tenue autant, puis se pose à l'angle droit ; assez court pour ne
## pas ralentir le jeu, et pas plus long que la flèche pendant laquelle l'attaquant se couche.
func test_the_pivot_angles_and_duration_come_from_the_settings() -> void:
	var steps: int = AnimationSettings.PIVOT_STEPS
	assert_gt(steps, 0)
	var seen: Array[float] = []
	for index: int in 1000:
		var angle: float = CardView.pivot_angle(index / 1000.0, 0.0, ScreenLayout.LYING_DEGREES)
		if seen.is_empty() or seen[-1] != angle:
			seen.append(angle)
	seen.append(CardView.pivot_angle(1.0, 0.0, ScreenLayout.LYING_DEGREES))
	var expected: Array[float] = []
	for image: int in range(1, steps + 1):
		expected.append(ScreenLayout.LYING_DEGREES * image / (steps + 1))
	expected.append(ScreenLayout.LYING_DEGREES)
	assert_eq(seen, expected, "les images intermédiaires, puis couchée")
	assert_eq(CardView.pivot_angle(0.0, ScreenLayout.LYING_DEGREES, 0.0), ScreenLayout.LYING_DEGREES * steps / (steps + 1), "et à rebours")
	assert_eq(CardView.pivot_angle(1.0, ScreenLayout.LYING_DEGREES, 0.0), 0.0)
	for image: int in steps:
		var held: float = CardView.pivot_angle((image + 0.5) / steps, 0.0, ScreenLayout.LYING_DEGREES)
		assert_eq(held, expected[image], "l'image %d est tenue 1/%d de la durée" % [image + 1, steps])
	assert_between(AnimationSettings.PIVOT_SECONDS, 0.1, 0.2, "le pivot se voit sans ralentir le jeu")
	assert_true(AnimationSettings.PIVOT_SECONDS <= AnimationSettings.ARROW_SECONDS, "l'attaquant est couché avant de bondir")


## Le pivot tourne autour du centre de l'emplacement, dans le sens horaire (l'axe des x de la carte part
## vers le bas de l'écran) ; debout et couchée, ce sont les dessins exacts de T20.
func test_the_pivot_turns_clockwise_around_the_centre_of_the_slot() -> void:
	assert_eq(ScreenLayout.turn_transform(0.0), Transform2D.IDENTITY)
	assert_eq(ScreenLayout.turn_transform(ScreenLayout.LYING_DEGREES), ScreenLayout.lying_transform())
	var center: Vector2 = Vector2(ScreenLayout.SLOT_SIZE) / 2.0
	for degrees: float in [22.5, 45.0, 67.5]:
		var turn: Transform2D = ScreenLayout.turn_transform(degrees)
		assert_almost_eq(turn * center, center, Vector2(0.001, 0.001), "%s° : autour du centre" % degrees)
		assert_gt(turn.x.y, 0.0, "%s° : sens horaire" % degrees)
		assert_almost_eq(rad_to_deg(turn.get_rotation()), degrees, 0.001)


## Critère : une carte qui s'engage pivote dans le sens horaire, de debout à couchée, par les angles des
## réglages ; son rectangle (survol, clic, flèche, particules) est déjà celui de la carte couchée.
func test_a_card_that_taps_pivots_clockwise_until_it_lies() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = _shown_in_play(frog)
	frog.tapped = true
	view.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
	view.pivot(PIVOT_TEST_SECONDS)
	assert_true(view.is_pivoting())
	assert_eq(view.turn_degrees(), 0.0, "il part de debout")
	assert_eq(view.card_rect(), Rect2i(ScreenLayout.LYING_CARD_IN_SLOT, ScreenLayout.LYING_CARD_SIZE), "le rectangle final")
	var angles: Array[float] = await _angles_until_still(view)
	assert_true(_is_monotonic(angles, 1.0), "toujours dans le même sens : %s" % str(angles))
	assert_true(angles.any(func(angle: float) -> bool: return angle > 0.0 and angle < ScreenLayout.LYING_DEGREES), str(angles))
	assert_eq(view.turn_degrees(), ScreenLayout.LYING_DEGREES, "puis couchée")
	assert_true(view.is_lying())


## Critère : une carte qui se dégage pivote dans l'autre sens, de couchée à debout.
func test_a_card_that_untaps_pivots_counterclockwise_until_it_stands() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.tapped = true
	var view: CardView = _shown_in_play(frog)
	frog.tapped = false
	view.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
	view.pivot(PIVOT_TEST_SECONDS)
	assert_eq(view.turn_degrees(), ScreenLayout.LYING_DEGREES, "elle part de couchée")
	var angles: Array[float] = await _angles_until_still(view)
	assert_true(_is_monotonic(angles, -1.0), "toujours dans le même sens : %s" % str(angles))
	assert_true(angles.any(func(angle: float) -> bool: return angle > 0.0 and angle < ScreenLayout.LYING_DEGREES), str(angles))
	assert_eq(view.turn_degrees(), 0.0, "puis debout")


## L'écran redonne à la vue la même carte (une autre image du match) : le pivot continue. Une autre carte,
## ou une place vide, l'arrête : la vue montre aussitôt l'état de ce qu'elle affiche. Un commandant est le
## même d'une image à l'autre (chaque image a sa copie).
func test_the_pivot_goes_on_while_the_slot_shows_the_same_card() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.tapped = true
	var view: CardView = _shown_in_play(frog)
	view.pivot(1.0)
	view.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
	assert_true(view.is_pivoting(), "la même carte : le pivot continue")
	var other := fixture.put_card(fixture.first, "salamandre_gardienne", Board.Line.FRONT, 1)
	view.show_card(fixture.game, other, fixture.game.owner_index_of(other), true)
	assert_false(view.is_pivoting(), "une autre carte : il s'arrête")
	assert_eq(view.turn_degrees(), 0.0, "elle est debout, comme son état")
	view.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
	view.pivot(1.0)
	view.show_empty("")
	assert_false(view.is_pivoting(), "une place vide : il s'arrête")
	var with_commanders := MatchFixture.new("", [], true)
	var commander: Commander = with_commanders.first.commander_on(Board.Line.FRONT)
	commander.tapped = true
	view.show_commander(commander, Board.Line.FRONT, MatchFixture.FIRST_PLAYER)
	view.pivot(1.0)
	var copy := Commander.new(commander.data)
	copy.tapped = true
	view.show_commander(copy, Board.Line.FRONT, MatchFixture.FIRST_PLAYER)
	assert_true(view.is_pivoting(), "la copie du même commandant : le pivot continue")


## Critère : à durée nulle (les tests de l'écran), le pivot est fini aussitôt.
func test_a_zero_duration_pivot_is_over_at_once() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.tapped = true
	var view: CardView = _shown_in_play(frog)
	view.pivot(0.0)
	assert_false(view.is_pivoting())
	assert_eq(view.turn_degrees(), ScreenLayout.LYING_DEGREES)


# --- L'écran du match --------------------------------------------------------------------------------------


## Critère : l'attaquant qui s'engage pivote dans le sens horaire jusqu'à être couché. Il se couche pendant
## que la flèche s'allonge (l'étape attack_declared commence pendant son pivot : l'attaque ne dure pas plus
## qu'avant), et il est couché quand il bondit.
func test_an_attacker_lies_down_while_its_arrow_grows() -> void:
	_open_screen(TIME_SCALE)
	await _until_idle()
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_frog()
	var bird_view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	var angles: Array[float] = []
	_record_each_frame(func() -> void:
		if bird_view.card == fighters[0]:
			angles.append(bird_view.turn_degrees())
	)
	var pivoting_when_aimed: Array[bool] = []
	screen.animation_queue().step_started.connect(func(step: AnimationStep) -> void:
		if step.event == &"attack_declared":
			pivoting_when_aimed.append(bird_view.is_pivoting())
	)
	var moments: Array[AnimationMoment] = _moments()
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	await _until_idle()
	assert_eq(pivoting_when_aimed, [true] as Array[bool], "la flèche part pendant le pivot")
	assert_true(_is_monotonic(angles, 1.0), str(angles))
	assert_true(angles.any(func(angle: float) -> bool: return angle > 0.0 and angle < ScreenLayout.LYING_DEGREES), str(angles))
	assert_eq(angles[-1] if not angles.is_empty() else -1.0, ScreenLayout.LYING_DEGREES)
	var names: Array[StringName] = _names(moments)
	var tapped: int = names.find(AnimationMoment.CARD_TAPPED)
	assert_true(tapped >= 0 and tapped < names.find(AnimationMoment.ATTACK_LUNGE), str(names))
	if tapped >= 0:
		var slot := Vector2i(bird_view.get_global_rect().position)
		assert_eq(moments[tapped].rect, Rect2i(slot + ScreenLayout.LYING_CARD_IN_SLOT, ScreenLayout.LYING_CARD_SIZE), "la carte couchée")
		assert_same(moments[tapped].card, fighters[0])
		assert_eq(moments[tapped].player_index, BIRDS)


## Critère : au début du tour, les cartes engagées du joueur (créatures et commandant) se redressent toutes
## en même temps : un seul pivot, au même instant, dans la première étape de dégagement ; les suivantes
## n'attendent rien. Pendant ce temps, aucune action du joueur n'atteint le moteur.
func test_at_the_start_of_the_turn_all_tapped_cards_stand_up_together() -> void:
	_open_screen(TIME_SCALE)
	await _until_idle()
	var tapped_views: Array[CardView] = _tap_batrachians()
	var frames_of_moments: Array[int] = []
	screen.animation_queue().moment_reached.connect(func(moment: AnimationMoment) -> void:
		if moment.name == AnimationMoment.CARD_UNTAPPED:
			frames_of_moments.append(Engine.get_process_frames())
	)
	var untap_steps: Array[Array] = []
	screen.animation_queue().step_started.connect(func(step: AnimationStep) -> void:
		if MatchAnimator.UNTAP_EVENTS.has(step.event):
			untap_steps.append([Engine.get_process_frames(), -1])
	)
	screen.animation_queue().step_finished.connect(func(step: AnimationStep) -> void:
		if MatchAnimator.UNTAP_EVENTS.has(step.event) and not untap_steps.is_empty():
			untap_steps[-1][1] = Engine.get_process_frames()
	)
	var most_at_once: Array[int] = [0]
	var played_while_pivoting: Array[int] = [0]
	var offered_while_pivoting: Array[int] = [0]
	_record_each_frame(func() -> void:
		var pivoting: int = tapped_views.filter(func(view: CardView) -> bool: return view.is_pivoting()).size()
		most_at_once[0] = maxi(most_at_once[0], pivoting)
		if pivoting > 0:
			offered_while_pivoting[0] += screen.picker.actions.size()
			var count: int = performed.size()
			for action: MatchAction in ActionCatalog.legal_actions(screen.game, BATRACHIANS):
				screen.perform(action)
			played_while_pivoting[0] += performed.size() - count
	)
	await _end_the_birds_turn()
	assert_eq(frames_of_moments.size(), tapped_views.size(), "chaque carte engagée s'est dégagée")
	assert_eq(_distinct(frames_of_moments).size(), 1, "toutes au même instant : %s" % str(frames_of_moments))
	assert_eq(most_at_once[0], tapped_views.size(), "toutes pivotent ensemble")
	assert_eq(untap_steps.size(), tapped_views.size())
	if untap_steps.size() == tapped_views.size():
		assert_gt(untap_steps[0][1], untap_steps[0][0], "la première étape montre le pivot")
		for index: int in range(1, untap_steps.size()):
			assert_eq(untap_steps[index][0], untap_steps[index][1], "l'étape %d n'attend rien" % index)
			assert_eq(untap_steps[index][1], untap_steps[0][1], "elle finit avec la première")
	assert_eq(played_while_pivoting[0], 0, "aucune action pendant le pivot")
	assert_eq(offered_while_pivoting[0], 0, "aucune action proposée pendant le pivot")
	for view: CardView in tapped_views:
		assert_false(view.is_lying(), "debout")
		assert_eq(view.turn_degrees(), 0.0)


## Critère : une carte qui se dégage pivote dans l'autre sens (au début du tour, de couchée à debout).
func test_a_card_that_untaps_on_screen_pivots_counterclockwise() -> void:
	_open_screen(TIME_SCALE)
	await _until_idle()
	var frog_view: CardView = _tap_batrachians()[0]
	var angles: Array[float] = []
	_record_each_frame(func() -> void: angles.append(frog_view.turn_degrees()))
	await _end_the_birds_turn()
	assert_true(_is_monotonic(angles, -1.0), str(angles))
	assert_true(angles.any(func(angle: float) -> bool: return angle > 0.0 and angle < ScreenLayout.LYING_DEGREES), str(angles))
	assert_eq(angles[0] if not angles.is_empty() else -1.0, ScreenLayout.LYING_DEGREES, "couchée d'abord")
	assert_eq(angles[-1] if not angles.is_empty() else -1.0, 0.0, "debout à la fin")


## Critère : les tests de l'écran tournent avec des durées nulles. À l'échelle 0, les mêmes moments, dans
## le même ordre, qu'à vitesse réelle (l'attaquant s'engage, puis les cartes des Batraciens se dégagent au
## début de leur tour) ; dès l'action jouée, plus rien ne pivote et chaque carte est à son angle.
func test_the_pivot_moments_are_the_same_with_zero_durations() -> void:
	var timed: Array[String] = await _moments_of_a_tap_and_an_untap(TIME_SCALE)
	var instant: Array[String] = await _moments_of_a_tap_and_an_untap(0.0)
	assert_true(timed.any(func(line: String) -> bool: return line.begins_with(AnimationMoment.CARD_TAPPED)), str(timed))
	assert_true(timed.any(func(line: String) -> bool: return line.begins_with(AnimationMoment.CARD_UNTAPPED)), str(timed))
	assert_eq_deep(instant, timed)


## Une créature qui change de ligne s'engage à sa place d'avant (le moteur l'a déjà déplacée) : elle s'y
## couche, puis glisse couchée jusqu'à sa nouvelle place, sans réapparaître debout ni en double.
func test_a_creature_that_changes_line_lies_down_then_glides() -> void:
	_open_screen(0.0)
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	var mover := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	batrachians.board.place(mover, Board.Line.FRONT, 1)
	batrachians.board.place(CardInstance.new(_card("res://data/deck_batrachians.csv", "salamandre_gardienne")), Board.Line.FRONT, 2)
	await _advance_to(BATRACHIANS, MatchState.Phase.COMBAT)
	screen.animation_queue().time_scale = TIME_SCALE
	var action: MatchAction = null
	for legal: MatchAction in ActionCatalog.legal_actions(screen.game, BATRACHIANS):
		if legal.kind == MatchAction.Kind.CHANGE_LINE and legal.card == mover:
			action = legal
	assert_not_null(action)
	if action == null:
		return
	var old_view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 1)
	var new_view: CardView = screen.slot_view(BATRACHIANS, action.place.line, action.place.slot)
	# Image par image : combien d'emplacements la montrent, debout ou non, et combien d'images elle glisse
	# (aucun emplacement ne la montre, sa copie vole).
	var shown_twice: Array[int] = [0]
	var shown_standing: Array[int] = [0]
	var gliding: Array[int] = [0]
	_record_each_frame(func() -> void:
		var showing: Array = [old_view, new_view].filter(func(view: CardView) -> bool: return view.card == mover)
		shown_twice[0] += 1 if showing.size() > 1 else 0
		shown_standing[0] += showing.filter(func(view: CardView) -> bool: return not view.is_lying()).size()
		gliding[0] += 1 if showing.is_empty() and screen.animator().flying_count() > 0 else 0
	)
	var moments: Array[AnimationMoment] = _moments()
	var lying_where_it_was: Array[bool] = []
	screen.animation_queue().step_finished.connect(func(step: AnimationStep) -> void:
		if step.event == &"entity_tapped":
			lying_where_it_was.append(old_view.card == mover and old_view.is_lying() and new_view.card != mover)
	)
	screen.perform(action)
	await _until_idle()
	var tapped: Array[AnimationMoment] = moments.filter(func(moment: AnimationMoment) -> bool: return moment.name == AnimationMoment.CARD_TAPPED)
	assert_eq(tapped.size(), 1)
	if tapped.size() == 1:
		var slot := Vector2i(old_view.get_global_rect().position)
		assert_eq(tapped[0].rect, Rect2i(slot + ScreenLayout.LYING_CARD_IN_SLOT, ScreenLayout.LYING_CARD_SIZE), "le pivot, à sa place d'avant")
	assert_eq(lying_where_it_was, [true] as Array[bool], "couchée à sa place d'avant, pas encore à la nouvelle")
	assert_gt(gliding[0], 0, "puis elle glisse")
	assert_eq(shown_twice[0], 0, "jamais en double")
	assert_eq(shown_standing[0], 0, "jamais debout une fois l'action jouée")
	assert_null(old_view.card, "sa place d'avant est vide")
	assert_same(new_view.card, mover)
	assert_true(new_view.is_lying(), "couchée à sa nouvelle place")


## Une carte qui s'engage et meurt dans la même action (le Troubadour paie son dernier PV) : les animations
## suivent l'ordre du moteur. Elle se couche, perd son PV, meurt couchée ; puis la créature adverse que son
## effet engage se couche à son tour.
func test_a_card_that_taps_and_dies_in_the_same_action_animates_in_the_engine_order() -> void:
	_open_screen(0.0)
	await _advance_to(BATRACHIANS, MatchState.Phase.MAIN)
	var game: Match = screen.game
	var troubadour := CardInstance.new(_card("res://data/deck_batrachians.csv", "troubadour_batracien"))
	game.state.players[BATRACHIANS].board.place(troubadour, Board.Line.FRONT, 1)
	troubadour.damage = game.max_hp_of(troubadour) - 1
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 1)
	screen.call("_refresh")
	screen.animation_queue().time_scale = TIME_SCALE
	var moments: Array[AnimationMoment] = _moments()
	for action: MatchAction in ActionCatalog.legal_actions(game, BATRACHIANS):
		if action.kind == MatchAction.Kind.ACTIVATE and action.card == troubadour:
			screen.perform(action)
			break
	await _until_idle()
	var story: Array[String] = []
	for moment: AnimationMoment in moments:
		if moment.name in [AnimationMoment.CARD_TAPPED, AnimationMoment.IMPACT, AnimationMoment.DEATH_START]:
			story.append("%s %s %s" % [moment.name, moment.card.data.id if moment.card != null else "-", moment.rect.size])
	var lying: Vector2i = ScreenLayout.LYING_CARD_SIZE
	assert_eq(story, [
		"card_tapped troubadour_batracien %s" % lying, "impact troubadour_batracien %s" % lying,
		"death_start troubadour_batracien %s" % lying, "card_tapped buse_chasseresse %s" % lying,
	] as Array[String])
	assert_true(screen.slot_view(BIRDS, Board.Line.FRONT, 1).is_lying(), "la Buse est couchée")


## Un commandant activé se couche (son pivot), puis clignote et produit son effet.
func test_an_activated_commander_lies_down_then_flashes() -> void:
	_open_screen(0.0)
	await _advance_to(BATRACHIANS, MatchState.Phase.MAIN)
	screen.animation_queue().time_scale = TIME_SCALE
	var moments: Array[AnimationMoment] = _moments()
	var action: MatchAction = null
	for legal: MatchAction in ActionCatalog.legal_actions(screen.game, BATRACHIANS):
		if legal.kind == MatchAction.Kind.ACTIVATE_COMMANDER and action == null:
			action = legal
	assert_not_null(action)
	if action == null:
		return
	screen.perform(action)
	await _until_idle()
	var names: Array[StringName] = _names(moments)
	var tapped: int = names.find(AnimationMoment.CARD_TAPPED)
	assert_true(tapped >= 0 and tapped < names.find(AnimationMoment.COMMANDER_ACTIVATED), str(names))
	if tapped >= 0:
		assert_null(moments[tapped].card, "un commandant n'est pas une carte du match")
		assert_eq(moments[tapped].player_index, BATRACHIANS)
		assert_eq(moments[tapped].rect.size, ScreenLayout.LYING_CARD_SIZE)
	assert_true(screen.board_half(BATRACHIANS).commander_view(action.commander_line).is_lying())


# --- Outils ------------------------------------------------------------------------------------------------


func _open_screen(time_scale: float) -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.settings_path = ""
	screen.animation_time_scale = time_scale
	add_child_autofree(screen)
	screen.action_performed.connect(func(action: MatchAction, _result: ActionResult) -> void: performed.append(action))
	screen.start_new_match(SEED)


## Les angles d'une vue, une valeur par image, jusqu'à la fin de son pivot.
func _angles_until_still(view: CardView) -> Array[float]:
	var angles: Array[float] = [view.turn_degrees()]
	for _step: int in _max_steps():
		if not view.is_pivoting():
			break
		await wait_process_frames(1)
		angles.append(view.turn_degrees())
	return angles


## Les valeurs vont toutes dans ce sens (1 : croissantes, -1 : décroissantes), sans jamais revenir.
static func _is_monotonic(values: Array[float], direction: float) -> bool:
	for index: int in range(1, values.size()):
		if (values[index] - values[index - 1]) * direction < 0.0:
			return false
	return true


static func _distinct(values: Array[int]) -> Array[int]:
	var found: Array[int] = []
	for value: int in values:
		if not found.has(value):
			found.append(value)
	return found


## Appelle `watcher` à chaque image, jusqu'à la fin du test.
func _record_each_frame(watcher: Callable) -> void:
	_frames.append(watcher)
	get_tree().process_frame.connect(watcher)


func _moments() -> Array[AnimationMoment]:
	var moments: Array[AnimationMoment] = []
	screen.animation_queue().moment_reached.connect(func(moment: AnimationMoment) -> void: moments.append(moment))
	return moments


static func _names(moments: Array[AnimationMoment]) -> Array[StringName]:
	var names: Array[StringName] = []
	for moment: AnimationMoment in moments:
		names.append(moment.name)
	return names


## Les Batraciens ont deux Grenouilles Sentinelles et un Crapaud-Buffle engagés, et leur commandant de front
## engagé ; plus rien en main de part et d'autre (aucune fenêtre de réponse). Renvoie leurs vues.
func _tap_batrachians() -> Array[CardView]:
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	var places: Array[Array] = [[Board.Line.FRONT, 0, "grenouille_sentinelle"], [Board.Line.FRONT, 2, "grenouille_sentinelle"], [Board.Line.BACK, 1, "crapaud_buffle"]]
	var views: Array[CardView] = []
	for place: Array in places:
		var card := CardInstance.new(_card("res://data/deck_batrachians.csv", place[2]))
		batrachians.board.place(card, place[0], place[1])
		card.tapped = true
		views.append(screen.slot_view(BATRACHIANS, place[0], place[1]))
	batrachians.front_commander.tapped = true
	views.append(screen.board_half(BATRACHIANS).commander_view(Board.Line.FRONT))
	for player: PlayerState in screen.game.state.players:
		player.hand.clear()
	screen.call("_refresh")
	for view: CardView in views:
		assert_true(view.is_lying(), "engagée avant le tour des Batraciens")
	return views


## Les oiseaux finissent leur tour ; celui des Batraciens commence (leurs cartes se dégagent).
func _end_the_birds_turn() -> void:
	for _step: int in MAX_ACTIONS:
		if screen.game.state.active_player_index == BATRACHIANS:
			break
		var clickable: Dictionary[String, bool] = screen.picker.clickable_keys()
		screen.click_key(ActionKeys.END_PHASE_BUTTON if clickable.has(ActionKeys.END_PHASE_BUTTON) else ActionKeys.PASS_BUTTON)
		await _until_idle()


## La fin de phase (ou le passe) jusqu'à cette phase du tour de ce joueur, libre de jouer.
func _advance_to(player_index: int, phase: MatchState.Phase) -> void:
	for _step: int in MAX_ACTIONS:
		var state: MatchState = screen.game.state
		if state.active_player_index == player_index and state.phase == phase and screen.game.awaited_decision() == MatchState.Decision.PLAY:
			return
		var clickable: Dictionary[String, bool] = screen.picker.clickable_keys()
		screen.click_key(ActionKeys.END_PHASE_BUTTON if clickable.has(ActionKeys.END_PHASE_BUTTON) else ActionKeys.PASS_BUTTON)
		await _until_idle()


## Les oiseaux en phase de combat, une Buse Chasseresse au front 1 ; en face, une Grenouille Sentinelle au
## front 1, et les Batraciens n'ont rien en main. Renvoie la Buse et la Grenouille.
func _birds_in_combat_against_a_frog() -> Array[CardInstance]:
	var game: Match = screen.game
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	game.state.players[BATRACHIANS].board.place(frog, Board.Line.FRONT, 1)
	game.state.players[BATRACHIANS].hand.clear()
	await _advance_to(BIRDS, MatchState.Phase.COMBAT)
	return [bird, frog]


## Les moments qu'annoncent, à cette échelle de temps, l'attaque de la Buse (elle s'engage), puis la fin du
## tour des oiseaux (les cartes engagées des Batraciens se dégagent), un par ligne : nom, carte, joueur,
## rectangle. À l'échelle 0, vérifie que plus rien ne pivote dès l'action jouée.
func _moments_of_a_tap_and_an_untap(time_scale: float) -> Array[String]:
	_open_screen(time_scale)
	await _until_idle()
	var views: Array[CardView] = _tap_batrachians()
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_frog()
	var moments: Array[String] = []
	screen.animation_queue().moment_reached.connect(func(moment: AnimationMoment) -> void:
		moments.append("%s %s j%d %s" % [moment.name, moment.card.data.id if moment.card != null else "-", moment.player_index, moment.rect])
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	if time_scale <= 0.0:
		var bird_view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
		assert_false(bird_view.is_pivoting(), "à l'échelle 0, plus rien ne pivote")
		assert_eq(bird_view.turn_degrees(), ScreenLayout.LYING_DEGREES, "l'attaquant est déjà couché")
	await _until_idle()
	await _end_the_birds_turn()
	if time_scale <= 0.0:
		for view: CardView in views:
			assert_false(view.is_pivoting())
			assert_eq(view.turn_degrees(), 0.0, "déjà debout")
	return moments


func _until_idle() -> void:
	for _step: int in _max_steps():
		if not screen.is_animating():
			return
		await wait_seconds(WAIT_STEP_SECONDS)
	fail_test("les animations n'ont pas fini")


static func _max_steps() -> int:
	return ceili(MAX_WAIT_SECONDS / WAIT_STEP_SECONDS)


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


func _view() -> CardView:
	var view := CardView.new(glossary)
	add_child_autofree(view)
	return view


func _shown_in_play(shown: CardInstance) -> CardView:
	var view := _view()
	view.show_card(fixture.game, shown, fixture.game.owner_index_of(shown), true)
	return view
