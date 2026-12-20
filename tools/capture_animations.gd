extends SceneTree
## Captures de l'écran du match pendant ses animations (T15), pour juger le rendu sans jouer : une carte
## piochée ou invoquée en plein vol, l'attaquant au bout de son bond, le chiffre des dégâts qui monte,
## une créature qui disparaît en fondu, le compteur qui pulse, le poison. À lancer en fenêtre (pas en
## headless, qui ne dessine rien), depuis la racine du projet :
##   godot --path . -s res://tools/capture_animations.gd -- --dossier=C:/chemin/des/captures
## Option : --etats=attaque,sort pour ne jouer que ces scènes (voir SCENES). La scène « partie » (une
## partie entière contre l'IA, à la vitesse du jeu, plusieurs minutes) ne se joue que si on la demande.
##
## Chaque scène monte un écran neuf (graine fixe), prépare le plateau, puis joue une action à la vitesse
## du jeu. Chaque prise attend un moment des animations (AnimationMoment), puis une part de la durée de
## son animation, et enregistre l'image en 640×360 (`<nom>.png`) et agrandie ×3 (`<nom>_x3.png`). L'outil
## mesure aussi la durée de chaque scène, affichée à la fin.

const FOLDER_ARGUMENT: String = "--dossier="
const STATES_ARGUMENT: String = "--etats="
const MAIN_SCENE: String = "res://src/ui/main.tscn"
const SEED: int = 3
const BATRACHIANS: int = 0
const BIRDS: int = 1
const UPSCALE: int = 3
const WINDOW_SIZE: Vector2i = Vector2i(1280, 720)
const MAX_STEPS: int = 400
## Une rafale (part de durée négative) : ce nombre d'images de suite.
const BURST_FRAMES: int = 8
## Garde-fou : aucune scène ne dure plus.
const MAX_SCENE_SECONDS: float = 30.0
## Le film d'un tour de l'IA : une image tous les tant de secondes.
const FILM_EVERY_SECONDS: float = 0.1
## La partie entière : une image tous les tant de secondes, et jamais plus longue que MAX_MATCH_SECONDS.
const MATCH_SHOT_EVERY_SECONDS: float = 30.0
const MAX_MATCH_SECONDS: float = 1800.0
## Les scènes qui ne se jouent que si --etats les nomme.
const ON_DEMAND_SCENES: Array[String] = ["partie"]

## Chaque scène : son nom, la méthode qui la joue.
const SCENES: Array[Array] = [
	["pioche", "_scene_draw"],
	["invocation", "_scene_summon"],
	["ia", "_scene_ai_turn"],
	["sort", "_scene_spell"],
	["attaque", "_scene_attack"],
	["ia_film", "_scene_ai_film"],
	["partie", "_scene_full_match"],
]

var _folder: String = ""
var _wanted: Array[String] = []
var _screen: MatchScreen = null
var _cards: Dictionary[String, CardData] = {}
## Les prises attendues : [moment, joueur (-1 : n'importe lequel), part de la durée, durée de base, nom].
var _shots: Array[Array] = []
var _shooting: int = 0
var _durations: Array[String] = []
## Les images prises, enregistrées à la fin de chaque scène : [nom, image].
var _kept: Array[Array] = []
## Le film en cours : son préfixe, vide s'il n'y en a pas.
var _film_prefix: String = ""
## La partie entière : les écarts entre l'écran et le moteur trouvés quand la file s'est vidée.
var _mismatches: Array[String] = []
var _idle_checks: int = 0


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(FOLDER_ARGUMENT):
			_folder = argument.trim_prefix(FOLDER_ARGUMENT)
		elif argument.begins_with(STATES_ARGUMENT):
			_wanted.assign(argument.trim_prefix(STATES_ARGUMENT).split(",", false))
	if _folder == "":
		printerr("Indiquez le dossier des captures : -- --dossier=C:/chemin/des/captures")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_folder)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	for path: String in ["res://data/deck_batrachians.csv", "res://data/deck_birds.csv"]:
		for card: CardData in CardLoader.new().load_file(path):
			_cards[card.id] = card
	_run.call_deferred()


