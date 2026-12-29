extends GutTest
## MatchScreen contre l'IA (T09) : par défaut, le joueur joue les Batraciens et l'IA les Oiseaux. L'IA
## prend le même délai après chaque action du joueur, qu'elle ait une réponse ou non, et l'écran ne
## bouge pas pendant ce délai : ni son temps de réflexion ni l'écran ne trahissent sa main. Elle passe
## sans délai. Les tests n'attendent pas ce délai (finish_ai_thinking), sauf un.

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
const PLAYED_SEED: int = 11
## Garde-fou d'une partie jouée au hasard.
const MAX_ACTIONS: int = 3000
## Le dossier des journaux de partie des tests qui en écrivent un : les autres n'en écrivent aucun.
const LOG_DIRECTORY: String = "user://test_journaux_ecran"
## L'échantillon où la musique de combat reprend en boucle : la mesure 0, juste après l'anacrouse du
## début (tools/audio/fabriquer_sons.py, recette battle_music).
const BATTLE_MUSIC_LOOP_SAMPLE: int = 89267
## T28 : la phrase de la victoire de chaque joueur, dans la fenêtre de fin et le journal.
const VICTORY_TEXTS: Array[String] = ["Victoire du Peuple du Grand-Étang !", "Victoire du Peuple des Prédateurs Aériens !"]

var screen: MatchScreen
var performed: Array[MatchAction] = []
var results: Array[ActionResult] = []


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	screen.launch_combat()
	performed.clear()
	results.clear()
	screen.action_performed.connect(
		func(action: MatchAction, result: ActionResult) -> void:
			performed.append(action)
			results.append(result)
	)


## Contre l'IA, l'écran d'avant-combat présente le match ; il commence quand le joueur le lance.
func test_against_the_ai_the_pre_combat_screen_comes_first() -> void:
	screen.start_new_match(SEED)
	assert_true(screen.pre_combat_screen().visible)
	assert_true(screen.pre_combat_screen().has_launch_focus(), "Entrée lance le combat, pas un bouton caché")
	assert_null(screen.game, "le match n'existe pas encore")
	assert_false(screen.is_ai_thinking())
	assert_eq(screen.pre_combat_screen().objective_heading(), "Votre condition de victoire : Contenir l'invasion")
	screen.pre_combat_screen().launch()
	assert_false(screen.pre_combat_screen().visible)
	assert_not_null(screen.game)
	assert_true(screen.is_ai_thinking(), "les Prédateurs Aériens commencent")


## La musique d'avant-combat accompagne l'écran d'avant-combat ; la musique de combat part au lancement
## du combat (T16).
func test_each_screen_has_its_music() -> void:
	var sound: SoundPlayer = screen.sound_player()
	assert_true(screen.is_music_playing(), "le combat est lancé")
	assert_eq(sound.current_music(), SoundTable.Sound.BATTLE_MUSIC)
	screen.start_new_match(SEED)
	assert_true(screen.is_music_playing(), "l'écran d'avant-combat")
	assert_eq(sound.current_music(), SoundTable.Sound.PRE_COMBAT_MUSIC)
	screen.pre_combat_screen().launch()
	assert_true(screen.is_music_playing())
	assert_eq(sound.current_music(), SoundTable.Sound.BATTLE_MUSIC)


## La musique boucle sur son point de reprise : son import le fixe (loop_offset), et une réimportation
## pourrait l'effacer. Godot tronque loop_offset en un numéro d'échantillon : c'est lui qui doit tomber
## juste, sans quoi le raccord, cousu à l'échantillon près, se décale.
func test_the_battle_music_loops_from_its_first_bar() -> void:
	var music: AudioStreamOggVorbis = load(SoundLibrary.new().path_of(SoundTable.Sound.BATTLE_MUSIC)) as AudioStreamOggVorbis
	assert_not_null(music)
	assert_true(music.loop)
	var loop_sample: int = int(music.loop_offset * music.packet_sequence.sampling_rate)
	assert_eq(loop_sample, BATTLE_MUSIC_LOOP_SAMPLE, "l'anacrouse du début ne se rejoue pas")
	assert_lt(music.loop_offset, music.get_length())


