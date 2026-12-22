extends GutTest
## Les sons de l'écran du match (T16) : ceux du combat partent des moments de la file d'animations (le
## coup à l'impact, pas au bond), les boutons à l'appui, le survol d'une carte ; la musique change avec
## l'écran ; les volumes se règlent dans le menu. Les jingles de la fin sont essayés avec les parties
## entières (test_match_screen.gd, test_match_screen_ai.gd). L'écran est à deux joueurs : pas de délai
## d'IA. Les animations durent zéro, sauf dans le test du moment de l'impact, qui les joue en temps réel.

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
const QUIT_TEXT: String = "Quitter le jeu"
const NEW_MATCH_TEXT: String = "Nouvelle partie"
## Garde-fou : les actions qui mènent à la phase suivante.
const MAX_PASSES: int = 10
## Le test du moment de l'impact joue l'attaque à la vitesse du jeu.
const REAL_TIME_SCALE: float = 1.0
## L'impact suit le bond de LUNGE_OUT_SECONDS, à une image près (le minuteur avance par images) : la
## marge laisse passer une machine lente, et reste loin de zéro (un son parti au bond).
const FRAME_TOLERANCE_SECONDS: float = 0.08
## Le son et son moment sont annoncés dans le même appel : à la milliseconde près.
const SAME_INSTANT_SECONDS: float = 0.002
const WAIT_STEP_SECONDS: float = 0.01
const MAX_WAIT_SECONDS: float = 10.0
const MICROSECONDS: float = 1000000.0
## Une minute plus tard.
const LATER_MS: int = 60000

var screen: MatchScreen
var sound: SoundPlayer
var now_ms: int = 0


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	sound = screen.sound_player()
	# L'horloge des tests part bien après la donne du match lancé ci-dessus (à l'horloge réelle) : la
	# pioche d'une nouvelle partie n'est ni trop tôt, ni dans sa rafale (T28).
	now_ms = Time.get_ticks_msec() + LATER_MS
	sound.clock = func() -> int: return now_ms
	sound.played.clear()


## À deux joueurs, le combat se lance aussitôt, avec sa musique.
func test_two_players_hear_the_battle_music_at_once() -> void:
	assert_eq(sound.current_music(), SoundTable.Sound.BATTLE_MUSIC)


## Une nouvelle partie reprend la musique du début : elle est relancée, pas continuée.
func test_a_new_match_restarts_the_music() -> void:
	screen.start_new_match(SEED + 1)
	assert_eq(sound.played.count(SoundTable.Sound.BATTLE_MUSIC), 1, "relancée")
	assert_eq(sound.current_music(), SoundTable.Sound.BATTLE_MUSIC)


## « Nouvelle partie » dans le menu, pendant le jingle de la fin : le bouton sonne, le jingle laisse la
## place à la musique, reprise du début.
func test_a_new_match_from_the_menu_replaces_the_jingle_by_the_music() -> void:
	sound.play_music(SoundTable.Sound.VICTORY)
	sound.played.clear()
	screen.open_menu()
	_menu_button(NEW_MATCH_TEXT).pressed.emit()
	assert_false(screen.is_menu_open())
	assert_true(sound.played.has(SoundTable.Sound.BUTTON), "le bouton sonne")
	assert_eq(sound.played.count(SoundTable.Sound.BATTLE_MUSIC), 1, "la musique est relancée")
	assert_eq(sound.current_music(), SoundTable.Sound.BATTLE_MUSIC)
	assert_true(sound.played.has(SoundTable.Sound.CARD_DRAWN), "la nouvelle donne sonne")


## Les réglages des tests ne touchent pas à ceux du joueur.
func test_the_screen_of_the_tests_keeps_no_settings() -> void:
	assert_eq(sound.settings.path, "")


func test_the_buttons_of_the_screen_make_the_button_sound() -> void:
	screen.header().menu_button().pressed.emit()
	assert_eq(sound.played, [SoundTable.Sound.BUTTON] as Array[SoundTable.Sound])


## Survoler une carte fait un petit son ; un emplacement vide ou un dos de carte, non.
func test_hovering_a_card_makes_the_hover_sound() -> void:
	var card: CardView = screen.hand_views(screen.viewer_index)[0]
	assert_eq(card.mode, CardView.Mode.CARD, "la main du joueur qui décide")
	card.hovered.emit(card)
	assert_eq(sound.played, [SoundTable.Sound.HOVER] as Array[SoundTable.Sound])
	now_ms += 1000
	var hidden: CardView = screen.hand_views(1 - screen.viewer_index)[0]
	assert_eq(hidden.mode, CardView.Mode.BACK)
	hidden.hovered.emit(hidden)
	var empty: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	assert_eq(empty.mode, CardView.Mode.EMPTY)
	empty.hovered.emit(empty)
	assert_eq(sound.played.size(), 1, "rien à montrer, aucun son")


