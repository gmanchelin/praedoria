extends SceneTree
## Captures de l'écran du match pendant ses animations (T15), pour juger le rendu sans jouer : une carte
## piochée ou invoquée en plein vol, l'attaquant au bout de son bond, le chiffre des dégâts qui monte,
## une créature qui disparaît en fondu, le compteur qui pulse, le poison. À lancer en fenêtre (pas en
## headless, qui ne dessine rien), depuis la racine du projet :
##   godot --path . -s res://tools/capture_animations.gd -- --dossier=C:/chemin/des/captures
## Option : --etats=attaque,sort pour ne jouer que ces scènes (voir SCENES). La scène « partie » (une
## partie entière contre l'IA, à la vitesse du jeu, plusieurs minutes) ne se joue que si on la demande.
## Les scènes de T19 prennent des séries d'images : les bulles du poison (`poison_bulles_00`…), les plumes
## d'un Oiseau touché puis tué (`plumes_…`), l'ambiance du Marécage sur quelques secondes (`ambiance_…`) et
## chaque transition entre les écrans (`transition_combat_…`, `transition_fin_…`, `transition_nouvelle_…` ;
## T31 : `transition_titre_…`, l'écran titre qui se défait sur l'avant-combat).
## T20 : la scène « couchee » joue une attaque dont l'attaquant s'engage et dont la cible est déjà engagée
## (les deux cartes couchées pendant le bond, le coup et la mort) ; le Faucon empoisonné de
## « poison_bulles » est engagé, ses bulles montent de sa carte couchée.
## T21 : la scène « statuts_animes » filme la carte zoomée d'une créature empoisonnée et en hémorragie
## (`statuts_animes_00`…) : les bulles vertes du crâne et le sang qui goutte, image par image.
## T23 : le pivot des cartes qui s'engagent et se dégagent, filmé image par image dès qu'il commence :
## « pivot_attaque » (l'attaquant se couche pendant la flèche, puis bondit), « pivot_debout » (au début du
## tour, des créatures et un commandant se redressent ensemble), « pivot_ia » (une attaque de l'IA),
## « pivot_mort » (le Troubadour s'engage, paie son PV et en meurt, puis couche une créature adverse ;
## depuis T39, il ne paie plus de PV : la scène lui rend son ancienne capacité),
## « pivot_ligne » (une créature se couche, puis glisse vers l'autre ligne), « pivot_commandant » (un
## commandant activé se couche, puis clignote).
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
## Les séries de T19 : les instants des prises après le moment (secondes), l'ambiance (une image tous les
## tant de secondes, tant d'images), les transitions (une image toutes les tant d'images, ce temps).
const POISON_SERIES: Array[float] = [0.2, 0.3, 0.4, 0.5, 0.6, 0.75, 0.9, 1.05, 1.2, 1.4]
const FEATHER_SERIES: Array[float] = [0.0, 0.05, 0.12, 0.2, 0.3, 0.45, 0.6, 0.8, 1.0, 1.25, 1.5]
## Les marqueurs animés de la carte zoomée (T21) : une image toutes les tant d'images, ce temps (plus
## qu'un cycle de l'hémorragie).
const STATUS_FILM_EVERY_FRAMES: int = 4
const STATUS_FILM_SECONDS: float = 1.6
const AMBIENCE_EVERY_SECONDS: float = 0.5
const AMBIENCE_SHOTS: int = 16
const TRANSITION_EVERY_FRAMES: int = 2
const TRANSITION_FILM_SECONDS: float = 0.6
## La partie entière : une image tous les tant de secondes, et jamais plus longue que MAX_MATCH_SECONDS.
const MATCH_SHOT_EVERY_SECONDS: float = 30.0
const MAX_MATCH_SECONDS: float = 1800.0
## T50 : les deux héros (data/commanders.csv).
const WARRIOR: String = "heros_guerrier"
const SCHOLAR: String = "heros_lettre"
## Les scènes qui ne se jouent que si --etats les nomme.
const ON_DEMAND_SCENES: Array[String] = ["partie", "t50_partie_equipee"]