## Critère T10 : le bouton lance le match avec la bonne configuration.
func test_the_match_starts_with_the_commanders_placed_before_the_combat() -> void:
	screen.start_new_match(SEED)
	screen.pre_combat_screen().swap_commanders()
	screen.pre_combat_screen().launch()
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	assert_eq(batrachians.front_commander.data.id, "pretresse_du_grand_etang")
	assert_eq(batrachians.back_commander.data.id, "general_batracien")
	assert_eq(screen.game.state.players[BIRDS].front_commander.data.id, "seigneur_des_serres")
	assert_eq(screen.seed_value, SEED)


func test_by_default_the_player_faces_the_ai_which_plays_the_birds() -> void:
	assert_eq(screen.ai_player_index, BIRDS)
	assert_eq(screen.viewer_index, BATRACHIANS)
	assert_true(screen.is_ai_thinking(), "les Prédateurs Aériens commencent : l'IA réfléchit")
	assert_true(screen.picker.actions.is_empty(), "le joueur attend")
	assert_string_contains(screen.instruction_text(), "Peuple des Prédateurs Aériens réfléchit…")


func test_the_player_sees_only_his_own_hand() -> void:
	_play_ai_turn()
	for view: CardView in screen.hand_views(BATRACHIANS):
		assert_not_null(view.card)
	assert_eq(screen.hand_views(BIRDS).size(), screen.game.state.players[BIRDS].hand.size())
	for view: CardView in screen.hand_views(BIRDS):
		assert_null(view.card, "la main de l'IA reste face cachée")


func test_the_ai_plays_after_its_delay() -> void:
	await wait_seconds(MatchScreen.AI_DELAY_SECONDS * 1.5)
	assert_false(performed.is_empty(), "l'IA a joué")
	assert_eq(performed[0].player_index, BIRDS)
	assert_true(results[0].ok)


func test_the_ai_plays_its_whole_turn_then_hands_over() -> void:
	_play_ai_turn()
	assert_false(screen.is_ai_thinking())
	assert_eq(screen.game.awaited_player(), BATRACHIANS)
	assert_eq(screen.game.state.active_player_index, BATRACHIANS)
	assert_false(screen.picker.actions.is_empty(), "le joueur a la main")
	for action: MatchAction in performed:
		assert_eq(action.player_index, BIRDS)
	for result: ActionResult in results:
		assert_true(result.ok, result.reason)


func test_the_player_cannot_act_while_the_ai_thinks() -> void:
	_play_ai_turn()
	screen.perform(screen.picker.actions[0])
	assert_true(screen.is_ai_thinking())
	var count: int = performed.size()
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	var human_action := ActionCatalog.legal_actions(screen.game, BATRACHIANS)
	if not human_action.is_empty():
		screen.perform(human_action[0])
	assert_eq(performed.size(), count, "rien n'est joué pendant le délai")


## GDD : le même délai, que l'IA ait un sort rapide jouable ou non. Pendant ce délai, l'écran ne
## montre rien qui dise si le moteur attend l'IA : ni le plateau, ni la phase, ni le journal.
func test_the_ai_takes_the_same_delay_whether_or_not_it_has_an_answer() -> void:
	var without_answer: Array[String] = _screen_after_a_player_action(false)
	before_each()
	var with_answer: Array[String] = _screen_after_a_player_action(true)
	assert_eq_deep(with_answer, without_answer)


## Le joueur lance Éclosion. Si l'IA peut répondre, le sort attend en zone de résolution ; sinon, il
## se résout aussitôt et deux Têtards paraissent. Pendant le délai, l'écran est le même.
func test_the_screen_holds_the_player_spell_whether_or_not_the_ai_can_answer() -> void:
	var without_answer: Array[String] = _screen_after_a_player_spell(false)
	before_each()
	var with_answer: Array[String] = _screen_after_a_player_spell(true)
	assert_eq_deep(with_answer, without_answer)


## Le joueur attaque. Si l'IA peut répondre, l'attaque l'attend ; sinon, elle se résout aussitôt.
## Pendant le délai, l'écran est le même, flèche de l'attaque comprise.
func test_the_screen_holds_the_player_attack_whether_or_not_the_ai_can_answer() -> void:
	var without_answer: Array[String] = _screen_after_a_player_attack(false)
	before_each()
	var with_answer: Array[String] = _screen_after_a_player_attack(true)
	assert_eq_deep(with_answer, without_answer)
	assert_string_contains(with_answer[-1], "flèche visible, attaque en cours", "la flèche montre l'attaque")


