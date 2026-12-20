extends GutTest
## Les animations du match (T15), sur l'écran : la file anime les événements dans l'ordre du moteur,
## le joueur ne joue rien pendant ce temps, l'écran montre l'état de l'événement animé (jamais l'état
## final avant son heure), une animation va toujours jusqu'au bout, l'IA attend la fin de l'animation
## précédente, et son délai ne trahit pas sa main.
##
## Ces tests jouent les animations pour de vrai, à une échelle de temps réduite (TIME_SCALE) ; les
## autres tests de l'écran les jouent à l'échelle 0.

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
## Assez lent pour voir chaque étape, assez rapide pour ne pas traîner.
const TIME_SCALE: float = 0.1
## Les attentes avancent par ce pas, et ne durent jamais plus que MAX_WAIT_SECONDS.
const WAIT_STEP_SECONDS: float = 0.01
const MAX_WAIT_SECONDS: float = 15.0
const MAX_ACTIONS: int = 200

var screen: MatchScreen
var performed: Array[MatchAction] = []


func before_each() -> void:
	performed.clear()
	screen = _new_screen(MatchScreen.NO_AI)
	screen.start_new_match(SEED)
	await _until_idle()


func _new_screen(ai_index: int) -> MatchScreen:
	var created: MatchScreen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	created.ai_player_index = ai_index
	created.log_directory = ""
	created.settings_path = ""
	created.animation_time_scale = TIME_SCALE
	add_child_autofree(created)
	created.action_performed.connect(func(action: MatchAction, _result: ActionResult) -> void: performed.append(action))
	return created


# --- Critères du ticket -------------------------------------------------------------------------------


## Critère : les événements d'une action s'animent dans l'ordre où le moteur les a émis. Le compteur
## d'objectif, que le moteur fait monter pendant la mort qui le rapporte, s'anime juste après elle.
func test_the_events_of_an_action_animate_in_the_order_the_engine_emitted_them() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var emitted: Array[StringName] = []
	for event_name: StringName in MatchScreen.ANIMATED_EVENTS:
		Signal(screen.game.events, event_name).connect(func(..._args: Array) -> void: emitted.append(event_name))
	var animated: Array[StringName] = []
	screen.animation_queue().step_started.connect(
		func(step: AnimationStep) -> void:
			if not step.is_log_line():
				animated.append(step.event)
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	await _until_idle()
	assert_true(animated.has(&"damage_dealt") and animated.has(&"entity_destroyed"), str(animated))
	assert_eq_deep(_without(animated, &"objective_progressed"), _without(emitted, &"objective_progressed"))
	var death: int = animated.find(&"entity_destroyed")
	var counter: int = animated.find(&"objective_progressed")
	assert_gt(counter, death, "la Conquête monte après la mort à l'écran")


## Critère : pendant une animation, aucune action du joueur n'est envoyée au moteur.
func test_no_player_action_reaches_the_engine_while_an_animation_plays() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	var count: int = performed.size()
	var tries: int = 0
	while screen.is_animating() and tries < _max_steps():
		tries += 1
		screen.click_key(ActionKeys.END_PHASE_BUTTON)
		screen.click_key(ActionKeys.PASS_BUTTON)
		for action: MatchAction in ActionCatalog.legal_actions(screen.game, BIRDS):
			screen.perform(action)
		assert_true(screen.picker.actions.is_empty(), "aucune action proposée pendant l'animation")
		await wait_seconds(WAIT_STEP_SECONDS)
	assert_gt(tries, 1, "l'animation a duré plusieurs images")
	assert_eq(performed.size(), count, "rien n'a été joué pendant l'animation")
	assert_false(screen.picker.actions.is_empty(), "l'animation finie, le joueur a de nouveau la main")


## Critère (décision de Gabriel) : une animation joue toujours jusqu'au bout ; un clic ne la termine pas.
func test_a_click_does_not_cut_an_animation_short() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var started: Array[AnimationStep] = []
	var finished: Array[AnimationStep] = []
	screen.animation_queue().step_started.connect(func(step: AnimationStep) -> void: started.append(step))
	screen.animation_queue().step_finished.connect(func(step: AnimationStep) -> void: finished.append(step))
	var began: int = Time.get_ticks_msec()
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	var target: Vector2 = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0).get_global_rect().get_center()
	var frames: int = 0
	while screen.is_animating() and frames < _max_steps():
		frames += 1
		_click_at(target)
		screen._input(_escape())
		await wait_seconds(WAIT_STEP_SECONDS)
	var elapsed: float = (Time.get_ticks_msec() - began) / 1000.0
	assert_eq(finished.size(), started.size(), "chaque étape commencée est allée jusqu'au bout")
	assert_eq_deep(finished, started)
	var shortest: float = TIME_SCALE * (
		AnimationSettings.ARROW_SECONDS + AnimationSettings.LUNGE_OUT_SECONDS + AnimationSettings.LUNGE_BACK_SECONDS
		+ AnimationSettings.DEATH_SECONDS
	)
	assert_gt(elapsed, shortest * 0.9, "l'attaque a duré tout son temps malgré les clics")