func _run() -> void:
	for scene: Array in SCENES:
		var scene_name: String = scene[0]
		if not _wanted.has(scene_name) and (not _wanted.is_empty() or ON_DEMAND_SCENES.has(scene_name)):
			continue
		await call(scene[1])
		_save_kept()
	print("Durées : " + " ; ".join(_durations))
	print("Captures dans %s" % _folder)
	quit(0)


# --- Scènes ------------------------------------------------------------------------------------------


## À deux sur le même écran, les oiseaux finissent leur tour : les Batraciens piochent.
func _scene_draw() -> void:
	await _new_screen(MatchScreen.NO_AI)
	_shoot(AnimationMoment.CARD_DRAWN, BATRACHIANS, 0.5, AnimationSettings.DRAW_SECONDS, "pioche_vol")
	_shoot(AnimationMoment.PHASE_SLIDE, -1, 0.3, AnimationSettings.PHASE_SLIDE_SECONDS, "phase_glisse")
	var began: int = Time.get_ticks_msec()
	for _step: int in MAX_STEPS:
		if _screen.game.state.active_player_index == BATRACHIANS:
			break
		var clickable: Dictionary[String, bool] = _screen.picker.clickable_keys()
		await _act(ActionKeys.END_PHASE_BUTTON if clickable.has(ActionKeys.END_PHASE_BUTTON) else ActionKeys.PASS_BUTTON)
	_note("fin du tour des oiseaux", began)


## Les oiseaux invoquent un Faucon Pèlerin, de leur main à leur ligne de front.
func _scene_summon() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var birds: PlayerState = _screen.game.state.players[BIRDS]
	birds.resources = RulesConfig.MAX_RESOURCES
	var falcon := CardInstance.new(_cards["faucon_pelerin"])
	birds.hand.append(falcon)
	await _act(ActionKeys.PASS_BUTTON)
	_shoot(AnimationMoment.CARD_PLAYED, BIRDS, 0.5, AnimationSettings.SUMMON_SECONDS, "invocation_vol")
	var began: int = Time.get_ticks_msec()
	_screen.click_key(ActionKeys.card(falcon))
	await _act(ActionKeys.place(BIRDS, Board.Line.FRONT, 2))
	_note("invocation", began)


## Contre l'IA : son premier tour, tel que le joueur le voit (sa carte quitte la rangée des dos).
func _scene_ai_turn() -> void:
	await _new_screen(BIRDS)
	_screen.start_new_match(SEED)
	_shoot(AnimationMoment.CARD_PLAYED, BIRDS, 0.5, AnimationSettings.SUMMON_SECONDS, "ia_invocation_vol")
	var began: int = Time.get_ticks_msec()
	_screen.launch_combat()
	await _until(func() -> bool: return not _screen.is_ai_thinking() and not _screen.is_animating())
	_note("premier tour de l'IA, distribution comprise", began)


## Contre l'IA : le joueur lance Éclosion ; le sort vole jusqu'à la zone de résolution, deux Têtards
## paraissent.
func _scene_spell() -> void:
	await _new_screen(BIRDS)
	_screen.animation_queue().time_scale = 0.0
	_screen.start_new_match(SEED)
	_screen.launch_combat()
	_let_ai_play()
	_screen.click_key(ActionKeys.PASS_BUTTON)
	_let_ai_play()
	var batrachians: PlayerState = _screen.game.state.players[BATRACHIANS]
	batrachians.hand.append(CardInstance.new(_cards["eclosion"]))
	batrachians.resources = RulesConfig.MAX_RESOURCES
	_screen.call("_refresh")
	_screen.animation_queue().time_scale = AnimationSettings.TIME_SCALE
	_shoot(AnimationMoment.CARD_PLAYED, BATRACHIANS, 0.5, AnimationSettings.SPELL_CAST_SECONDS, "sort_vol")
	_shoot(AnimationMoment.SPELL_CAST, BATRACHIANS, 0.5, AnimationSettings.SPELL_PAUSE_SECONDS, "sort_zone")
	_shoot(AnimationMoment.TOKEN_CREATED, BATRACHIANS, 0.1, AnimationSettings.TOKEN_SECONDS, "sort_tetards")
	var began: int = Time.get_ticks_msec()
	for action: MatchAction in _screen.picker.actions:
		if action.kind == MatchAction.Kind.CAST_SPELL:
			_screen.perform(action)
			break
	await _until(func() -> bool: return not _screen.is_ai_thinking() and not _screen.is_animating())
	_note("Éclosion et le tour de l'IA qui suit", began)