## Chaque scène : son nom, la méthode qui la joue.
const SCENES: Array[Array] = [
	["pioche", "_scene_draw"],
	["invocation", "_scene_summon"],
	["ia", "_scene_ai_turn"],
	["sort", "_scene_spell"],
	["attaque", "_scene_attack"],
	["couchee", "_scene_lying"],
	["ia_film", "_scene_ai_film"],
	["poison_bulles", "_scene_poison_bubbles"],
	["statuts_animes", "_scene_animated_statuses"],
	["plumes", "_scene_feathers"],
	["ambiance", "_scene_ambience"],
	["transitions", "_scene_transitions"],
	["transition_titre", "_scene_title_transition"],
	["pivot_attaque", "_scene_pivot_attack"],
	["pivot_debout", "_scene_pivot_untap"],
	["pivot_ia", "_scene_pivot_ai"],
	["pivot_mort", "_scene_pivot_death"],
	["pivot_ligne", "_scene_pivot_line"],
	["pivot_commandant", "_scene_pivot_commander"],
	["partie", "_scene_full_match"],
	["t50_partie_equipee", "_scene_equipped_match"],
]
## Les films du pivot (T23) : ce temps après son premier moment, une image par image affichée.
const PIVOT_FILM_SECONDS: float = 0.5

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
## Les films qu'un moment déclenche (T23) : [moment, joueur (-1 : n'importe lequel), préfixe, secondes,
## condition sur le moment (vide : aucune)].
var _moment_films: Array[Array] = []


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


## T20 : à deux, une Buse Chasseresse attaque une Grenouille Sentinelle engagée et blessée. La Buse
## s'engage en attaquant : elle bondit couchée ; la Grenouille est touchée couchée, puis meurt en fondu.
func _scene_lying() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var bird := CardInstance.new(_cards["buse_chasseresse"])
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 1)
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var frog := CardInstance.new(_cards["grenouille_sentinelle"])
	batrachians.board.place(frog, Board.Line.FRONT, 1)
	frog.damage = game.max_hp_of(frog) - 1
	frog.tapped = true
	batrachians.hand.clear()
	await _act(ActionKeys.PASS_BUTTON)
	await _act(ActionKeys.END_PHASE_BUTTON)
	_shoot(AnimationMoment.ATTACK_LUNGE, BIRDS, 0.85, AnimationSettings.LUNGE_OUT_SECONDS, "couchee_bond")
	_shoot(AnimationMoment.IMPACT, BATRACHIANS, -1.0, AnimationSettings.HIT_FLASH_SECONDS, "couchee_impact")
	_shoot(AnimationMoment.DEATH_START, BATRACHIANS, 0.4, AnimationSettings.DEATH_SECONDS, "couchee_mort")
	var began: int = Time.get_ticks_msec()
	for action: MatchAction in _screen.picker.actions:
		if action.kind == MatchAction.Kind.ATTACK and action.card == bird and action.target == frog:
			_screen.perform(action)
			break
	await _until(func() -> bool: return not _screen.is_animating())
	await RenderingServer.frame_post_draw
	_keep("couchee_apres")
	_note("attaque entre cartes couchées", began)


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
	await _play_full_match(false)


## T50 : la même partie entière, les héros équipés autrement : avant le combat, par l'écran d'équipement
## ouvert depuis l'écran titre (hors combat : la tenue vaut aussi pour une embuscade), l'Épée de fer et la
## Garde haute au guerrier, l'Arc de bois et l'Œil vif au lettré. À jouer avec --scenario=embuscade ou
## --scenario=attaque : le match du POC n'a pas de héros à équiper.
func _scene_equipped_match() -> void:
	await _play_full_match(true)