## Critère : une action de l'IA ne commence à s'animer qu'une fois l'animation précédente finie. L'IA
## ne joue jamais pendant qu'une étape s'anime, et les étapes ne se chevauchent jamais.
func test_an_ai_action_animates_only_after_the_previous_animation() -> void:
	screen = _new_screen(BIRDS)
	screen.start_new_match(SEED)
	var queue: AnimationQueue = screen.animation_queue()
	var playing_while_ai_acted: Array[String] = []
	screen.action_performed.connect(
		func(action: MatchAction, _result: ActionResult) -> void:
			if action.player_index == BIRDS and queue.is_playing():
				playing_while_ai_acted.append(MatchAction.Kind.keys()[action.kind])
	)
	var running: Array[int] = [0]
	var overlaps: Array[int] = [0]
	queue.step_started.connect(
		func(_step: AnimationStep) -> void:
			running[0] += 1
			if running[0] > 1:
				overlaps[0] += 1
	)
	queue.step_finished.connect(func(_step: AnimationStep) -> void: running[0] -= 1)
	screen.launch_combat()
	# L'IA joue tout son premier tour, en temps réel : ses délais, ses animations.
	var frames: int = 0
	while (screen.is_ai_thinking() or screen.is_animating()) and frames < _max_steps():
		frames += 1
		await wait_seconds(WAIT_STEP_SECONDS * 5)
	var ai_actions: int = 0
	for action: MatchAction in performed:
		ai_actions += 1 if action.player_index == BIRDS else 0
	assert_gt(ai_actions, 1, "l'IA a joué plusieurs actions")
	assert_eq(screen.game.awaited_player(), BATRACHIANS, "puis le joueur a la main")
	assert_eq_deep(playing_while_ai_acted, [] as Array[String])
	assert_eq(overlaps[0], 0, "deux étapes ne s'animent jamais en même temps")


## Après sa dernière action, l'IA ne réfléchit plus : pendant les animations qui suivent, la consigne
## dit qu'elle a joué, sans dire encore ce que le moteur attend ; la file vide, le joueur a sa consigne.
func test_the_instruction_stops_saying_the_ai_thinks_once_it_has_played() -> void:
	screen = _new_screen(BIRDS)
	screen.start_new_match(SEED)
	screen.launch_combat()
	var after_its_play: Array[String] = []
	var frames: int = 0
	while (screen.is_ai_thinking() or screen.is_animating()) and frames < _max_steps():
		frames += 1
		if not screen.is_ai_thinking() and screen.is_animating():
			after_its_play.append(screen.instruction_text())
		await wait_seconds(WAIT_STEP_SECONDS)
	assert_false(after_its_play.is_empty(), "ses dernières animations se sont jouées après son délai")
	for instruction: String in after_its_play:
		assert_eq(instruction, "Peuple des Prédateurs Aériens a joué.")
	assert_eq(screen.game.awaited_player(), BATRACHIANS)
	assert_string_contains(screen.instruction_text(), "Peuple du Grand-Étang :", "puis la consigne du joueur")


## Critère T09 : le délai de l'IA reste le même, qu'elle ait un sort rapide jouable ou non ; les
## animations ne trahissent pas sa main. Le joueur lance Éclosion : l'écran anime le sort qui vole
## jusqu'à la zone de résolution, puis attend, dans les deux cas.
func test_the_animations_do_not_betray_the_ai_hand() -> void:
	var without_answer: Array[String] = await _screen_during_the_delay_after_a_spell(false)
	var with_answer: Array[String] = await _screen_during_the_delay_after_a_spell(true)
	assert_eq_deep(with_answer, without_answer)
	assert_string_contains(without_answer[1], "zone 1 ", "à mi-délai, le sort attend dans la zone de résolution")