## À deux : une Buse Chasseresse empoisonnée attaque une Grenouille Sentinelle blessée, qui riposte et
## meurt ; la Conquête monte. Puis le tour finit : le poison frappe la Buse.
func _scene_attack() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var bird := CardInstance.new(_cards["buse_chasseresse"])
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	bird.poisoned = true
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var frog := CardInstance.new(_cards["grenouille_sentinelle"])
	batrachians.board.place(frog, Board.Line.FRONT, 0)
	frog.damage = game.max_hp_of(frog) - 1
	batrachians.hand.clear()
	await _act(ActionKeys.PASS_BUTTON)
	await _act(ActionKeys.END_PHASE_BUTTON)
	_shoot(AnimationMoment.ATTACK_LUNGE, BIRDS, 0.85, AnimationSettings.LUNGE_OUT_SECONDS, "attaque_bond")
	_shoot(AnimationMoment.IMPACT, BATRACHIANS, -1.0, AnimationSettings.HIT_FLASH_SECONDS, "attaque_impact")
	_shoot(AnimationMoment.IMPACT, BATRACHIANS, 0.35, AnimationSettings.FLOATING_TEXT_SECONDS, "attaque_chiffre")
	_shoot(AnimationMoment.DEATH_START, BATRACHIANS, 0.4, AnimationSettings.DEATH_SECONDS, "mort_fondu")
	_shoot(AnimationMoment.COUNTER_PULSE, BIRDS, 0.4, AnimationSettings.COUNTER_PULSE_SECONDS, "compteur_pulse")
	var began: int = Time.get_ticks_msec()
	for action: MatchAction in _screen.picker.actions:
		if action.kind == MatchAction.Kind.ATTACK and action.card == bird and action.target == frog:
			_screen.perform(action)
			break
	await _until(func() -> bool: return not _screen.is_animating())
	_note("attaque mortelle", began)
	_shoot(AnimationMoment.POISON_TICK, BIRDS, 0.3, AnimationSettings.POISON_SECONDS, "poison")
	began = Time.get_ticks_msec()
	await _act(ActionKeys.END_PHASE_BUTTON)
	_note("fin de tour et poison", began)


## Contre l'IA : son premier tour filmé, une image tous les FILM_EVERY_SECONDS (`ia_film_000`…), pour
## voir chaque action s'animer avant la suivante.
func _scene_ai_film() -> void:
	await _new_screen(BIRDS)
	_screen.start_new_match(SEED)
	var began: int = Time.get_ticks_msec()
	_screen.launch_combat()
	_film("ia_film")
	await _until(func() -> bool: return not _screen.is_ai_thinking() and not _screen.is_animating())
	_film_prefix = ""
	_note("premier tour de l'IA filmé", began)