## Après une attaque, l'IA prend un délai un peu plus long avant son action suivante : le temps de
## voir la flèche et ce qu'a fait l'attaque. Après ses autres actions, le délai habituel.
func test_after_an_attack_the_ai_takes_a_longer_delay() -> void:
	screen.ai = AttackingAi.new(BIRDS)
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	batrachians.hand.clear()
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	batrachians.board.place(frog, Board.Line.FRONT, 0)
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	screen.game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	assert_eq(screen.ai_delay_seconds(), MatchScreen.AI_DELAY_SECONDS, "avant sa première action")
	var attacks: int = 0
	for _step: int in MAX_ACTIONS:
		if not screen.is_ai_thinking():
			break
		var count: int = performed.size()
		screen.finish_ai_thinking()
		var last_seen: MatchAction = null
		for action: MatchAction in performed.slice(count):
			if action.kind != MatchAction.Kind.PASS:
				last_seen = action
		if last_seen == null or not screen.is_ai_thinking():
			continue
		var attacked: bool = last_seen.kind == MatchAction.Kind.ATTACK
		attacks += 1 if attacked else 0
		var expected: float = MatchScreen.AI_ATTACK_DELAY_SECONDS if attacked else MatchScreen.AI_DELAY_SECONDS
		assert_eq(screen.ai_delay_seconds(), expected, "après %s" % MatchAction.Kind.keys()[last_seen.kind])
	assert_gt(attacks, 0, "l'IA a attaqué, puis joué encore")
	assert_lt(MatchScreen.AI_ATTACK_DELAY_SECONDS, 1.0, "le délai reste sous la seconde")


## Le délai passé, l'écran rattrape le moteur : le sort du joueur, qui attendait dans la zone de
## résolution, s'y résout ; les Têtards d'Éclosion paraissent, au plateau et au journal.
func test_after_the_delay_the_screen_shows_the_player_action() -> void:
	_screen_after_a_player_spell(false)
	var held_log: String = screen.log_text()
	var held_board: String = _board_text()
	assert_eq(screen.resolution_views().size(), 1, "pendant le délai, le sort attend dans la zone")
	screen.finish_ai_thinking()
	assert_ne(screen.log_text(), held_log, "le journal reprend")
	assert_ne(_board_text(), held_board, "le plateau montre les Têtards")
	assert_eq(screen.resolution_views().size(), 0, "le sort est résolu")


## T15 : ce qui précède toute réponse possible s'anime sans attendre le délai de l'IA. Le Têtard que le
## joueur invoque paraît aussitôt, que l'IA puisse y répondre ou non : son invocation ne dépend pas de
## sa main.
func test_during_the_delay_the_player_sees_his_own_summon() -> void:
	for ai_has_answer: bool in [false, true]:
		before_each()
		_play_ai_turn()
		_give_the_birds_an_answer(ai_has_answer)
		var token: MatchAction = null
		for action: MatchAction in screen.picker.actions:
			if action.kind == MatchAction.Kind.SUMMON_TERRAIN_TOKEN:
				token = action
				break
		screen.perform(token)
		assert_true(screen.is_ai_thinking(), "l'IA prend son délai")
		var view: CardView = screen.slot_view(BATRACHIANS, token.place.line, token.place.slot)
		assert_not_null(view.card, "le Têtard est déjà là")
		if view.card != null:
			assert_eq(view.card.data.id, "tetard")


## À la fin du combat du joueur, l'IA qui a un sort rapide a une fenêtre en fin de tour ; sans sort
## rapide, son tour commence aussitôt. L'écran est le même pendant le délai, puis encore le même une
## fois le délai passé : elle passe sans délai, ce qui ne se voit pas.
func test_the_ai_passes_without_delay() -> void:
	var without_answer: Array[String] = _screen_after_the_player_combat(false)
	screen.finish_ai_thinking()
	without_answer.append_array(_shown())
	before_each()
	var with_answer: Array[String] = _screen_after_the_player_combat(true)
	screen.finish_ai_thinking()
	with_answer.append_array(_shown())
	assert_eq_deep(with_answer, without_answer)
	assert_true(screen.is_ai_thinking(), "l'IA a passé, puis réfléchit à son tour")
	assert_eq(screen.game.state.active_player_index, BIRDS)