## Le délai de l'IA finit alors que l'écran anime encore ce qui précède sa réponse possible (le sort du
## joueur vole) : l'IA joue dès la fin de cette animation, qu'elle ait une réponse ou non. Elle ne reste
## pas bloquée derrière la barrière qui retient la suite.
func test_the_ai_plays_when_its_delay_ends_during_the_animation() -> void:
	for ai_has_answer: bool in [false, true]:
		_player_casts_a_spell_against_the_ai(ai_has_answer)
		assert_true(screen.is_animating(), "le sort du joueur vole encore")
		screen.finish_ai_thinking()
		await _until_the_ai_is_done()
		assert_false(screen.is_ai_thinking(), "l'IA a joué (réponse : %s)" % ai_has_answer)
		assert_false(screen.is_animating())
		assert_eq(screen.game.awaited_player(), BATRACHIANS, "le joueur a de nouveau la main")
		assert_eq(screen.resolution_views().size(), 0, "le sort est résolu à l'écran")


## Les tests de l'écran tournent avec des durées nulles : à l'échelle 0, l'écran a rattrapé le moteur
## dès que l'action est jouée.
func test_with_zero_durations_the_screen_catches_up_at_once() -> void:
	screen = _new_screen(MatchScreen.NO_AI)
	screen.animation_queue().time_scale = 0.0
	screen.start_new_match(SEED)
	assert_false(screen.is_animating())
	screen.click_key(ActionKeys.place(BIRDS, Board.Line.FRONT, 1))
	assert_false(screen.is_animating())
	assert_eq(screen.animator().flying_count(), 0)
	assert_not_null(screen.slot_view(BIRDS, Board.Line.FRONT, 1).card, "le Têtard est déjà affiché")


# --- Ce que montre l'écran pendant les animations ----------------------------------------------------


## L'écran montre l'état de l'événement animé : la grenouille touchée garde ses PV jusqu'au coup, et
## reste sur le plateau jusqu'à sa mort à l'écran ; ensuite seulement, sa place se vide.
func test_the_screen_shows_the_state_of_the_animated_event() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var frog: CardInstance = fighters[1]
	var frog_view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	var hp_before: int = frog_view.face().values[CardFace.Stat.HP]
	var seen: Dictionary[StringName, String] = {}
	screen.animation_queue().step_started.connect(
		func(step: AnimationStep) -> void:
			if step.event in [&"damage_dealt", &"entity_destroyed"] and not seen.has(step.event):
				seen[step.event] = _shown(frog_view, frog)
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], frog))
	assert_false(screen.game.state.players[BATRACHIANS].board.contains(frog), "le moteur l'a déjà tuée")
	assert_eq(_shown(frog_view, frog), "grenouille %d PV" % hp_before, "l'écran ne montre pas encore le coup")
	await _until_idle()
	assert_eq(seen.get(&"damage_dealt", ""), "grenouille %d PV" % hp_before, "avant le coup, ses PV d'avant")
	assert_string_starts_with(seen.get(&"entity_destroyed", ""), "grenouille", "jusqu'à sa mort, elle est là")
	assert_ne(seen.get(&"entity_destroyed", ""), "grenouille %d PV" % hp_before, "ses PV ont baissé au coup")
	assert_eq(_shown(frog_view, frog), "vide", "sa mort jouée, sa place est vide")


## Le moteur fait monter la Conquête pendant la mort de la grenouille : à l'écran, le compteur garde
## sa valeur pendant la mort, et monte quand il pulse.
func test_the_objective_counter_rises_on_screen_when_it_pulses() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var before: int = screen.counters(BIRDS).counter
	var shown: Dictionary[StringName, int] = {}
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.name in [AnimationMoment.DEATH_START, AnimationMoment.COUNTER_PULSE]:
				shown[moment.name] = screen.counters(BIRDS).counter
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	await _until_idle()
	assert_eq(shown.get(AnimationMoment.DEATH_START, -1), before, "pendant la mort, la Conquête d'avant")
	assert_eq(shown.get(AnimationMoment.COUNTER_PULSE, -1), before + 1, "elle monte quand le compteur pulse")
	assert_eq(screen.counters(BIRDS).counter, before + 1)