## Contre l'IA, une partie entière à la vitesse du jeu. Le joueur, une IA qui joue par l'écran comme à
## la souris, joue dès qu'il a la main. À chaque fois que la file se vide, l'écran doit montrer l'état du
## moteur (plateau, PV, mains, compteurs, zone de résolution, rien qui vole) : les écarts sont listés.
## La scène finit à la fenêtre de fin ; elle note sa durée, le nombre d'actions et l'issue.
func _scene_full_match() -> void:
	await _new_screen(BIRDS)
	_screen.start_new_match(SEED)
	_mismatches.clear()
	_idle_checks = 0
	_screen.animation_queue().idle.connect(_check_screen_matches_engine)
	var player := AiPlayer.new(BATRACHIANS)
	var began: int = Time.get_ticks_msec()
	var next_shot: float = 0.0
	var actions: int = 0
	_screen.launch_combat()
	while not _screen.is_end_panel_open():
		var elapsed: float = (Time.get_ticks_msec() - began) / 1000.0
		if elapsed > MAX_MATCH_SECONDS:
			printerr("La partie n'a pas fini en %d s (tour %d)." % [MAX_MATCH_SECONDS, _screen.game.state.turn_number])
			break
		if elapsed >= next_shot:
			_keep("partie_%04d" % roundi(elapsed))
			next_shot += MATCH_SHOT_EVERY_SECONDS
		var game: Match = _screen.game
		var free: bool = not _screen.is_animating() and not _screen.is_ai_thinking() and not game.state.is_over()
		if free and game.awaited_player() == BATRACHIANS:
			_screen.perform(player.choose_action(game))
			actions += 1
		await process_frame
	await RenderingServer.frame_post_draw
	_keep("partie_fin")
	var state: MatchState = _screen.game.state
	var outcome: String = "nul" if state.outcome == MatchState.Outcome.TIE else "victoire du joueur %d" % state.winner_index
	_note("partie entière (%d tours, %d actions du joueur, %s, %s, %d vérifications, %d écarts)" % [
		state.turn_number, actions, outcome, _screen.end_title_text(), _idle_checks, _mismatches.size()
	], began)
	for mismatch: String in _mismatches:
		printerr("  écart : " + mismatch)


# --- Outils ----------------------------------------------------------------------------------------


## Filme l'écran, une image tous les FILM_EVERY_SECONDS, jusqu'à ce que _film_prefix soit vidé.
func _film(prefix: String) -> void:
	_film_prefix = prefix
	var index: int = 0
	while _film_prefix == prefix:
		await RenderingServer.frame_post_draw
		_keep("%s_%03d" % [prefix, index])
		index += 1
		await create_timer(FILM_EVERY_SECONDS).timeout


## La file s'est vidée : l'écran doit montrer l'état du moteur. Chaque écart est noté.
func _check_screen_matches_engine() -> void:
	if _screen.is_animating() or _screen.game == null:
		return
	_idle_checks += 1
	var game: Match = _screen.game
	var turn: String = "tour %d" % game.state.turn_number
	for player: PlayerState in game.state.players:
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				var entity: CardInstance = player.board.entity_at(line, slot)
				var view: CardView = _screen.slot_view(player.index, line, slot)
				if view.card != entity:
					_mismatches.append("%s : emplacement %d/%d/%d" % [turn, player.index, line, slot])
				elif entity != null:
					var hp: int = CardFace.of(game, entity, player.index, true, null).values.get(CardFace.Stat.HP, -1)
					if view.face().values.get(CardFace.Stat.HP, -1) != hp:
						_mismatches.append("%s : PV de %s" % [turn, entity.data.id])
				if view.modulate.a < 1.0:
					_mismatches.append("%s : emplacement %d/%d/%d transparent" % [turn, player.index, line, slot])
		if _screen.hand_views(player.index).size() != player.hand.size():
			_mismatches.append("%s : main du joueur %d" % [turn, player.index])
		var objective: Objective = game.objective_of(player.index)
		var shown: PlayerCounters = _screen.counters(player.index)
		if objective != null and shown.counter != mini(objective.counter, shown.threshold):
			_mismatches.append("%s : compteur du joueur %d" % [turn, player.index])
	if _screen.resolution_views().size() != game.state.resolution_zone.size():
		_mismatches.append("%s : zone de résolution" % turn)
	if _screen.phase_bar().band_text_offset != 0:
		_mismatches.append("%s : bandeau décalé" % turn)
	for node: Control in _screen.shaken_nodes():
		if node != _screen.animator() and node.position.y != roundf(node.position.y):
			_mismatches.append("%s : %s hors de la grille" % [turn, node.name])