## Le bandeau de phase sonne quand il glisse vers la nouvelle phase (moment phase_slide), pas à chaque
## rafraîchissement de l'écran.
func test_the_phase_sound_plays_when_the_band_slides() -> void:
	var sources: Array[StringName] = _sources_of(SoundTable.Sound.PHASE)
	var before: String = screen.phase_text()
	screen.cancel_selection()
	var passes: int = 0
	while screen.phase_text() == before and passes < MAX_PASSES:
		assert_false(sound.played.has(SoundTable.Sound.PHASE), "même bandeau")
		# Ici, la dernière action refuse le Têtard du terrain, puis termine la phase.
		screen.perform(screen.picker.actions[-1])
		passes += 1
	assert_ne(screen.phase_text(), before)
	assert_eq(sound.played.count(SoundTable.Sound.PHASE), 1)
	assert_eq(sources, [AnimationMoment.PHASE_SLIDE] as Array[StringName])


## Une attaque qui tue : chaque son vient d'un moment de la file (aucun ne part directement d'un
## événement du moteur), le coup de l'impact, la mort de death_start, la Conquête de counter_pulse.
func test_the_sounds_of_a_killing_attack_come_from_its_moments() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_a_wounded_frog()
	var heard: Array[String] = []
	sound.sound_started.connect(
		func(played: SoundTable.Sound, source: StringName) -> void: heard.append("%s %s" % [source, SoundTable.file_name(played)])
	)
	screen.perform(_attack(fighters[0], fighters[1]))
	assert_eq_deep(heard, [
		"impact coup_blesse", "death_start creature_tuee", "counter_pulse compteur_objectif",
	] as Array[String])


## Critère du ticket : le son d'un coup part à l'impact de l'animation, pas au départ de l'attaquant.
## L'attaque se joue à la vitesse du jeu : le son du coup suit le bond de sa durée (LUNGE_OUT_SECONDS),
## au même instant que le moment de l'impact ; rien ne sonne au bond.
func test_the_hit_sound_fires_at_the_impact_not_when_the_attacker_leaves() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_a_wounded_frog()
	screen.animation_queue().time_scale = REAL_TIME_SCALE
	var moment_times: Dictionary[StringName, float] = {}
	var sound_times: Dictionary[SoundTable.Sound, float] = {}
	var heard_at_lunge: Array[int] = []
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if not moment_times.has(moment.name):
				moment_times[moment.name] = Time.get_ticks_usec() / MICROSECONDS
			if moment.name == AnimationMoment.ATTACK_LUNGE:
				heard_at_lunge.append(sound.played.size())
	)
	sound.sound_started.connect(
		func(played: SoundTable.Sound, _source: StringName) -> void:
			if not sound_times.has(played):
				sound_times[played] = Time.get_ticks_usec() / MICROSECONDS
	)
	screen.perform(_attack(fighters[0], fighters[1]))
	await _until_idle()
	assert_true(moment_times.has(AnimationMoment.ATTACK_LUNGE) and moment_times.has(AnimationMoment.IMPACT), str(moment_times))
	assert_true(sound_times.has(SoundTable.Sound.HIT_WOUNDS), "le coup a sonné")
	if not (moment_times.has(AnimationMoment.ATTACK_LUNGE) and sound_times.has(SoundTable.Sound.HIT_WOUNDS)):
		return
	# Ce test écoute les moments après le SoundPlayer (branché par l'écran) : au bond, un son de ce
	# moment serait déjà dans played. Il n'y en a aucun.
	assert_eq(heard_at_lunge, [0] as Array[int], "rien ne sonne au bond")
	var lunge: float = moment_times[AnimationMoment.ATTACK_LUNGE]
	var hit: float = sound_times[SoundTable.Sound.HIT_WOUNDS]
	var lunge_seconds: float = AnimationSettings.LUNGE_OUT_SECONDS * REAL_TIME_SCALE
	assert_almost_eq(hit - moment_times[AnimationMoment.IMPACT], 0.0, SAME_INSTANT_SECONDS, "le son au moment de l'impact")
	assert_gt(hit - lunge, lunge_seconds - FRAME_TOLERANCE_SECONDS, "le son attend la fin du bond")
	assert_lt(hit - lunge, lunge_seconds + FRAME_TOLERANCE_SECONDS, "et pas davantage")
	assert_gt(sound_times[SoundTable.Sound.CREATURE_KILLED], hit, "la mort sonne après le coup")