## La créature tuée ne rejoint la défausse, à l'écran, qu'à la fin de son fondu.
func test_the_dead_creature_reaches_the_discard_after_its_fade() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var frog: CardInstance = fighters[1]
	var pile: CardView = screen.board_half(BATRACHIANS).discard_view()
	var in_pile_during_fade: Array[bool] = []
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.name == AnimationMoment.DEATH_START:
				in_pile_during_fade.append(pile.pile_cards.has(frog))
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], frog))
	await _until_idle()
	assert_eq_deep(in_pile_during_fade, [false] as Array[bool])
	assert_true(pile.pile_cards.has(frog), "son fondu fini, elle est dans la défausse")


## Pendant les animations, le survol montre ce que montre l'écran, pas l'état du moteur : la grenouille
## a encore ses PV d'avant le coup, la Conquête sa valeur d'avant la mort.
func test_hovering_during_the_animations_shows_the_displayed_state() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var frog: CardInstance = fighters[1]
	var hp_before: int = screen.game.remaining_hp_of(frog)
	var max_hp: int = screen.game.max_hp_of(frog)
	var objective: Objective = screen.game.objective_of(BIRDS)
	var counter_before: String = "%s : %d / " % [objective.counter_name(), objective.counter]
	var counter_during_death: Array[String] = []
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.name == AnimationMoment.DEATH_START:
				screen.hover(screen.counters(BIRDS))
				counter_during_death.append(screen.side_panel().details_text())
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], frog))
	screen.hover(screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0))
	assert_string_contains(screen.side_panel().details_text(), "PV %d / %d" % [hp_before, max_hp])
	assert_eq(screen.side_panel().zoom().face().values[CardFace.Stat.HP], hp_before, "la carte en grand aussi")
	await _until_idle()
	assert_eq(counter_during_death.size(), 1)
	if counter_during_death.size() == 1:
		assert_string_contains(counter_during_death[0], counter_before)


## La flèche de l'attaque s'efface dès que l'attaquant bondit, et ne s'attarde pas sur la suite.
func test_the_attack_arrow_vanishes_when_the_attacker_lunges() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var arrow: AttackArrow = screen.attack_arrow()
	var pointing_at_lunge: Array[bool] = []
	var pointing_before: Array[bool] = []
	screen.animation_queue().step_finished.connect(
		func(step: AnimationStep) -> void:
			if step.event == &"attack_declared":
				pointing_before.append(arrow.is_pointing())
	)
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.name == AnimationMoment.ATTACK_LUNGE:
				pointing_at_lunge.append(arrow.is_pointing())
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	await _until_idle()
	assert_eq_deep(pointing_before, [true] as Array[bool])
	assert_false(pointing_at_lunge.is_empty(), "l'attaquant a bondi")
	assert_false(pointing_at_lunge.has(true), "au bond, la flèche s'efface")
	assert_false(arrow.visible, "l'attaque jouée, la flèche ne s'attarde pas")


## Pendant le vol d'une carte invoquée, la carte a quitté la main et n'est pas encore sur son
## emplacement : sa copie vole au-dessus du plateau.
func test_a_summoned_card_flies_from_the_hand_to_its_slot() -> void:
	var birds: PlayerState = screen.game.state.players[BIRDS]
	birds.resources = RulesConfig.MAX_RESOURCES
	var falcon := CardInstance.new(_card("res://data/deck_birds.csv", "faucon_pelerin"))
	birds.hand.append(falcon)
	await _act(ActionKeys.PASS_BUTTON)
	var slot: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 2)
	screen.click_key(ActionKeys.card(falcon))
	screen.click_key(ActionKeys.place(BIRDS, Board.Line.FRONT, 2))
	assert_true(screen.is_animating())
	assert_null(slot.card, "pas encore posée")
	assert_gt(screen.animator().flying_count(), 0, "sa copie vole")
	var animator_index: int = screen.animator().get_index()
	assert_gt(animator_index, screen.board_half(BIRDS).get_index(), "au-dessus du plateau")
	assert_gt(animator_index, screen.hand_row(BIRDS).get_index(), "et des mains")
	await _until_idle()
	assert_same(slot.card, falcon)
	assert_eq(screen.animator().flying_count(), 0)