func _new_screen(ai_index: int) -> void:
	if _screen != null:
		_screen.queue_free()
		await process_frame
	_shots.clear()
	_screen = (load(MAIN_SCENE) as PackedScene).instantiate() as MatchScreen
	_screen.log_directory = ""
	_screen.settings_path = ""
	_screen.ai_player_index = ai_index
	_screen.animation_time_scale = AnimationSettings.TIME_SCALE
	root.add_child(_screen)
	_screen.animation_queue().moment_reached.connect(_on_moment)
	if ai_index == MatchScreen.NO_AI:
		_screen.start_new_match(SEED)
		await _until(func() -> bool: return not _screen.is_animating())


## Une prise : au moment `moment` (de ce joueur, ou de n'importe lequel avec -1), attendre cette part de
## cette durée des réglages, puis prendre l'image sous ce nom (avec une part négative : une rafale
## d'images de suite, dès le moment, nommées `<nom>_00`, `<nom>_01`…).
func _shoot(moment: StringName, player_index: int, part: float, base_seconds: float, file_name: String) -> void:
	_shots.append([moment, player_index, part, base_seconds, file_name])


func _on_moment(moment: AnimationMoment) -> void:
	for shot: Array in _shots.duplicate():
		var wanted_player: int = shot[1]
		if shot[0] == moment.name and (wanted_player < 0 or wanted_player == moment.player_index):
			_shots.erase(shot)
			_take(shot)


func _take(shot: Array) -> void:
	_shooting += 1
	var part: float = shot[2]
	var base_seconds: float = shot[3]
	var delay: float = _screen.animation_queue().seconds(base_seconds) * part
	if delay > 0.0:
		await create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	if part < 0.0:
		for frame: int in BURST_FRAMES:
			_keep("%s_%02d" % [shot[4], frame])
			await RenderingServer.frame_post_draw
	else:
		_keep(shot[4])
	_shooting -= 1


## Clique cet élément, puis attend la fin des animations et des prises.
func _act(key: String) -> void:
	_screen.click_key(key)
	await _until(func() -> bool: return not _screen.is_animating())


## Attend que cette condition soit vraie, et que les prises en cours soient enregistrées.
func _until(condition: Callable) -> void:
	var began: int = Time.get_ticks_msec()
	while (not condition.call() or _shooting > 0) and Time.get_ticks_msec() - began < MAX_SCENE_SECONDS * 1000.0:
		await process_frame


## L'IA joue jusqu'à ce que le joueur ait la main (à l'échelle de temps 0).
func _let_ai_play() -> void:
	for _step: int in MAX_STEPS:
		if not _screen.is_ai_thinking():
			return
		_screen.finish_ai_thinking()


func _note(what: String, began: int) -> void:
	_durations.append("%s %.2f s" % [what, (Time.get_ticks_msec() - began) / 1000.0])


## Garde l'image de l'écran en mémoire : l'enregistrer tout de suite figerait le jeu le temps de
## l'écriture, et l'animation sauterait ce temps à l'image suivante.
func _keep(file_name: String) -> void:
	_kept.append([file_name, root.get_texture().get_image()])


func _save_kept() -> void:
	for kept: Array in _kept:
		var file_name: String = kept[0]
		var image: Image = kept[1]
		var path: String = _folder.path_join(file_name + ".png")
		image.save_png(path)
		var large: Image = image.duplicate() as Image
		large.resize(image.get_width() * UPSCALE, image.get_height() * UPSCALE, Image.INTERPOLATE_NEAREST)
		large.save_png(_folder.path_join(file_name + "_x%d.png" % UPSCALE))
		print("  %s" % path)
	_kept.clear()