## Critère T28 : la pioche de départ, jouée à la vitesse du jeu (dix cartes distribuées, une toutes les
## DEAL_SECONDS), ne lance pas cinq sons de pioche rapprochés à plein volume : moins de sons que de cartes,
## espacés d'au moins l'intervalle de la pioche, aucun plus fort que le volume propre de la pioche (sous
## les autres effets), et de plus en plus doux tant que la rafale dure. Les comptes et les volumes exacts
## sont dans test_sound_player.gd, à l'horloge des tests : ici, une machine chargée étire la donne.
func test_the_opening_deal_does_not_sound_like_a_machine_gun() -> void:
	# L'horloge réelle, avancée : la donne de before_each est bien finie, sa rafale aussi. Elle garde
	# l'heure qu'elle vient de donner au lecteur : celle du départ d'un son.
	var asked_at: Array[int] = [0]
	sound.clock = func() -> int:
		asked_at[0] = Time.get_ticks_msec() + LATER_MS
		return asked_at[0]
	screen.animation_queue().time_scale = REAL_TIME_SCALE
	# La donne : les cartes piochées avant le premier tour.
	var dealing: Array[bool] = [false]
	screen.animation_queue().step_started.connect(
		func(step: AnimationStep) -> void:
			if step.frame != null:
				dealing[0] = step.frame.state.phase == MatchState.Phase.NOT_STARTED
	)
	var dealt: Array[int] = [0]
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void:
			if moment.name == AnimationMoment.CARD_DRAWN and dealing[0]:
				dealt[0] += 1
	)
	var started_at: Array[int] = []
	var volumes: Array[float] = []
	sound.sound_started.connect(
		func(played: SoundTable.Sound, _source: StringName) -> void:
			if played == SoundTable.Sound.CARD_DRAWN and dealing[0]:
				started_at.append(asked_at[0])
				volumes.append(sound.last_volume_db(played))
	)
	screen.start_new_match(SEED + 1)
	await _until_idle()
	assert_eq(dealt[0], RulesConfig.STARTING_HAND_SIZE * RulesConfig.PLAYER_COUNT, "toute la donne s'est jouée")
	assert_between(volumes.size(), 1, dealt[0] - 1, "quelques sons, pas un par carte : %s" % [volumes])
	if volumes.is_empty():
		return
	assert_eq(volumes[0], AudioSettings.sound_volume_db(SoundTable.Sound.CARD_DRAWN))
	assert_lt(volumes[0], 0.0, "la pioche sonne sous les autres effets")
	for index: int in range(1, volumes.size()):
		var gap_ms: int = started_at[index] - started_at[index - 1]
		assert_gte(gap_ms, AudioSettings.MIN_INTERVALS_MS[SoundTable.Sound.CARD_DRAWN], "espacés")
		assert_lte(volumes[index], volumes[0], "jamais plus fort que le premier : %s" % [volumes])
		# Deux sons à moins d'un écart de rafale : la même rafale, qui s'adoucit jusqu'à son plancher.
		if gap_ms <= AudioSettings.BURST_GAP_MS[SoundTable.Sound.CARD_DRAWN]:
			assert_lte(volumes[index], volumes[index - 1], "de plus en plus doux : %s" % [volumes])


## Le menu règle les volumes de la musique et des effets, juste avant « Quitter le jeu ».
func test_the_menu_has_the_volumes_before_quitting() -> void:
	screen.open_menu()
	var controls: VolumeControls = screen.volume_controls()
	assert_true(controls.is_visible_in_tree())
	var column: Node = controls.get_parent()
	var last: Button = column.get_child(column.get_child_count() - 1) as Button
	assert_eq(last.text, QUIT_TEXT)
	assert_eq(controls.get_index(), column.get_child_count() - 2)
	assert_eq(controls.level_text(SoundPlayer.Bus.MUSIC), "%d/%d" % [AudioSettings.DEFAULT_MUSIC_LEVEL, AudioSettings.MAX_LEVEL])
	assert_eq(controls.level_text(SoundPlayer.Bus.EFFECTS), "10/10")