## Le joueur ne voit jamais les cartes que l'IA regarde sur son deck (Bubos, Grand-Duc Stratège).
func test_the_player_never_sees_the_cards_the_ai_looks_at() -> void:
	screen.game.state.players[BIRDS].swap_commanders()
	screen.ai = LookingAi.new(BIRDS)
	for _step: int in MAX_ACTIONS:
		if screen.game.awaited_decision() == MatchState.Decision.DECK_ORDER or not screen.is_ai_thinking():
			break
		screen.finish_ai_thinking()
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.DECK_ORDER, "l'IA regarde son deck")
	assert_false(screen.deck_order_panel().visible)
	screen.finish_ai_thinking()
	assert_ne(screen.game.awaited_decision(), MatchState.Decision.DECK_ORDER, "l'IA a remis ses cartes")
	assert_false(screen.deck_order_panel().visible)


## Même une IA boguée, bloquée au moment de remettre ses cartes, ne les montre pas au joueur.
func test_a_stuck_ai_does_not_show_the_cards_it_looks_at() -> void:
	screen.game.state.players[BIRDS].swap_commanders()
	screen.ai = LookingThenStuckAi.new(BIRDS)
	for _step: int in MAX_ACTIONS:
		if not screen.is_ai_thinking():
			break
		screen.finish_ai_thinking()
	assert_push_error("L'IA ne peut plus jouer : elle n'a aucune action")
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	assert_false(screen.deck_order_panel().visible)


## Si l'IA ne peut plus jouer (un bug), l'écran le dit au lieu de rester sur « réfléchit… ».
func test_an_ai_without_action_stops_with_a_clear_message() -> void:
	screen.ai = StuckAi.new(BIRDS)
	screen.finish_ai_thinking()
	assert_push_error("L'IA ne peut plus jouer : elle n'a aucune action")
	assert_false(screen.is_ai_thinking())
	assert_string_contains(screen.instruction_text(), "L'IA ne peut plus jouer : elle n'a aucune action.")
	assert_string_contains(screen.instruction_text(), "graine %d" % SEED)


func test_an_ai_action_refused_by_the_engine_stops_with_a_clear_message() -> void:
	screen.ai = RefusedAi.new(BIRDS)
	screen.finish_ai_thinking()
	assert_push_error("L'IA ne peut plus jouer : « Terminer la phase")
	assert_false(screen.is_ai_thinking())
	assert_string_contains(screen.instruction_text(), "refusée")
	assert_eq(results.size(), 1)
	assert_false(results[0].ok)


## Le délai passé, l'IA sans réponse utile passe : le joueur reprend la main, comme sans sort rapide.
func test_after_its_delay_the_ai_without_a_useful_answer_hands_back() -> void:
	_screen_after_a_player_action(true)
	screen.finish_ai_thinking()
	assert_false(screen.is_ai_thinking())
	assert_eq(screen.game.awaited_player(), BATRACHIANS)
	assert_false(screen.picker.actions.is_empty())


## Une partie entière : le joueur joue au hasard parmi les actions de l'écran, l'IA joue les Oiseaux.
func test_a_whole_match_against_the_ai_ends() -> void:
	screen.start_new_match(PLAYED_SEED)
	screen.launch_combat()
	var rng := RandomNumberGenerator.new()
	rng.seed = PLAYED_SEED
	var steps: int = 0
	while not screen.game.state.is_over() and steps < MAX_ACTIONS:
		steps += 1
		if screen.is_ai_thinking():
			screen.finish_ai_thinking()
			continue
		assert_eq(screen.viewer_index, BATRACHIANS)
		var actions: Array[MatchAction] = screen.picker.actions
		if actions.is_empty():
			fail_test("le joueur n'a aucune action et l'IA ne réfléchit pas")
			return
		screen.perform(actions[rng.randi_range(0, actions.size() - 1)])
	assert_true(screen.game.state.is_over(), "la partie se termine")
	assert_true(screen.is_end_panel_open())
	# Le grand titre de la fin, vu par le joueur : sa victoire, ou sa défaite face à l'IA.
	var lost: bool = screen.game.state.winner_index == screen.ai_player_index
	assert_eq(screen.end_title_text(), MatchScreen.DEFEAT_TITLE if lost else MatchScreen.VICTORY_TITLE)
	# Critère T28 : contre l'IA aussi, la phrase du gagnant, la même dans le journal.
	assert_eq(screen.end_text(), VICTORY_TEXTS[screen.game.state.winner_index])
	assert_has(screen.match_log.lines, screen.end_text())
	# La musique de combat laisse la place au jingle de la fin (T16).
	var jingle: SoundTable.Sound = SoundTable.Sound.DEFEAT if lost else SoundTable.Sound.VICTORY
	assert_eq(screen.sound_player().current_music(), jingle)
	for result: ActionResult in results:
		assert_true(result.ok, result.reason)