func _play_full_match(equipped: bool) -> void:
	await _new_screen(BIRDS)
	if equipped:
		_equip_heroes()
	_screen.start_new_match(SEED)
	var outfit: String = _outfit_text()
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
	# La fenêtre de fin s'ouvre sous la transition (T19) : l'image d'avant la recouvre d'abord.
	await _until(func() -> bool: return not _screen.screen_transition().is_active())
	await RenderingServer.frame_post_draw
	_keep("partie_fin")
	var state: MatchState = _screen.game.state
	var outcome: String = "nul" if state.outcome == MatchState.Outcome.TIE else "victoire du joueur %d" % state.winner_index
	_note("partie entière%s (%d tours, %d actions du joueur, %s, %s, %d vérifications, %d écarts)" % [
		outfit,
		state.turn_number, actions, outcome, _screen.end_title_text(), _idle_checks, _mismatches.size()
	], began)
	for mismatch: String in _mismatches:
		printerr("  écart : " + mismatch)


## T50 : équipe les héros par l'écran d'équipement, ouvert depuis l'écran titre, deux clics par choix.
func _equip_heroes() -> void:
	_screen.open_title()
	_screen.title_screen().open_scenarios()
	_screen.open_title_equipment()
	var equipment: EquipmentScreen = _screen.equipment_screen()
	if not equipment.is_open():
		printerr("L'écran d'équipement ne s'est pas ouvert.")
		return
	equipment.select_slot(WARRIOR, Board.Line.FRONT)
	equipment.choose_equipment("epee_de_fer")
	equipment.select_mastery_slot(WARRIOR)
	equipment.choose_mastery("garde_haute")
	equipment.select_slot(SCHOLAR, Board.Line.BACK)
	equipment.choose_equipment("arc_de_bois")
	equipment.select_mastery_slot(SCHOLAR)
	equipment.choose_mastery("oeil_vif")
	equipment.close()


## T50 : ce que portent les héros du joueur dans le match monté, pour le bilan de la partie ; vide pour
## des commandants aux effets fixes.
func _outfit_text() -> String:
	var parts: Array[String] = []
	for commander: CommanderData in _screen.pre_combat_screen().own_equipment_bearers():
		var worn: Array[String] = []
		for line: Board.Line in CardText.COMMANDER_LINES:
			var item: EquipmentData = commander.equipment_on(line)
			worn.append(item.display_name if item != null else "rien")
		if commander.mastery() != null:
			worn.append(commander.mastery().display_name)
		parts.append("%s : %s" % [commander.display_name, ", ".join(worn)])
	return "" if parts.is_empty() else " [%s]" % " ; ".join(parts)


## T19 : à deux, une Chevalier Faucon Pèlerin (engagé, T20) et une Grenouille Sentinelle empoisonnées ;
## la fin du tour des oiseaux : le poison frappe le Faucon, des bulles montent de sa carte couchée.
func _scene_poison_bubbles() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var falcon := CardInstance.new(_cards["faucon_pelerin"])
	game.state.players[BIRDS].board.place(falcon, Board.Line.FRONT, 1)
	falcon.poisoned = true
	falcon.tapped = true # T20 : ses bulles montent de sa carte couchée
	var frog := CardInstance.new(_cards["grenouille_sentinelle"])
	game.state.players[BATRACHIANS].board.place(frog, Board.Line.FRONT, 1)
	frog.poisoned = true
	# Sans sort rapide en main, aucune fenêtre de fin de tour ne s'ouvre au milieu du plateau (T20) : elle
	# cacherait les bulles.
	for player: PlayerState in game.state.players:
		player.hand.clear()
	await _act(ActionKeys.PASS_BUTTON)
	await _act(ActionKeys.END_PHASE_BUTTON)
	_series(AnimationMoment.POISON_TICK, BIRDS, POISON_SERIES, "poison_bulles")
	var began: int = Time.get_ticks_msec()
	await _act(ActionKeys.END_PHASE_BUTTON)
	await create_timer(POISON_SERIES[-1]).timeout
	_note("poison et ses bulles", began)