## Survolée, une carte de la main du joueur se soulève, puis redescend ; une carte du plateau ne bouge
## pas.
func test_a_hovered_hand_card_lifts() -> void:
	var hand_card: CardView = screen.hand_row(BIRDS).views()[0]
	var lift_seconds: float = screen.animation_queue().seconds(AnimationSettings.HOVER_LIFT_SECONDS) + 0.1
	hand_card.mouse_entered.emit()
	await wait_seconds(lift_seconds)
	assert_eq(hand_card.lift(), AnimationSettings.HOVER_LIFT_PIXELS, "elle se soulève")
	hand_card.mouse_exited.emit()
	await wait_seconds(lift_seconds)
	assert_eq(hand_card.lift(), 0, "puis redescend")
	var commander: CardView = screen.board_half(BIRDS).slot_view(Board.Line.FRONT, 0)
	commander.mouse_entered.emit()
	await wait_seconds(lift_seconds)
	assert_eq(commander.lift(), 0, "une carte du plateau ne se soulève pas")


## Le soulèvement suit l'échelle de temps de l'écran, comme les autres animations : à l'échelle 0, la
## carte est soulevée dès le survol.
func test_the_hover_lift_follows_the_time_scale_of_the_screen() -> void:
	screen.animation_queue().time_scale = 0.0
	var hand_card: CardView = screen.hand_row(BIRDS).views()[0]
	hand_card.mouse_entered.emit()
	assert_eq(hand_card.lift(), AnimationSettings.HOVER_LIFT_PIXELS, "soulevée aussitôt")
	hand_card.mouse_exited.emit()
	assert_eq(hand_card.lift(), 0, "redescendue aussitôt")


# --- Moments, pour les sons (T16) et les particules (T19) ------------------------------------------------


## Le bond annonce attack_lunge ; le contact, impact (avec la cible, sa place et les dégâts) ; la mort,
## death_start. Le coup part à l'impact, pas au départ de l'attaquant.
func test_an_attack_announces_its_moments_in_order() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var moments: Array[AnimationMoment] = []
	screen.animation_queue().moment_reached.connect(func(moment: AnimationMoment) -> void: moments.append(moment))
	var frog_rect: Rect2i = Rect2i(screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0).get_global_rect())
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	await _until_idle()
	var names: Array[StringName] = []
	for moment: AnimationMoment in moments:
		names.append(moment.name)
	var lunge: int = names.find(AnimationMoment.ATTACK_LUNGE)
	var impact: int = names.find(AnimationMoment.IMPACT)
	var death: int = names.find(AnimationMoment.DEATH_START)
	assert_true(lunge >= 0 and impact > lunge and death > impact, str(names))
	if impact >= 0:
		var hit: AnimationMoment = moments[impact]
		assert_same(hit.card, fighters[1])
		assert_eq(hit.player_index, BATRACHIANS)
		assert_gt(hit.amount, 0)
		assert_eq(hit.kind, MatchEvents.DamageKind.ATTACK)
		assert_true(frog_rect.encloses(hit.rect), "le rectangle de la cible touchée")
	assert_true(names.has(AnimationMoment.SCREEN_SHAKE))
	assert_true(names.has(AnimationMoment.COUNTER_PULSE), "la Conquête monte")


## T20 : une carte engagée reste couchée pendant les animations. L'attaquant s'engage avant de bondir :
## son bond part de la carte couchée ; la cible déjà engagée est touchée couchée (le coup, ses particules
## et ses sons visent le rectangle de la carte couchée, pas celui de la carte debout).
func test_a_tapped_card_stays_lying_through_the_attack() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	fighters[1].tapped = true
	screen.redisplay()
	var lunges: Array[Rect2i] = []
	var hits: Array[Rect2i] = []
	var lying_while_lunging: Array[bool] = []
	var bird_view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.name == AnimationMoment.ATTACK_LUNGE:
				lunges.append(moment.rect)
			elif moment.name == AnimationMoment.IMPACT:
				hits.append(moment.rect)
	)
	screen.animation_queue().step_started.connect(
		func(step: AnimationStep) -> void:
			if step.event == &"attack_declared":
				lying_while_lunging.append(bird_view.is_lying())
	)
	var bird_slot := Vector2i(bird_view.get_global_rect().position)
	var frog_slot := Vector2i(screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0).get_global_rect().position)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	await _until_idle()
	assert_eq(lying_while_lunging, [true], "l'attaquant est couché quand l'attaque part")
	var lying := Rect2i(ScreenLayout.LYING_CARD_IN_SLOT, ScreenLayout.LYING_CARD_SIZE)
	assert_eq(lunges, [Rect2i(bird_slot + lying.position, lying.size)] as Array[Rect2i], "le bond de la carte couchée")
	assert_eq(hits, [Rect2i(frog_slot + lying.position, lying.size)] as Array[Rect2i], "le coup sur la cible couchée")