# --- Journal de la partie ------------------------------------------------------------------------


## Chaque partie écrit son journal dans un fichier, nommé avec sa graine : un en-tête, avec la place
## des commandants choisie avant le combat, puis chaque ligne du journal, dès qu'elle arrive.
func test_each_match_writes_its_log_to_a_file() -> void:
	screen.log_directory = LOG_DIRECTORY
	screen.start_new_match(SEED)
	screen.pre_combat_screen().swap_commanders()
	screen.launch_combat()
	_play_ai_turn()
	var path: String = screen.log_file.path
	assert_string_starts_with(path, LOG_DIRECTORY)
	assert_string_ends_with(path, "_graine-%d.txt" % SEED)
	var lines: Array[String] = _file_lines(path)
	assert_eq_deep(lines.slice(0, 6), [
		"Praedoria — journal de partie",
		"L'invasion du Grand-Étang — Marécage",
		"Graine : 7",
		"IA : Peuple des Prédateurs Aériens",
		"Peuple du Grand-Étang : Litoria, Prêtresse du Grand-Étang (front), Torita, Shogun Kaeru (arrière).",
		"Peuple des Prédateurs Aériens : Eprex, Seigneur des Serres (front), Bubos, Grand-Duc Stratège (arrière).",
	])
	assert_string_starts_with(lines[6], "Partie lancée le ")
	assert_eq(lines[7], "")
	assert_gt(screen.match_log.lines.size(), 4, "l'IA a joué son tour")
	assert_eq_deep(lines.slice(8), screen.match_log.lines)
	_remove_log_files()


## Une IA qui ne peut plus jouer (un bug) le dit aussi dans le journal de la partie.
func test_a_stuck_ai_is_noted_in_the_log_file() -> void:
	screen.log_directory = LOG_DIRECTORY
	screen.start_new_match(SEED)
	screen.launch_combat()
	screen.ai = StuckAi.new(BIRDS)
	screen.finish_ai_thinking()
	assert_push_error("L'IA ne peut plus jouer : elle n'a aucune action")
	assert_eq(
		_file_lines(screen.log_file.path)[-1],
		"L'IA ne peut plus jouer : elle n'a aucune action. C'est un bug à étudier (graine 7)."
	)
	_remove_log_files()


# --- Outils ---------------------------------------------------------------------------------------


## Les lignes de ce fichier, sans la fin de ligne qui suit la dernière.
static func _file_lines(path: String) -> Array[String]:
	var lines: Array[String] = []
	lines.assign(FileAccess.get_file_as_string(path).split("\n"))
	if not lines.is_empty() and lines[-1] == "":
		lines.pop_back()
	return lines


## Ferme le journal de la partie (une nouvelle partie le ferme), puis efface les journaux du test.
func _remove_log_files() -> void:
	screen.start_new_match(SEED)
	for file_name: String in DirAccess.get_files_at(LOG_DIRECTORY):
		DirAccess.remove_absolute(LOG_DIRECTORY.path_join(file_name))
	DirAccess.remove_absolute(LOG_DIRECTORY)


## Laisse l'IA jouer jusqu'à ce que le joueur ait la main.
func _play_ai_turn() -> void:
	for _step: int in MAX_ACTIONS:
		if not screen.is_ai_thinking():
			return
		screen.finish_ai_thinking()


## Au premier tour du joueur, l'IA a un Oiseau en jeu et, en main, un sort rapide qu'elle peut lancer
## sur lui, ou rien ; le joueur invoque le Têtard du Marécage, ce à quoi elle pourrait répondre.
## Renvoie ce que montre l'écran pendant le délai qui suit.
func _screen_after_a_player_action(ai_has_answer: bool) -> Array[String]:
	_play_ai_turn()
	_give_the_birds_an_answer(ai_has_answer)
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	var token: MatchAction = null
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.SUMMON_TERRAIN_TOKEN:
			token = action
			break
	screen.perform(token)
	var expected_awaited: int = BIRDS if ai_has_answer else BATRACHIANS
	assert_eq(screen.game.awaited_player(), expected_awaited, "le moteur attend l'IA seulement si elle peut répondre")
	return _shown()