## T21 : à deux, une Grenouille Sentinelle empoisonnée et en hémorragie, survolée : sa carte zoomée, dans
## le panneau de droite, montre ses deux marqueurs animés.
func _scene_animated_statuses() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var frog := CardInstance.new(_cards["grenouille_sentinelle"])
	game.state.players[BATRACHIANS].board.place(frog, Board.Line.FRONT, 1)
	frog.poisoned = true
	frog.hemorrhaging = true
	await _act(ActionKeys.PASS_BUTTON)
	_screen.call("_refresh")
	var motion := InputEventMouseMotion.new()
	motion.position = _screen.slot_view(BATRACHIANS, Board.Line.FRONT, 1).get_global_rect().get_center()
	motion.global_position = motion.position
	root.push_input(motion, true)
	await create_timer(0.3).timeout
	var began: int = Time.get_ticks_msec()
	await _film_frames("statuts_animes", STATUS_FILM_SECONDS, STATUS_FILM_EVERY_FRAMES)
	_note("statuts animés", began)


## T19 : à deux, une Buse Chasseresse attaque une Salamandre Gardien, qui arrête le coup et riposte :
## la Buse blessée perd des plumes ; puis une Crécerelle Éclaireuse attaque une autre Salamandre, dont
## la riposte la tue (plus de plumes).
func _scene_feathers() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var buzzard := CardInstance.new(_cards["buse_chasseresse"])
	var kestrel := CardInstance.new(_cards["crecerelle_eclaireuse"])
	game.state.players[BIRDS].board.place(buzzard, Board.Line.FRONT, 0)
	game.state.players[BIRDS].board.place(kestrel, Board.Line.FRONT, 2)
	var guards: Array[CardInstance] = []
	for column: int in [0, 2]:
		var guard := CardInstance.new(_cards["salamandre_gardienne"])
		game.state.players[BATRACHIANS].board.place(guard, Board.Line.FRONT, column)
		guards.append(guard)
	game.state.players[BATRACHIANS].hand.clear()
	await _act(ActionKeys.PASS_BUTTON)
	await _act(ActionKeys.END_PHASE_BUTTON)
	for fight: Array in [[buzzard, guards[0], "plumes_coup"], [kestrel, guards[1], "plumes_mort"]]:
		_series(AnimationMoment.IMPACT, BIRDS, FEATHER_SERIES, fight[2])
		var began: int = Time.get_ticks_msec()
		for action: MatchAction in _screen.picker.actions:
			if action.kind == MatchAction.Kind.ATTACK and action.card == fight[0] and action.target == fight[1]:
				_screen.perform(action)
				break
		await _until(func() -> bool: return not _screen.is_animating())
		await create_timer(FEATHER_SERIES[-1]).timeout
		_note("plumes (%s)" % fight[2], began)


## T19 : à deux, le plateau au repos, une créature empoisonnée de chaque côté : les lucioles, la brume et
## les bulles au repos, une image toutes les AMBIENCE_EVERY_SECONDS.
func _scene_ambience() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var falcon := CardInstance.new(_cards["faucon_pelerin"])
	game.state.players[BIRDS].board.place(falcon, Board.Line.FRONT, 1)
	falcon.poisoned = true
	var toad := CardInstance.new(_cards["crapaud_buffle"])
	game.state.players[BATRACHIANS].board.place(toad, Board.Line.BACK, 0)
	toad.poisoned = true
	await _act(ActionKeys.PASS_BUTTON)
	var began: int = Time.get_ticks_msec()
	for index: int in AMBIENCE_SHOTS:
		await create_timer(AMBIENCE_EVERY_SECONDS).timeout
		await RenderingServer.frame_post_draw
		_keep("ambiance_%02d" % index)
	_note("ambiance", began)


