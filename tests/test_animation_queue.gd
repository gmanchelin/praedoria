extends GutTest
## AnimationQueue (T15) : la file joue ses étapes une par une, dans l'ordre où elles sont arrivées ;
## une étape ne commence qu'à la fin de la précédente ; une barrière retient la fin de la file ; à
## l'échelle de temps 0, tout se joue dans le même appel.

const STEP_SECONDS: float = 0.05

var queue: AnimationQueue
var played: Array[StringName] = []
var started_at: Array[int] = []
var finished_at: Array[int] = []


func before_each() -> void:
	queue = AnimationQueue.new()
	add_child_autofree(queue)
	played.clear()
	started_at.clear()
	finished_at.clear()


func test_steps_play_in_the_order_they_were_pushed() -> void:
	queue.time_scale = 0.0
	queue.player = func(step: AnimationStep) -> void: played.append(step.event)
	for event: StringName in [&"card_drawn", &"entity_summoned", &"damage_dealt"]:
		queue.push(event, [], null)
	queue.play()
	assert_eq_deep(played, [&"card_drawn", &"entity_summoned", &"damage_dealt"])


## À l'échelle 0, la file se vide dans l'appel même : les tests de l'écran n'attendent rien.
func test_with_a_zero_time_scale_the_queue_empties_in_the_same_call() -> void:
	queue.time_scale = 0.0
	queue.player = _waiting_player
	watch_signals(queue)
	queue.push(&"card_drawn", [], null)
	queue.push(&"damage_dealt", [], null)
	queue.play()
	assert_eq(queue.pending_count(), 0)
	assert_false(queue.is_busy())
	assert_signal_emitted(queue, "idle")
	assert_eq(played.size(), 2)


## Une étape qui attend son animation : la suivante ne commence qu'après sa fin.
func test_a_step_starts_only_when_the_previous_one_has_finished() -> void:
	queue.player = _waiting_player
	queue.step_started.connect(func(_step: AnimationStep) -> void: started_at.append(Time.get_ticks_usec()))
	queue.step_finished.connect(func(_step: AnimationStep) -> void: finished_at.append(Time.get_ticks_usec()))
	for index: int in 3:
		queue.push(&"damage_dealt", [index], null)
	queue.play()
	assert_true(queue.is_playing())
	await wait_for_signal(queue.idle, 2.0)
	assert_eq(started_at.size(), 3)
	assert_eq(finished_at.size(), 3)
	for index: int in range(1, 3):
		assert_true(started_at[index] >= finished_at[index - 1], "l'étape %d attend la fin de la précédente" % index)


## La barrière : seules les premières étapes jouent ; les autres attendent release().
func test_the_barrier_holds_the_rest_until_released() -> void:
	queue.time_scale = 0.0
	queue.player = func(step: AnimationStep) -> void: played.append(step.event)
	for event: StringName in [&"spell_cast", &"token_created", &"spell_resolved"]:
		queue.push(event, [], null)
	queue.hold_from(1)
	queue.play()
	assert_eq_deep(played, [&"spell_cast"])
	assert_true(queue.is_holding())
	assert_false(queue.is_busy(), "rien ne joue : le reste attend")
	queue.release()
	queue.play()
	assert_eq_deep(played, [&"spell_cast", &"token_created", &"spell_resolved"])
	assert_false(queue.is_holding())


## Une barrière qui laisse tout passer n'en est pas une.
func test_a_barrier_at_the_end_holds_nothing() -> void:
	queue.time_scale = 0.0
	queue.push(&"token_created", [], null)
	queue.hold_from(1)
	queue.play()
	queue.push(&"phase_changed", [], null)
	assert_true(queue.is_busy(), "la nouvelle étape peut jouer")


func test_every_duration_follows_the_time_scale() -> void:
	queue.time_scale = 0.5
	assert_eq(queue.seconds(AnimationSettings.SUMMON_SECONDS), AnimationSettings.SUMMON_SECONDS * 0.5)
	queue.time_scale = 0.0
	assert_eq(queue.seconds(AnimationSettings.SUMMON_SECONDS), 0.0)
	assert_true(queue.is_instant())


## Une nouvelle partie vide la file : l'étape en cours ne va pas plus loin.
func test_clear_stops_the_playing_step() -> void:
	queue.player = _waiting_player
	queue.push(&"damage_dealt", [], null)
	queue.push(&"entity_destroyed", [], null)
	queue.play()
	queue.clear()
	assert_false(queue.is_busy())
	await wait_seconds(STEP_SECONDS * 3)
	assert_eq(played.size(), 1, "la seconde étape n'a pas joué")


## Les moments des animations sortent par un seul signal.
func test_moments_go_out_through_one_signal() -> void:
	var heard: Array[AnimationMoment] = []
	queue.moment_reached.connect(func(moment: AnimationMoment) -> void: heard.append(moment))
	var moment := AnimationMoment.new(AnimationMoment.IMPACT, Rect2i(10, 20, 40, 56))
	queue.announce(moment)
	assert_eq(heard.size(), 1)
	assert_eq(heard[0].name, AnimationMoment.IMPACT)
	assert_eq(heard[0].center(), Vector2i(30, 48))


func _waiting_player(step: AnimationStep) -> void:
	played.append(step.event)
	await queue.wait(queue.seconds(STEP_SECONDS))