## Au premier tour du joueur, il refuse le Têtard puis termine ses phases principale et de combat,
## sans carte en main. L'IA, qui passe toujours quand elle le peut, a un Oiseau en jeu et, en main, un
## sort rapide qu'elle peut lancer sur lui, ou rien. Renvoie ce que montre l'écran pendant le délai qui
## suit la fin du combat.
func _screen_after_the_player_combat(ai_has_answer: bool) -> Array[String]:
	_play_ai_turn()
	screen.ai = PassingAi.new(BIRDS)
	_player_plays(MatchAction.Kind.PASS)
	_player_plays(MatchAction.Kind.END_PHASE)
	assert_eq(screen.game.state.phase, MatchState.Phase.COMBAT)
	screen.game.state.players[BATRACHIANS].hand.clear()
	_give_the_birds_an_answer(ai_has_answer)
	_player_plays(MatchAction.Kind.END_PHASE, false)
	if ai_has_answer:
		assert_eq(screen.game.awaited_decision(), MatchState.Decision.PHASE_WINDOW, "sa fenêtre de fin de tour")
	else:
		assert_eq(screen.game.state.active_player_index, BIRDS, "son tour a commencé")
	assert_eq(screen.game.awaited_player(), BIRDS)
	return _shown()


## Au premier tour du joueur, il refuse le Têtard, puis lance Éclosion. L'IA, qui passe toujours quand
## elle le peut, a un Oiseau en jeu et, en main, un sort rapide qu'elle peut lancer sur lui, ou rien.
## Renvoie ce que montre l'écran pendant le délai qui suit.
func _screen_after_a_player_spell(ai_has_answer: bool) -> Array[String]:
	_play_ai_turn()
	screen.ai = PassingAi.new(BIRDS)
	_player_plays(MatchAction.Kind.PASS)
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	batrachians.hand.clear()
	batrachians.hand.append(CardInstance.new(_card("res://data/deck_batrachians.csv", "eclosion")))
	batrachians.resources = RulesConfig.MAX_RESOURCES
	_give_the_birds_an_answer(ai_has_answer)
	var spell: MatchAction = null
	for action: MatchAction in ActionCatalog.legal_actions(screen.game, BATRACHIANS):
		if action.kind == MatchAction.Kind.CAST_SPELL:
			spell = action
			break
	screen.perform(spell)
	var expected_awaited: int = BIRDS if ai_has_answer else BATRACHIANS
	assert_eq(screen.game.awaited_player(), expected_awaited, "le moteur attend l'IA seulement si elle peut répondre")
	return _shown()


## Au premier tour du joueur, une Grenouille Sentinelle au front 1 ; il refuse le Têtard, passe en
## phase de combat et attaque une créature du front des Oiseaux. L'IA, qui passe toujours quand elle
## le peut, a en main un sort rapide qu'elle peut lancer, ou rien. Renvoie ce que montre l'écran
## pendant le délai qui suit l'attaque.
func _screen_after_a_player_attack(ai_has_answer: bool) -> Array[String]:
	_play_ai_turn()
	screen.ai = PassingAi.new(BIRDS)
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	screen.game.state.players[BATRACHIANS].board.place(frog, Board.Line.FRONT, 0)
	var birds: PlayerState = screen.game.state.players[BIRDS]
	if birds.board.entities_in(Board.Line.FRONT).is_empty():
		var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
		birds.board.place(bird, Board.Line.FRONT, 0)
	_player_plays(MatchAction.Kind.PASS)
	_player_plays(MatchAction.Kind.END_PHASE)
	assert_eq(screen.game.state.phase, MatchState.Phase.COMBAT)
	_give_the_birds_an_answer(ai_has_answer)
	var attack: MatchAction = null
	for action: MatchAction in ActionCatalog.legal_actions(screen.game, BATRACHIANS):
		if action.kind == MatchAction.Kind.ATTACK and action.card == frog:
			attack = action
			break
	screen.perform(attack)
	var expected_awaited: int = BIRDS if ai_has_answer else BATRACHIANS
	assert_eq(screen.game.awaited_player(), expected_awaited, "le moteur attend l'IA seulement si elle peut répondre")
	return _shown()