## T19 : les trois transitions. Contre l'IA, « Lancer le combat ». À deux, la fin du match (la Conquête
## des oiseaux à un point de son seuil, une attaque mortelle). Puis « Nouvelle partie », contre l'IA :
## l'écran d'avant-combat revient.
func _scene_transitions() -> void:
	await _new_screen(BIRDS)
	_screen.start_new_match(SEED)
	for _frame: int in 3:
		await process_frame
	var began: int = Time.get_ticks_msec()
	_screen.pre_combat_screen().launch()
	await _film_frames("transition_combat", TRANSITION_FILM_SECONDS, TRANSITION_EVERY_FRAMES)
	_note("transition vers le match", began)
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var bird := CardInstance.new(_cards["buse_chasseresse"])
	var frog := CardInstance.new(_cards["grenouille_sentinelle"])
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	game.state.players[BATRACHIANS].board.place(frog, Board.Line.FRONT, 0)
	frog.damage = game.max_hp_of(frog) - 1
	var objective: Objective = game.objective_of(BIRDS)
	objective.counter = objective.threshold - 1
	await _act(ActionKeys.PASS_BUTTON)
	await _act(ActionKeys.END_PHASE_BUTTON)
	began = Time.get_ticks_msec()
	for action: MatchAction in _screen.picker.actions:
		if action.kind == MatchAction.Kind.ATTACK and action.card == bird and action.target == frog:
			_screen.perform(action)
			break
	await _until(func() -> bool: return _screen.is_end_panel_open())
	await _film_frames("transition_fin", TRANSITION_FILM_SECONDS, TRANSITION_EVERY_FRAMES)
	_note("transition vers la fin", began)
	_screen.ai_player_index = BIRDS
	began = Time.get_ticks_msec()
	_screen.call("_on_new_match_pressed")
	await _film_frames("transition_nouvelle", TRANSITION_FILM_SECONDS, TRANSITION_EVERY_FRAMES)
	_note("transition vers une nouvelle partie", began)


## T31 : l'écran titre, son ambiance lancée, puis « Nouvelle partie » : il se défait sur l'avant-combat
## (`transition_titre_…`).
func _scene_title_transition() -> void:
	await _new_screen(BIRDS)
	_screen.open_title()
	await create_timer(AMBIENCE_EVERY_SECONDS).timeout
	var began: int = Time.get_ticks_msec()
	_screen.title_screen().choose_scenario(MatchFactory.POC_SCENARIO) # T44 : « Nouvelle partie », puis ce combat
	await _film_frames("transition_titre", TRANSITION_FILM_SECONDS, TRANSITION_EVERY_FRAMES)
	_note("transition de l'écran titre vers l'avant-combat", began)


## T23 : à deux, une Buse Chasseresse attaque une Grenouille Sentinelle blessée : elle se couche pendant
## que la flèche s'allonge, puis bondit couchée. Note aussi la taille de l'image du jeu (où se dessine le
## pivot) et celle de la fenêtre qui l'agrandit.
func _scene_pivot_attack() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var bird := CardInstance.new(_cards["buse_chasseresse"])
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 1)
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var frog := CardInstance.new(_cards["grenouille_sentinelle"])
	batrachians.board.place(frog, Board.Line.FRONT, 1)
	frog.damage = game.max_hp_of(frog) - 1
	batrachians.hand.clear()
	await _act(ActionKeys.PASS_BUTTON)
	await _act(ActionKeys.END_PHASE_BUTTON)
	print("Image du jeu : %s ; fenêtre : %s ; étirement : %s" % [
		root.get_texture().get_size(), root.size, ProjectSettings.get_setting("display/window/stretch/mode"),
	])
	_film_at(AnimationMoment.CARD_TAPPED, BIRDS, "pivot_attaque", PIVOT_FILM_SECONDS)
	var began: int = Time.get_ticks_msec()
	for action: MatchAction in _screen.picker.actions:
		if action.kind == MatchAction.Kind.ATTACK and action.card == bird and action.target == frog:
			_screen.perform(action)
			break
	# À mi-pivot, la fenêtre elle-même, telle que l'écran de l'ordinateur la montre (1280×720) : ses pixels
	# vont par carrés de 2×2, carte tournée comprise.
	await create_timer(_screen.animation_queue().seconds(AnimationSettings.PIVOT_SECONDS) / 2.0).timeout
	await RenderingServer.frame_post_draw
	var screen: int = DisplayServer.window_get_current_screen()
	var desktop: Image = DisplayServer.screen_get_image(screen)
	if desktop != null and not desktop.is_empty():
		var corner: Vector2i = DisplayServer.window_get_position() - DisplayServer.screen_get_position(screen)
		_kept.append(["pivot_attaque_fenetre", desktop.get_region(Rect2i(corner, root.size))])
	await _until(func() -> bool: return not _screen.is_animating())
	_note("attaque et pivot", began)