## Pour les tests des sons (T16) : à durées nulles, les animations annoncent les mêmes moments, dans le
## même ordre, avec les mêmes cartes, joueurs, montants et rectangles ; tous pendant l'action même.
func test_the_moments_are_the_same_with_zero_durations() -> void:
	var timed: Array[String] = await _moments_of_a_killing_attack(TIME_SCALE)
	var instant: Array[String] = await _moments_of_a_killing_attack(0.0)
	assert_gt(timed.size(), 4, str(timed))
	assert_eq_deep(instant, timed)


## La fin du match attend la fin des animations : pendant le coup fatal, ni fenêtre de fin ni consigne
## qui dirait le match fini ; le moment match_ended donne le vainqueur, puis la fenêtre s'ouvre.
func test_the_end_of_the_match_waits_for_the_animations() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var objective: Objective = screen.game.objective_of(BIRDS)
	objective.counter = objective.threshold - 1
	var instruction_before: String = screen.instruction_text()
	var winners: Array[int] = []
	var panel_open_at_the_end: Array[bool] = []
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.name == AnimationMoment.MATCH_ENDED:
				winners.append(moment.player_index)
				panel_open_at_the_end.append(screen.is_end_panel_open())
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	assert_true(screen.game.state.is_over(), "le moteur a fini le match")
	assert_true(screen.is_animating())
	assert_false(screen.is_end_panel_open(), "la fenêtre de fin attend")
	assert_eq(screen.instruction_text(), instruction_before, "la consigne ne dit pas encore la fin")
	await _until_idle()
	assert_eq_deep(winners, [BIRDS] as Array[int])
	assert_eq_deep(panel_open_at_the_end, [false] as Array[bool])
	assert_true(screen.is_end_panel_open(), "les animations finies, la fenêtre de fin s'ouvre")


## La pioche de l'autre joueur reste cachée : son moment card_drawn ne donne pas la carte.
func test_a_hidden_draw_does_not_give_its_card() -> void:
	var draws: Array[AnimationMoment] = []
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.name == AnimationMoment.CARD_DRAWN:
				draws.append(moment)
	)
	# Les oiseaux finissent leur tour : les Batraciens piochent, sous les yeux des oiseaux.
	for _step: int in MAX_ACTIONS:
		if screen.game.state.active_player_index == BATRACHIANS:
			break
		var key: String = ActionKeys.END_PHASE_BUTTON if screen.picker.clickable_keys().has(ActionKeys.END_PHASE_BUTTON) else ActionKeys.PASS_BUTTON
		await _act(key)
	assert_false(draws.is_empty(), "les Batraciens ont pioché")
	for moment: AnimationMoment in draws:
		assert_eq(moment.player_index, BATRACHIANS)
		assert_null(moment.card, "la carte piochée reste cachée")


## Une carte piochée quitte le deck dès qu'elle s'envole : pendant son vol, le deck affiché compte déjà
## une carte de moins, et il ne change plus quand elle arrive dans la main.
func test_the_deck_loses_the_drawn_card_as_it_takes_off() -> void:
	var seen: Array[Array] = []
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.player_index == BATRACHIANS and moment.name in [AnimationMoment.CARD_DRAWN, AnimationMoment.CARD_LANDED]:
				seen.append([moment.name, screen.board_half(BATRACHIANS).deck_view().pile_cards.size()])
	)
	var deck_before: int = screen.game.state.players[BATRACHIANS].deck.size()
	# Les oiseaux finissent leur tour : les Batraciens piochent.
	for _step: int in MAX_ACTIONS:
		if screen.game.state.active_player_index == BATRACHIANS:
			break
		var key: String = ActionKeys.END_PHASE_BUTTON if screen.picker.clickable_keys().has(ActionKeys.END_PHASE_BUTTON) else ActionKeys.PASS_BUTTON
		await _act(key)
	assert_gt(seen.size(), 1, "les Batraciens ont pioché")
	if seen.size() > 1:
		assert_eq(seen[0][0], AnimationMoment.CARD_DRAWN)
		assert_eq(seen[0][1], deck_before - 1, "au départ, le deck a déjà une carte de moins")
		assert_eq(seen[1][0], AnimationMoment.CARD_LANDED)
		assert_eq(seen[1][1], seen[0][1], "à l'arrivée, il ne change plus")