## Un Oiseau en ligne arrière des Oiseaux ; en main, un sort rapide à lancer sur lui, ou rien.
func _give_the_birds_an_answer(ai_has_answer: bool) -> void:
	var birds: PlayerState = screen.game.state.players[BIRDS]
	birds.hand.clear()
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		if birds.board.is_free(Board.Line.BACK, slot):
			var bird := CardInstance.new(_card("res://data/deck_birds.csv", "hibou_grand_duc"))
			birds.board.place(bird, Board.Line.BACK, slot)
			break
	if ai_has_answer:
		birds.hand.append(CardInstance.new(_card("res://data/deck_birds.csv", "cri_de_chasse")))
		birds.resources = RulesConfig.MAX_RESOURCES


## Le joueur joue l'action de ce type ; puis, sauf avis contraire, l'IA prend son délai et passe.
func _player_plays(kind: MatchAction.Kind, finish: bool = true) -> void:
	var played: MatchAction = null
	for action: MatchAction in screen.picker.actions:
		if action.kind == kind:
			played = action
			break
	assert_not_null(played, "le joueur peut jouer %s" % MatchAction.Kind.keys()[kind])
	screen.perform(played)
	if finish:
		screen.finish_ai_thinking()


## Ce que montre l'écran : délai, actions, question, consigne, phase, journal, plateau, zone de
## résolution et flèche de l'attaque (en dernier).
func _shown() -> Array[String]:
	var shown: Array[String] = [
		str(screen.is_ai_thinking()), str(screen.picker.actions.size()), str(screen.is_response_question_open()),
		screen.instruction_text(), screen.phase_text(), screen.log_text(), _board_text(),
		str(screen.resolution_views().size()), _arrow_text(),
	]
	return shown


## La flèche de l'attaque : visible ou non, attaque en cours ou finie, et les emplacements qu'elle relie.
func _arrow_text() -> String:
	var arrow: AttackArrow = screen.attack_arrow()
	return "flèche %s, attaque %s, de %s vers %s" % [
		"visible" if arrow.visible else "cachée", "en cours" if arrow.is_pointing() else "finie",
		_slot_name(arrow.from_view), _slot_name(arrow.to_view),
	]


func _slot_name(view: Control) -> String:
	for player_index: int in RulesConfig.PLAYER_COUNT:
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				if screen.slot_view(player_index, line, slot) == view:
					return "%d:%s" % [player_index, ActionLabels.place_name(BoardPlace.new(line, slot))]
	return "rien"


func _board_text() -> String:
	var ids: Array[String] = []
	for player_index: int in RulesConfig.PLAYER_COUNT:
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				var view: CardView = screen.slot_view(player_index, line, slot)
				ids.append(view.card.data.id if view.card != null else "-")
	return ",".join(ids)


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


## Une IA qui attaque dès qu'elle le peut.
class AttackingAi:
	extends AiPlayer

	func choose_action(game: Match) -> MatchAction:
		for action: MatchAction in ActionCatalog.legal_actions(game, player_index):
			if action.kind == MatchAction.Kind.ATTACK:
				return action
		return super.choose_action(game)


## Une IA qui active le Bubos, Grand-Duc Stratège dès qu'elle le peut : elle regarde son deck.
class LookingAi:
	extends AiPlayer

	func choose_action(game: Match) -> MatchAction:
		for action: MatchAction in ActionCatalog.legal_actions(game, player_index):
			if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER and action.commander_line == Board.Line.FRONT:
				return action
		return super.choose_action(game)


## Une IA boguée, qui regarde son deck puis n'a aucune action pour remettre ses cartes.
class LookingThenStuckAi:
	extends LookingAi

	func choose_action(game: Match) -> MatchAction:
		if game.awaited_decision() == MatchState.Decision.DECK_ORDER:
			return null
		return super.choose_action(game)


## Une IA boguée, qui n'a aucune action.
class StuckAi:
	extends AiPlayer

	func choose_action(_game: Match) -> MatchAction:
		return null


## Une IA boguée, qui joue une action que le moteur refuse : finir la phase du joueur.
class RefusedAi:
	extends AiPlayer

	func choose_action(_game: Match) -> MatchAction:
		return MatchAction.new(MatchAction.Kind.END_PHASE, RulesConfig.PLAYER_COUNT - 1 - player_index)