## T23 : à deux, deux Grenouilles Sentinelles, un Crapaud-Buffle et le commandant de front des Batraciens
## sont engagés ; les oiseaux finissent leur tour : au début de celui des Batraciens, tous se redressent
## ensemble.
func _scene_pivot_untap() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	for column: int in [0, 2]:
		var frog := CardInstance.new(_cards["grenouille_sentinelle"])
		batrachians.board.place(frog, Board.Line.FRONT, column)
		frog.tapped = true
	var toad := CardInstance.new(_cards["crapaud_buffle"])
	batrachians.board.place(toad, Board.Line.BACK, 1)
	toad.tapped = true
	batrachians.front_commander.tapped = true
	for player: PlayerState in game.state.players:
		player.hand.clear()
	_screen.call("_refresh")
	_film_at(AnimationMoment.CARD_UNTAPPED, BATRACHIANS, "pivot_debout", PIVOT_FILM_SECONDS)
	var began: int = Time.get_ticks_msec()
	await _advance_to(BATRACHIANS, MatchState.Phase.MAIN)
	_note("fin du tour des oiseaux, dégagement et pioche des Batraciens", began)


## T23 : contre l'IA, une Buse Chasseresse face à une Grenouille Sentinelle blessée ; le joueur passe tant
## que l'IA n'a engagé aucune créature : sa première créature qui s'engage (pour attaquer), filmée.
func _scene_pivot_ai() -> void:
	await _new_screen(BIRDS)
	_screen.start_new_match(SEED)
	_screen.launch_combat()
	# Le match commence : les cartes se posent pendant la distribution, avant la première action de l'IA.
	var game: Match = _screen.game
	var bird := CardInstance.new(_cards["buse_chasseresse"])
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 1)
	var frog := CardInstance.new(_cards["grenouille_sentinelle"])
	game.state.players[BATRACHIANS].board.place(frog, Board.Line.FRONT, 1)
	frog.damage = game.max_hp_of(frog) - 1
	game.state.players[BATRACHIANS].hand.clear()
	var attacked: Array[bool] = [false]
	_film_at(AnimationMoment.CARD_TAPPED, BIRDS, "pivot_ia", PIVOT_FILM_SECONDS, func(moment: AnimationMoment) -> bool:
		attacked[0] = moment.card != null
		return attacked[0])
	var began: int = Time.get_ticks_msec()
	while not attacked[0] and game.state.turn_number < 6 and Time.get_ticks_msec() - began < MAX_SCENE_SECONDS * 1000.0:
		if not _screen.is_animating() and not _screen.is_ai_thinking() and game.awaited_player() == BATRACHIANS:
			var clickable: Dictionary[String, bool] = _screen.picker.clickable_keys()
			_screen.click_key(ActionKeys.END_PHASE_BUTTON if clickable.has(ActionKeys.END_PHASE_BUTTON) else ActionKeys.PASS_BUTTON)
		await process_frame
	began = Time.get_ticks_msec()
	await _until(func() -> bool: return not _screen.is_animating() and not _screen.is_ai_thinking())
	_note("attaque de l'IA (tour %d), depuis sa déclaration" % game.state.turn_number, began)