## Une nouvelle partie arrête les animations en cours : plus rien ne vole, la file est vide.
func test_a_new_match_stops_the_animations() -> void:
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	await wait_process_frames(3)
	screen.animation_queue().time_scale = 0.0
	screen.start_new_match(SEED + 1)
	assert_false(screen.is_animating())
	await wait_process_frames(2)
	assert_eq(screen.animator().flying_count(), 0)
	await wait_seconds(0.3)
	assert_false(screen.is_animating())
	assert_false(screen.picker.actions.is_empty())
	for player: PlayerState in screen.game.state.players:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			var shown: CardView = screen.slot_view(player.index, Board.Line.FRONT, slot)
			assert_same(shown.card, player.board.entity_at(Board.Line.FRONT, slot), "l'ancienne attaque ne revient pas")


# --- Outils ---------------------------------------------------------------------------------------------


## Attend que la file ait fini (et que l'IA ait fini de réfléchir, si elle réfléchit).
func _until_idle() -> void:
	for _step: int in _max_steps():
		if not screen.is_animating():
			return
		await wait_seconds(WAIT_STEP_SECONDS)
	fail_test("les animations n'ont pas fini")


## Attend que l'IA ait fini de réfléchir et de jouer, et que la file ait fini.
func _until_the_ai_is_done() -> void:
	for _step: int in _max_steps():
		if not screen.is_animating() and not screen.is_ai_thinking():
			return
		await wait_seconds(WAIT_STEP_SECONDS)
	fail_test("l'IA n'a pas fini de jouer")


static func _max_steps() -> int:
	return ceili(MAX_WAIT_SECONDS / WAIT_STEP_SECONDS)


## Clique cet élément, puis attend la fin des animations.
func _act(key: String) -> void:
	screen.click_key(key)
	await _until_idle()


## Les oiseaux en phase de combat, une Buse Chasseresse au front 1 ; en face, une Grenouille
## Sentinelle au front 1, à qui il ne reste qu'un PV, et les Batraciens n'ont rien en main. Renvoie la
## Buse et la Grenouille.
func _birds_in_combat_against_a_wounded_frog() -> Array[CardInstance]:
	var game: Match = screen.game
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	batrachians.board.place(frog, Board.Line.FRONT, 0)
	frog.damage = game.max_hp_of(frog) - 1
	batrachians.hand.clear()
	await _act(ActionKeys.PASS_BUTTON)
	await _act(ActionKeys.END_PHASE_BUTTON)
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	return [bird, frog]


## Les moments qu'annonce, à cette échelle de temps, l'attaque de la Buse qui tue la Grenouille, un par
## ligne : nom, carte, joueur, montant, type de dégâts, rectangle. À l'échelle 0, vérifie qu'ils sont
## tous annoncés pendant l'action même.
func _moments_of_a_killing_attack(time_scale: float) -> Array[String]:
	screen = _new_screen(MatchScreen.NO_AI)
	screen.animation_queue().time_scale = time_scale
	screen.start_new_match(SEED)
	await _until_idle()
	var fighters: Array[CardInstance] = await _birds_in_combat_against_a_wounded_frog()
	var moments: Array[String] = []
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			moments.append("%s %s j%d m%d t%d %s" % [
				moment.name, moment.card.data.id if moment.card != null else "-", moment.player_index, moment.amount,
				moment.kind, moment.rect,
			])
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	var during_the_action: int = moments.size()
	await _until_idle()
	if time_scale <= 0.0:
		assert_eq(during_the_action, moments.size(), "à l'échelle 0, tout est annoncé pendant l'action")
	return moments