## Chaque cran change le volume de son bus aussitôt, pendant que la musique joue.
func test_the_menu_steppers_change_the_volumes_at_once() -> void:
	screen.open_menu()
	assert_true(sound.is_music_playing())
	var controls: VolumeControls = screen.volume_controls()
	controls.down_button(SoundPlayer.Bus.MUSIC).pressed.emit()
	assert_eq(sound.volume_level(SoundPlayer.Bus.MUSIC), AudioSettings.DEFAULT_MUSIC_LEVEL - 1)
	assert_eq(controls.level_text(SoundPlayer.Bus.MUSIC), "%d/10" % (AudioSettings.DEFAULT_MUSIC_LEVEL - 1))
	assert_almost_eq(sound.bus_volume_db(SoundPlayer.Bus.MUSIC), AudioSettings.level_to_db(AudioSettings.DEFAULT_MUSIC_LEVEL - 1), 0.01)
	assert_true(controls.up_button(SoundPlayer.Bus.EFFECTS).disabled, "les effets sont au maximum")
	controls.down_button(SoundPlayer.Bus.EFFECTS).pressed.emit()
	assert_eq(controls.level_text(SoundPlayer.Bus.EFFECTS), "9/10")
	assert_almost_eq(sound.bus_volume_db(SoundPlayer.Bus.EFFECTS), AudioSettings.level_to_db(9), 0.01)
	assert_almost_eq(sound.bus_volume_db(SoundPlayer.Bus.MUSIC), AudioSettings.level_to_db(AudioSettings.DEFAULT_MUSIC_LEVEL - 1), 0.01,
		"la musique n'a pas bougé")
	assert_false(controls.up_button(SoundPlayer.Bus.EFFECTS).disabled)
	assert_true(sound.played.has(SoundTable.Sound.BUTTON), "les crans font le son du bouton")


## Les deux boutons d'un volume s'écrivent dans la même police, m5x7 : aucun signe pris au secours.
func test_the_volume_buttons_are_written_in_the_body_font() -> void:
	var body: FontFile = load(PixelTheme.BODY_FONT_PATH) as FontFile
	for text: String in [VolumeControls.DOWN_TEXT, VolumeControls.UP_TEXT]:
		for index: int in text.length():
			assert_true(body.has_char(text.unicode_at(index)), "« %s » est dans m5x7" % text)


## Jusqu'à zéro, le bus est coupé et le bouton « - » grisé.
func test_the_music_can_be_muted_from_the_menu() -> void:
	screen.open_menu()
	var controls: VolumeControls = screen.volume_controls()
	for _step: int in AudioSettings.MAX_LEVEL + 2:
		controls.step(SoundPlayer.Bus.MUSIC, -1)
	assert_eq(controls.level_text(SoundPlayer.Bus.MUSIC), "0/10")
	assert_true(sound.is_bus_muted(SoundPlayer.Bus.MUSIC))
	assert_true(controls.down_button(SoundPlayer.Bus.MUSIC).disabled)


# --- Outils ---------------------------------------------------------------------------------------------


func _menu_button(text: String) -> Button:
	for child: Node in screen.volume_controls().get_parent().get_children():
		var button: Button = child as Button
		if button != null and button.text == text:
			return button
	return null


## Les sources des sons `played_sound` lancés à partir de maintenant.
func _sources_of(played_sound: SoundTable.Sound) -> Array[StringName]:
	var sources: Array[StringName] = []
	sound.sound_started.connect(
		func(played: SoundTable.Sound, source: StringName) -> void:
			if played == played_sound:
				sources.append(source)
	)
	return sources


## Les oiseaux en phase de combat, une Buse Chasseresse au front 1 ; en face, une Grenouille
## Sentinelle au front 1, à qui il ne reste qu'un PV. Renvoie la Buse et la Grenouille. Les sons de la
## mise en place sont oubliés.
func _birds_in_combat_against_a_wounded_frog() -> Array[CardInstance]:
	var game: Match = screen.game
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	# Une créature sans effet à sa mort : la Grenouille Sentinelle piocherait une carte (T34).
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "rainette_lanceuse"))
	batrachians.board.place(frog, Board.Line.FRONT, 0)
	frog.damage = game.max_hp_of(frog) - 1
	batrachians.hand.clear()
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	sound.played.clear()
	return [bird, frog]


func _attack(attacker: CardInstance, target: CardInstance) -> MatchAction:
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.ATTACK and action.card == attacker and action.target == target:
			return action
	return null


func _until_idle() -> void:
	for _step: int in ceili(MAX_WAIT_SECONDS / WAIT_STEP_SECONDS):
		if not screen.is_animating():
			return
		await wait_seconds(WAIT_STEP_SECONDS)
	fail_test("les animations n'ont pas fini")


static func _card(path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(path):
		if card.id == id:
			return card
	return null