## T23 : à deux, au tour des Batraciens, un Troubadour Batracien à qui il ne reste qu'un PV s'engage
## (« Engager et perdre 1 PV ») : il se couche, paie son PV et meurt couché ; puis une Buse Chasseresse
## adverse s'engage à son tour. Depuis T39, le Troubadour ne perd plus de PV : le temps de la scène, il
## reprend son ancienne capacité (comme dans tests/test_abilities.gd), pour filmer une carte qui meurt
## couchée.
func _scene_pivot_death() -> void:
	await _new_screen(MatchScreen.NO_AI)
	await _advance_to(BATRACHIANS, MatchState.Phase.MAIN)
	var game: Match = _screen.game
	var current_ability: CardEffect = EffectRegistry.effect_of("troubadour_batracien")
	EffectRegistry._effects["troubadour_batracien"] = ActivatedAbility.new(TapAndLockEffect.new(), 1)
	var troubadour := CardInstance.new(_cards["troubadour_batracien"])
	game.state.players[BATRACHIANS].board.place(troubadour, Board.Line.FRONT, 1)
	troubadour.damage = game.max_hp_of(troubadour) - 1
	var bird := CardInstance.new(_cards["buse_chasseresse"])
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 1)
	_screen.call("_refresh")
	_film_at(AnimationMoment.CARD_TAPPED, BATRACHIANS, "pivot_mort", 1.6)
	var began: int = Time.get_ticks_msec()
	for action: MatchAction in ActionCatalog.legal_actions(game, BATRACHIANS):
		if action.kind == MatchAction.Kind.ACTIVATE and action.card == troubadour:
			_screen.perform(action)
			break
	await _until(func() -> bool: return not _screen.is_animating())
	EffectRegistry._effects["troubadour_batracien"] = current_ability
	_note("Troubadour (ancienne capacité) : engagé, mort, une Buse engagée", began)


## T23 : à deux, en phase de combat des Batraciens, une Grenouille Sentinelle de front passe en ligne
## arrière : elle se couche à sa place, puis glisse couchée jusqu'à la nouvelle.
func _scene_pivot_line() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var mover := CardInstance.new(_cards["grenouille_sentinelle"])
	batrachians.board.place(mover, Board.Line.FRONT, 1)
	batrachians.board.place(CardInstance.new(_cards["salamandre_gardienne"]), Board.Line.FRONT, 2)
	for player: PlayerState in game.state.players:
		player.hand.clear()
	await _advance_to(BATRACHIANS, MatchState.Phase.COMBAT)
	_film_at(AnimationMoment.CARD_TAPPED, BATRACHIANS, "pivot_ligne", 0.8)
	var began: int = Time.get_ticks_msec()
	for action: MatchAction in ActionCatalog.legal_actions(game, BATRACHIANS):
		if action.kind == MatchAction.Kind.CHANGE_LINE and action.card == mover:
			_screen.perform(action)
			break
	await _until(func() -> bool: return not _screen.is_animating())
	_note("changement de ligne", began)


## T23 : à deux, au tour des Batraciens, leur commandant de ligne arrière s'active : il se couche, puis
## clignote.
func _scene_pivot_commander() -> void:
	await _new_screen(MatchScreen.NO_AI)
	var game: Match = _screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	batrachians.board.place(CardInstance.new(_cards["grenouille_sentinelle"]), Board.Line.FRONT, 1)
	await _advance_to(BATRACHIANS, MatchState.Phase.MAIN)
	_film_at(AnimationMoment.CARD_TAPPED, BATRACHIANS, "pivot_commandant", 0.6)
	var began: int = Time.get_ticks_msec()
	for action: MatchAction in ActionCatalog.legal_actions(game, BATRACHIANS):
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER:
			_screen.perform(action)
			break
	await _until(func() -> bool: return not _screen.is_animating())
	_note("commandant activé", began)