## Au premier tour du joueur, contre l'IA, qui a un Oiseau en ligne arrière et, en main, un sort rapide
## qu'elle peut lancer, ou rien : le joueur lance Éclosion. Renvoie ce que montre l'écran juste après,
## puis à mi-délai, puis juste avant la fin du délai : le plateau, la zone de résolution, la phase, le
## journal, la main.
func _screen_during_the_delay_after_a_spell(ai_has_answer: bool) -> Array[String]:
	_player_casts_a_spell_against_the_ai(ai_has_answer)
	var shown: Array[String] = [_screen_text()]
	await wait_seconds(MatchScreen.AI_DELAY_SECONDS / 2.0)
	shown.append(_screen_text())
	await wait_seconds(MatchScreen.AI_DELAY_SECONDS / 2.0 - 0.1)
	shown.append(_screen_text())
	assert_true(screen.is_ai_thinking(), "toujours dans le délai")
	return shown


## Au premier tour du joueur, contre une IA qui passe, avec un Oiseau en ligne arrière et, en main, un
## sort rapide qu'elle peut lancer, ou rien : le joueur lance Éclosion, à l'échelle de temps des tests.
func _player_casts_a_spell_against_the_ai(ai_has_answer: bool) -> void:
	screen = _new_screen(BIRDS)
	screen.animation_queue().time_scale = 0.0
	screen.start_new_match(SEED)
	screen.launch_combat()
	for _step: int in MAX_ACTIONS:
		if not screen.is_ai_thinking():
			break
		screen.finish_ai_thinking()
	screen.ai = PassingAi.new(BIRDS)
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.finish_ai_thinking()
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	batrachians.hand.clear()
	batrachians.hand.append(CardInstance.new(_card("res://data/deck_batrachians.csv", "eclosion")))
	batrachians.resources = RulesConfig.MAX_RESOURCES
	var birds: PlayerState = screen.game.state.players[BIRDS]
	birds.hand.clear()
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		if birds.board.is_free(Board.Line.BACK, slot):
			birds.board.place(CardInstance.new(_card("res://data/deck_birds.csv", "hibou_grand_duc")), Board.Line.BACK, slot)
			break
	if ai_has_answer:
		birds.hand.append(CardInstance.new(_card("res://data/deck_birds.csv", "cri_de_chasse")))
		birds.resources = RulesConfig.MAX_RESOURCES
	screen.call("_refresh")
	screen.animation_queue().time_scale = TIME_SCALE
	var spell: MatchAction = null
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.CAST_SPELL:
			spell = action
	screen.perform(spell)
	assert_eq(screen.game.awaited_player(), BIRDS if ai_has_answer else BATRACHIANS, "le moteur attend l'IA seulement si elle peut répondre")


## Ce que montre l'écran : délai, plateau, zone de résolution, phase, consigne, journal, main.
func _screen_text() -> String:
	var ids: Array[String] = []
	for player_index: int in RulesConfig.PLAYER_COUNT:
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				var view: CardView = screen.slot_view(player_index, line, slot)
				ids.append(view.card.data.id if view.card != null else "-")
	return "zone %d | %s | %s | %s | %s | main %d | %s" % [
		screen.resolution_views().size(), ",".join(ids), screen.phase_text(), screen.instruction_text(),
		screen.log_text(), screen.hand_views(BATRACHIANS).size(), str(screen.is_ai_thinking()),
	]


## Ce que montre cet emplacement : la grenouille et ses PV, une autre carte, ou rien.
static func _shown(view: CardView, frog: CardInstance) -> String:
	if view.card == null:
		return "vide"
	if view.card != frog:
		return view.card.data.id
	return "grenouille %d PV" % view.face().values[CardFace.Stat.HP]


static func _without(events: Array[StringName], removed: StringName) -> Array[StringName]:
	var kept: Array[StringName] = []
	for event: StringName in events:
		if event != removed:
			kept.append(event)
	return kept


func _click_at(where: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = where
		click.global_position = where
		screen.get_viewport().push_input(click, true)


func _escape() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	return key


## L'action de ce type que l'écran propose, avec cette carte et cette cible.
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


## Une IA qui passe dès qu'elle le peut.
class PassingAi:
	extends AiPlayer

	func choose_action(game: Match) -> MatchAction:
		for action: MatchAction in ActionCatalog.legal_actions(game, player_index):
			if action.kind == MatchAction.Kind.PASS:
				return action
		return super.choose_action(game)