# --- Outils ----------------------------------------------------------------------------------------


## À deux : la fin de phase (ou le passe) jusqu'à cette phase du tour de ce joueur, libre de jouer.
func _advance_to(player_index: int, phase: MatchState.Phase) -> void:
	for _step: int in MAX_STEPS:
		var state: MatchState = _screen.game.state
		var free: bool = _screen.game.awaited_decision() == MatchState.Decision.PLAY
		if state.active_player_index == player_index and state.phase == phase and free:
			return
		var clickable: Dictionary[String, bool] = _screen.picker.clickable_keys()
		await _act(ActionKeys.END_PHASE_BUTTON if clickable.has(ActionKeys.END_PHASE_BUTTON) else ActionKeys.PASS_BUTTON)


## Au moment `moment` de ce joueur (-1 : n'importe lequel), si la condition (func(moment) -> bool) est
## vraie, filme l'écran ce temps, une image par image affichée : `<préfixe>_00`, `<préfixe>_01`…
func _film_at(moment: StringName, player_index: int, prefix: String, seconds: float, condition: Callable = Callable()) -> void:
	_moment_films.append([moment, player_index, prefix, seconds, condition])


func _film_from_moment(prefix: String, seconds: float) -> void:
	_shooting += 1
	await _film_frames(prefix, seconds, 1)
	_shooting -= 1


## Plusieurs prises au moment `moment` de ce joueur : une à chacun de ces instants (secondes), nommées
## `<préfixe>_00`, `<préfixe>_01`…
func _series(moment: StringName, player_index: int, times: Array[float], prefix: String) -> void:
	for index: int in times.size():
		_shoot(moment, player_index, times[index], 1.0 / maxf(AnimationSettings.TIME_SCALE, 0.001), "%s_%02d" % [prefix, index])


## Filme l'écran ce temps, une image toutes les `every` images : `<préfixe>_00`, `<préfixe>_01`…
func _film_frames(prefix: String, seconds: float, every: int) -> void:
	var began: int = Time.get_ticks_msec()
	var frame: int = 0
	var index: int = 0
	while (Time.get_ticks_msec() - began) / 1000.0 < seconds:
		await RenderingServer.frame_post_draw
		if frame % every == 0:
			_keep("%s_%02d" % [prefix, index])
			index += 1
		frame += 1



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
				if entity != null and not _turned_as(view, entity.tapped):
					_mismatches.append("%s : %s mal tournée" % [turn, entity.data.id])
				# T44 : la marque du voleur suit la condition du moteur.
				if entity != null and view.shows_thief_mark() != game.will_steal(entity):
					_mismatches.append("%s : marque du voleur de %s" % [turn, entity.data.id])
				if view.modulate.a < 1.0:
					_mismatches.append("%s : emplacement %d/%d/%d transparent" % [turn, player.index, line, slot])
			var commander: Commander = player.commander_on(line) if player.has_commanders() else null
			if commander != null and not _turned_as(_screen.board_half(player.index).commander_view(line), commander.tapped):
				_mismatches.append("%s : commandant %s mal tourné" % [turn, commander.data.id])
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


## La file vide, une carte a fini de pivoter : couchée si elle est engagée, debout sinon (T23).
func _turned_as(view: CardView, tapped: bool) -> bool:
	return not view.is_pivoting() and view.turn_degrees() == (ScreenLayout.LYING_DEGREES if tapped else 0.0)


func _new_screen(ai_index: int) -> void:
	if _screen != null:
		_screen.queue_free()
		await process_frame
	_shots.clear()
	_moment_films.clear()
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
	for film: Array in _moment_films.duplicate():
		var film_player: int = film[1]
		var condition: Callable = film[4]
		var wanted: bool = film_player < 0 or film_player == moment.player_index
		if film[0] == moment.name and wanted and (not condition.is_valid() or condition.call(moment)):
			_moment_films.erase(film)
			_film_from_moment(film[2], film[3])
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
