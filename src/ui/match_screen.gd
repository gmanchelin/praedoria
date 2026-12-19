class_name MatchScreen
extends Control
## L'écran du match du POC. Le plateau reste fixe, les Batraciens en bas. Par défaut, le joueur joue
## les Batraciens contre l'IA, qui joue les Oiseaux (T09) : on ne voit que la main du joueur. Avec
## l'argument --deux-joueurs, deux joueurs jouent sur le même écran (T08a) : on voit la main du joueur
## dont le moteur attend la décision, celle de l'autre face cachée.
##
## GDD : l'IA prend le même bref délai après chaque action du joueur, qu'elle ait une réponse ou non.
## Pendant ce délai, l'écran ne bouge plus (plateau, phase, journal) : rien ne dit si le moteur
## l'attend. Elle passe sans délai, ce qui ne se voit pas ; avant chacune de ses autres actions, elle
## reprend ce délai, pour qu'on la voie jouer.
##
## L'écran ne contient aucune règle : il affiche l'état du moteur et ne propose que les actions que le
## moteur énumère (ActionCatalog). Les clics les trient (ActionPicker) ; l'action choisie passe par
## l'API du match. Une carte qu'on ne peut pas jouer est grisée.
##
## Une flèche (AttackArrow) relie chaque attaque à sa cible : elle suit la cible qui change de place,
## pointe la nouvelle cible d'un replay, et s'efface une fois l'attaque finie.
##
## La musique de combat part de son début au lancement du combat ; l'écran d'avant-combat est
## silencieux. Le fichier boucle de lui-même : après l'intro, il reprend au point fixé dans son import
## (loop_offset).
##
## Chaque partie écrit son journal dans un fichier (MatchLogFile), dans log_directory : on peut la
## relire après coup pour retrouver une situation de jeu non voulue.

## Une action vient d'être jouée par l'API du match (refusée si result.ok est faux).
signal action_performed(action: MatchAction, result: ActionResult)

## Les Batraciens (joueur 0) en bas, les Oiseaux (joueur 1) en haut.
const BOTTOM_PLAYER: int = 0
const TOP_PLAYER: int = 1
const RIGHT_PANEL_WIDTH: float = 470
## La question de la réponse s'affiche dans la colonne de droite, plus étroite que le milieu de l'écran.
const RESPONSE_TEXT_WIDTH: float = 420
const FONT_SIZE: int = 14
const BACKGROUND_COLOR: Color = Color(0.06, 0.07, 0.09)
const NOTICE_COLOR: Color = Color(1.0, 0.5, 0.45)
const ACTIVE_MARKER: String = "▶ "
const LIT_COUNTER: String = "●"
const UNLIT_COUNTER: String = "○"
## GDD, Quand jouer un sort rapide : la question posée quand le joueur a un sort rapide jouable.
const RESPONSE_QUESTION: String = (
	"Votre adversaire vient d'effectuer une action pour laquelle vous avez une réponse en main."
	+ " Voulez-vous répondre ?"
)
## La même question, quand l'action est une attaque : elle dit qui attaque qui.
const ATTACK_RESPONSE_QUESTION: String = "%s. Vous avez une réponse en main : voulez-vous répondre ?"
## Pendant la pioche et la fin de tour, personne ne vient d'agir : la question change de mots.
const PHASE_WINDOW_QUESTION: String = "Vous avez un sort rapide jouable à ce moment du tour. Voulez-vous le jouer ?"
## Rejouer une partie : godot --path . -- --seed=1234
const SEED_ARGUMENT: String = "--seed="
## Jouer à deux sur le même écran : godot --path . -- --deux-joueurs
const TWO_PLAYERS_ARGUMENT: String = "--deux-joueurs"
## ai_player_index sans IA : deux joueurs sur le même écran.
const NO_AI: int = -1
## Le délai de l'IA, le même après chaque action du joueur (moins d'une seconde, GDD).
const AI_DELAY_SECONDS: float = 0.6
## Après une attaque de l'IA, son délai avant l'action suivante est un peu plus long : le temps de voir
## la flèche de l'attaque et ce qu'elle a fait. Il reste sous la seconde.
const AI_ATTACK_DELAY_SECONDS: float = 0.9
## Garde-fou : l'IA ne joue jamais autant d'actions d'affilée sans délai.
const MAX_AI_ACTIONS_AT_ONCE: int = 100
const MAX_RANDOM_SEED: int = 1000000
const BATTLE_MUSIC_PATH: String = "res://data/audio/battle_music.ogg"
## Le dossier des journaux de partie. Sous Windows : %APPDATA%\Godot\app_userdata\Praedoria\journaux.
const LOG_DIRECTORY: String = "user://journaux"
## Les décisions où la liste des choix montre d'emblée toutes les actions possibles.
const LISTED_DECISIONS: Array[MatchState.Decision] = [
	MatchState.Decision.RESPOND, MatchState.Decision.PHASE_WINDOW, MatchState.Decision.TERRAIN_TOKEN,
	MatchState.Decision.NEW_ATTACK_TARGET, MatchState.Decision.HAND_DISCARD, MatchState.Decision.EFFECT_DISCARD,
]
const PHASE_NAMES: Dictionary[MatchState.Phase, String] = {
	MatchState.Phase.NOT_STARTED: "Avant le match",
	MatchState.Phase.DRAW: "Pioche",
	MatchState.Phase.MAIN: "Phase principale",
	MatchState.Phase.COMBAT: "Phase de combat",
	MatchState.Phase.END: "Fin de tour",
}

var game: Match = null
var seed_value: int = 0
var match_log: MatchLog = null
var picker: ActionPicker = ActionPicker.new()
## Le joueur dont on voit la main : le joueur face à l'IA, ou, à deux, celui que le moteur attend.
var viewer_index: int = 0
## Le joueur que joue l'IA, ou NO_AI. À choisir avant que l'écran n'entre dans l'arbre ; il vaut pour
## chaque nouveau match.
var ai_player_index: int = TOP_PLAYER
## Le dossier où chaque partie écrit son journal ; vide, aucun fichier (les tests). À choisir avant que
## l'écran n'entre dans l'arbre ; il vaut pour chaque nouveau match.
var log_directory: String = LOG_DIRECTORY
## Le fichier du journal de la partie en cours, ou null.
var log_file: MatchLogFile = null

var _factory: MatchFactory = MatchFactory.new()
## Les textes des infobulles des cartes, rechargés à chaque match avec data/.
var _glossary: CardGlossary = CardGlossary.new()
var _names: Array[String] = []
## Le joueur a vu la question de la réponse et choisi de répondre : elle ne revient qu'après la
## prochaine action.
var _response_answered: bool = false
## Le dernier message d'erreur, effacé au prochain clic utile.
var _notice: String = ""
## La fenêtre de fin de match s'est ouverte : fermée, elle laisse voir le plateau final.
var _end_shown: bool = false
## L'IA du match, ou null à deux joueurs. Un test peut la remplacer après start_new_match.
var ai: AiPlayer = null
var _ai_timer: Timer
## L'IA réfléchit (son délai court) : le joueur attend.
var _ai_thinking: bool = false
## Après une action du joueur, l'écran reste tel quel jusqu'à la fin du délai de l'IA ; les lignes du
## journal attendent avec lui.
var _view_held: bool = false
var _held_log_lines: Array[String] = []
## Pourquoi l'IA ne peut plus jouer (un bug), ou vide.
var _ai_failure: String = ""

var _hand_rows: Array[HBoxContainer] = []
var _info_labels: Array[Label] = []
## Les emplacements, par « joueur:ligne:emplacement ».
var _slot_views: Dictionary[String, CardView] = {}
## Les commandants, par « joueur:ligne ».
var _commander_views: Dictionary[String, CardView] = {}
var _deck_views: Array[CardView] = []
var _discard_views: Array[CardView] = []
## Les éléments qui ont une clé, à mettre en surbrillance après chaque clic.
var _keyed_views: Array[CardView] = []
var _viewer_hand_views: Array[CardView] = []
var _header_label: Label
var _phase_label: Label
var _instruction_label: Label
var _notice_label: Label
var _end_phase_button: Button
var _swap_button: Button
var _pass_button: Button
var _cancel_button: Button
var _resolution_row: HBoxContainer
var _choices_hint: Label
var _choices_box: VBoxContainer
var _log_text: RichTextLabel
var _response_panel: ModalPanel
var _response_label: Label
var _discard_panel: ModalPanel
var _deck_order_panel: DeckOrderPanel
## L'écran d'avant-combat, et la configuration du match qu'il présente avant de le lancer.
var _pre_combat: PreCombatScreen
var _setup: MatchSetup = null
var _discard_grid: GridContainer
var _end_panel: ModalPanel
var _end_label: Label
## La question « Que voulez-vous faire ? », quand les éléments cliqués désignent plusieurs actions.
var _choice_panel: ModalPanel
var _choice_box: VBoxContainer
var _choice_actions: Array[MatchAction] = []
var _attack_arrow: AttackArrow
## L'attaque que montre la flèche tant qu'elle n'est pas finie : son attaquant et sa cible, ou null.
var _arrow_attacker: CardInstance = null
var _arrow_target: CardInstance = null
var _music: AudioStreamPlayer


func _ready() -> void:
	if OS.get_cmdline_user_args().has(TWO_PLAYERS_ARGUMENT):
		ai_player_index = NO_AI
	_build_layout()
	start_new_match(_initial_seed())


## Le jeu se ferme, ou l'écran quitte l'arbre : le fichier du journal se ferme avec lui.
func _exit_tree() -> void:
	_close_log_file()


## Monte un nouveau match du POC avec cette graine. Contre l'IA, l'écran d'avant-combat le présente
## d'abord, et le joueur le lance (launch_combat) ; à deux joueurs, il se lance aussitôt.
func start_new_match(new_seed: int) -> void:
	seed_value = new_seed
	_response_answered = false
	_end_shown = false
	_notice = ""
	_ai_timer.stop()
	_music.stop()
	_ai_thinking = false
	_view_held = false
	_held_log_lines.clear()
	_ai_failure = ""
	_close_log_file()
	_attack_arrow.clear()
	_arrow_attacker = null
	_arrow_target = null
	ai = AiPlayer.new(ai_player_index) if ai_player_index != NO_AI else null
	_log_text.clear()
	for panel: ModalPanel in [_response_panel, _discard_panel, _end_panel, _choice_panel, _deck_order_panel]:
		panel.close()
	game = null
	_pre_combat.visible = false
	_setup = _factory.create_poc_setup(new_seed)
	if _setup == null:
		_show_failure("Impossible de monter le match :\n" + "\n".join(_factory.errors))
		return
	if ai != null:
		_pre_combat.show_setup(_setup, _factory.scenario, _factory.terrain, _human_index())
	else:
		launch_combat()


## Lance le match présenté, dans la configuration choisie avant le combat.
func launch_combat() -> void:
	if _setup == null or game != null:
		return
	_pre_combat.visible = false
	game = Match.new(_setup)
	_glossary.set_data(_factory.traits, _factory.races, _factory.allegiances)
	_names.clear()
	for side: ScenarioSide in _factory.scenario.sides:
		_names.append(side.people)
	match_log = MatchLog.new(game, _names)
	match_log.line_added.connect(_on_log_line)
	game.events.attack_declared.connect(_on_attack_aimed)
	game.events.attack_retargeted.connect(_on_attack_aimed)
	var title: String = _factory.scenario.display_name
	if _factory.terrain != null:
		title += " — " + _factory.terrain.display_name
	_header_label.text = "%s\nGraine : %d" % [title, seed_value]
	if ai != null:
		_header_label.text += "    ·    IA : %s" % _names[ai_player_index]
	_open_log_file(title)
	_music.play()
	game.start()
	if ai != null:
		_play_ai(false)
	else:
		_refresh()


## Clique l'élément de cette clé (ActionKeys), comme à la souris.
func click_key(key: String) -> void:
	if game == null or game.state.is_over() or _ai_thinking:
		return
	var before: Array[String] = picker.selected.duplicate()
	var action: MatchAction = picker.click(key)
	if action != null:
		perform(action)
		return
	var useful: bool = picker.selected != before or picker.is_selected(key)
	_notice = "" if useful else "Rien à faire avec cet élément maintenant."
	_update_view()
	var undecided: Array[MatchAction] = picker.undecided_actions()
	if undecided.is_empty():
		_choice_panel.close()
	else:
		_open_choice(undecided)


## Joue cette action du joueur par l'API du match, puis affiche le nouvel état. Contre l'IA, l'écran
## reste tel quel pendant le délai de l'IA, qu'elle ait à décider ou non.
func perform(action: MatchAction) -> void:
	if game == null or _ai_thinking:
		return
	# Le journal de cette action attend déjà : il dirait si le moteur attend l'IA.
	_view_held = ai != null
	var result: ActionResult = action.perform(game)
	_notice = "" if result.ok else result.reason
	_response_answered = false
	if result.ok and ai != null and not game.state.is_over():
		_hold_view_for_ai()
	else:
		_release_view()
		_refresh()
	action_performed.emit(action, result)


func is_ai_thinking() -> bool:
	return _ai_thinking


## Termine tout de suite le délai de l'IA, sans l'attendre (les tests) : comme à la fin du délai, elle
## joue si le moteur l'attend, sinon le joueur reprend la main.
func finish_ai_thinking() -> void:
	if not _ai_thinking:
		return
	_ai_timer.stop()
	_on_ai_timer_timeout()


## Annule les éléments choisis, et la question « Que voulez-vous faire ? » si elle est ouverte.
func cancel_selection() -> void:
	_choice_panel.close()
	picker.cancel()
	_notice = ""
	if game != null:
		_update_view()


## Le joueur choisit de répondre : la question se ferme, il choisit son sort rapide.
func answer_response() -> void:
	_response_answered = true
	_response_panel.close()


func is_response_question_open() -> bool:
	return _response_panel.visible


func is_end_panel_open() -> bool:
	return _end_panel.visible


## La fenêtre où le joueur ordonne les cartes qu'il remet sur son deck.
func deck_order_panel() -> DeckOrderPanel:
	return _deck_order_panel


func pre_combat_screen() -> PreCombatScreen:
	return _pre_combat


func is_music_playing() -> bool:
	return _music.playing


## Les actions que propose la question « Que voulez-vous faire ? », vide si elle est fermée.
func choice_actions() -> Array[MatchAction]:
	if not _choice_panel.visible:
		return []
	return _choice_actions


## Répond à la question « Que voulez-vous faire ? » par cette action, si elle la propose.
func choose(action: MatchAction) -> void:
	if choice_actions().has(action):
		perform(action)


## Le message affiché après un clic qui ne mène à rien, ou une action refusée.
func notice_text() -> String:
	return _notice_label.text


func response_question_text() -> String:
	return _response_label.text


## Ce que le moteur attend, en une phrase, sous le plateau.
func instruction_text() -> String:
	return _instruction_label.text


## Le tour, le joueur actif et la phase, au-dessus de la consigne.
func phase_text() -> String:
	return _phase_label.text


## Le journal du match, tel qu'il est affiché.
func log_text() -> String:
	return _log_text.get_parsed_text()


## La vue d'un emplacement du plateau de ce joueur.
func slot_view(player_index: int, line: Board.Line, slot: int) -> CardView:
	return _slot_views[_slot_id(player_index, line, slot)]


## La flèche de l'attaque en cours, ou de la dernière, qui s'efface.
func attack_arrow() -> AttackArrow:
	return _attack_arrow


## La fenêtre de la question de la réponse.
func response_panel() -> ModalPanel:
	return _response_panel


## La durée du délai de l'IA en cours, ou du dernier.
func ai_delay_seconds() -> float:
	return _ai_timer.wait_time


## La main affichée de ce joueur : ses cartes si c'est le joueur attendu, leur dos sinon.
func hand_views(player_index: int) -> Array[CardView]:
	return _shown_views(_hand_rows[player_index])


## Les cartes affichées dans la zone de résolution.
func resolution_views() -> Array[CardView]:
	return _shown_views(_resolution_row)


static func _shown_views(row: Container) -> Array[CardView]:
	var views: Array[CardView] = []
	for child: Node in row.get_children():
		var view: CardView = child as CardView
		if view != null and not view.is_queued_for_deletion():
			views.append(view)
	return views


func _input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	var right_click: bool = click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT
	if right_click or event.is_action_pressed("ui_cancel"):
		if _choice_panel.visible:
			cancel_selection()
		elif _discard_panel.visible:
			_discard_panel.close()
		elif not picker.selected.is_empty():
			cancel_selection()


## Un nouvel état : de nouvelles actions, et la question « Que voulez-vous faire ? » est fermée.
## Pendant le délai de l'IA, le joueur n'a aucune action.
func _refresh() -> void:
	_choice_panel.close()
	if ai != null:
		viewer_index = _human_index()
	elif game.awaited_player() >= 0:
		viewer_index = game.awaited_player()
	var actions: Array[MatchAction] = []
	if not _ai_thinking:
		actions = ActionCatalog.legal_actions(game, viewer_index)
	picker = ActionPicker.new(actions, game)
	_update_view()


## Contre l'IA, le joueur joue l'autre camp.
func _human_index() -> int:
	return RulesConfig.PLAYER_COUNT - 1 - ai_player_index


## Après une action du joueur : l'IA prend son délai. Le joueur n'a plus d'action, et l'écran ne
## montre pas le nouvel état avant la fin du délai : qu'elle ait à décider ou non, il est le même.
func _hold_view_for_ai() -> void:
	_view_held = true
	_start_ai_delay()
	_choice_panel.close()
	_response_panel.close()
	picker = ActionPicker.new()
	_update_highlights()
	_update_bar()
	_update_choices()


func _start_ai_delay(seconds: float = AI_DELAY_SECONDS) -> void:
	_ai_thinking = true
	_ai_timer.start(seconds)


## La fin du délai : l'écran rattrape le moteur, puis l'IA joue si le moteur l'attend.
func _on_ai_timer_timeout() -> void:
	_ai_thinking = false
	_release_view()
	_play_ai(true)


## L'écran suit de nouveau le moteur : les lignes du journal en attente s'affichent.
func _release_view() -> void:
	_view_held = false
	for line: String in _held_log_lines:
		_log_text.add_text(line + "\n")
	_held_log_lines.clear()


## L'IA joue tant que le moteur l'attend. Passer ne se voit pas : elle passe aussitôt. Avant une
## action qui se voit, elle prend son délai, sauf s'il vient de s'écouler (`delay_spent`) ; un délai
## plus long si elle vient d'attaquer. Puis l'écran montre le nouvel état ; le joueur a la main si le
## moteur l'attend.
func _play_ai(delay_spent: bool) -> void:
	var spent: bool = delay_spent
	var delay: float = AI_DELAY_SECONDS
	var played: int = 0
	while not game.state.is_over() and game.awaited_player() == ai_player_index:
		if played == MAX_AI_ACTIONS_AT_ONCE:
			_stop_ai("elle a joué %d actions d'affilée" % played)
			break
		var action: MatchAction = ai.choose_action(game)
		if action == null:
			_stop_ai("elle n'a aucune action")
			break
		var seen: bool = action.kind != MatchAction.Kind.PASS
		if seen and not spent:
			_start_ai_delay(delay)
			break
		var result: ActionResult = action.perform(game)
		played += 1
		if seen:
			delay = AI_ATTACK_DELAY_SECONDS if _is_attack(action) else AI_DELAY_SECONDS
		action_performed.emit(action, result)
		if not result.ok:
			_stop_ai("« %s » refusée (%s)" % [ActionLabels.of(action, game), result.reason])
			break
		spent = spent and not seen
	_refresh()


static func _is_attack(action: MatchAction) -> bool:
	return action.kind in [MatchAction.Kind.ATTACK, MatchAction.Kind.CHOOSE_NEW_TARGET]


## L'IA ne peut plus jouer : un bug, que la simulation aurait dû trouver. L'écran le dit au lieu de
## rester figé ; une nouvelle partie reste possible.
func _stop_ai(reason: String) -> void:
	_ai_failure = "L'IA ne peut plus jouer : %s. C'est un bug à étudier (graine %d)." % [reason, seed_value]
	push_error(_ai_failure)
	if log_file != null:
		log_file.write_line(_ai_failure)


## Le fichier du journal de la partie qui commence : un en-tête (scénario, graine, IA, place des
## commandants choisie avant le combat, date), puis chaque ligne du journal, dès qu'elle arrive.
func _open_log_file(title: String) -> void:
	_close_log_file()
	if log_directory == "":
		return
	var started_at: Dictionary = Time.get_datetime_dict_from_system()
	var header: Array[String] = ["Praedoria — journal de partie", title, "Graine : %d" % seed_value]
	header.append("IA : %s" % _names[ai_player_index] if ai != null else "Deux joueurs sur le même écran")
	for player: PlayerState in game.state.players:
		if player.has_commanders():
			header.append("%s : %s (front), %s (arrière)." % [
				_names[player.index], player.commander_on(Board.Line.FRONT).data.display_name,
				player.commander_on(Board.Line.BACK).data.display_name,
			])
	header.append("Partie lancée le %s." % MatchLogFile.date_text(started_at))
	log_file = MatchLogFile.create(log_directory, seed_value, started_at, header)
	if log_file != null:
		match_log.line_added.connect(log_file.write_line)
		print("Journal de la partie : %s" % ProjectSettings.globalize_path(log_file.path))


func _close_log_file() -> void:
	if log_file != null:
		log_file.close()
		log_file = null


func _update_view() -> void:
	_keyed_views.clear()
	_viewer_hand_views.clear()
	for player_index: int in RulesConfig.PLAYER_COUNT:
		_update_player(player_index)
	_update_resolution_zone()
	_update_attack_arrow()
	_update_highlights()
	_update_bar()
	_update_choices()
	_update_panels()


# --- Plateau ---------------------------------------------------------------------------------------


func _update_player(player_index: int) -> void:
	var player: PlayerState = game.state.players[player_index]
	_info_labels[player_index].text = _info_text(player)
	_update_hand(player)
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			var view: CardView = _slot_views[_slot_id(player_index, line, slot)]
			var entity: CardInstance = player.board.entity_at(line, slot)
			if entity != null:
				view.show_card(game, entity, player_index, true)
				view.key = ActionKeys.card(entity)
			else:
				view.show_empty(ActionLabels.place_name(BoardPlace.new(line, slot)))
				view.key = ActionKeys.place(player_index, line, slot)
			_keyed_views.append(view)
		var commander_view: CardView = _commander_views["%d:%d" % [player_index, line]]
		if player.has_commanders():
			commander_view.show_commander(player.commander_on(line), line, player_index)
			commander_view.key = ActionKeys.commander(player_index, line)
			_keyed_views.append(commander_view)
		else:
			commander_view.show_empty("Pas de commandant")
			commander_view.key = ""
	_deck_views[player_index].show_pile("Deck", player.deck, player_index, false)
	_discard_views[player_index].show_pile("Défausse", player.discard, player_index, true)


func _update_hand(player: PlayerState) -> void:
	var row: HBoxContainer = _hand_rows[player.index]
	for child: Node in row.get_children():
		child.queue_free()
	for card: CardInstance in player.hand:
		var view := CardView.new(_glossary)
		if player.index == viewer_index:
			view.show_card(game, card, player.index, false)
			view.key = ActionKeys.card(card)
			view.clicked.connect(_on_view_clicked)
			_keyed_views.append(view)
			_viewer_hand_views.append(view)
		else:
			view.show_back()
		row.add_child(view)


func _info_text(player: PlayerState) -> String:
	var parts: Array[String] = []
	var marker: String = ACTIVE_MARKER if player.index == game.state.active_player_index else ""
	parts.append("%s%s" % [marker, _names[player.index]])
	parts.append("Ressources : %d / %d" % [player.resources, player.max_resources])
	var objective: Objective = game.objective_of(player.index)
	if objective != null:
		var lit: int = mini(objective.counter, objective.threshold)
		parts.append("%s : %s (%s)" % [
			objective.counter_name(),
			LIT_COUNTER.repeat(lit) + UNLIT_COUNTER.repeat(objective.threshold - lit),
			objective.display_name(),
		])
	parts.append("Main : %d" % player.hand.size())
	return "    ·    ".join(parts)


func _update_resolution_zone() -> void:
	for child: Node in _resolution_row.get_children():
		child.queue_free()
	for card: CardInstance in game.state.resolution_zone:
		var view := CardView.new(_glossary)
		view.show_card(game, card, -1, false)
		_resolution_row.add_child(view)


## Une attaque est déclarée, ou rejouée sur une nouvelle cible : la flèche part de l'attaquant vers elle.
func _on_attack_aimed(_player_index: int, attacker: CardInstance, target: CardInstance) -> void:
	_arrow_attacker = attacker
	_arrow_target = target
	_attack_arrow.point(_board_view_of(attacker), _board_view_of(target))


## Avec le plateau affiché, la flèche suit l'attaquant et la cible là où ils sont (Repli dans le
## Grand-Étang…) ; une fois l'attaque finie, elle s'efface.
func _update_attack_arrow() -> void:
	if _arrow_attacker == null:
		return
	_attack_arrow.follow(_board_view_of(_arrow_attacker), _board_view_of(_arrow_target))
	if game.pending_attacker() == null:
		var misleading: bool = (
			_shows_another_card(_attack_arrow.from_view, _arrow_attacker)
			or _shows_another_card(_attack_arrow.to_view, _arrow_target)
		)
		_attack_arrow.release(not misleading)
		_arrow_attacker = null
		_arrow_target = null


## La carte a quitté le plateau, et une autre est sur sa dernière place (la ligne arrière a avancé) : la
## flèche qui s'attarderait là désignerait cette autre carte. Elle s'efface donc aussitôt.
static func _shows_another_card(view: Control, entity: CardInstance) -> bool:
	var card_view: CardView = view as CardView
	return card_view != null and card_view.card != null and card_view.card != entity


## La vue de l'emplacement où est cette entité, ou null si elle n'est plus sur le plateau.
func _board_view_of(entity: CardInstance) -> CardView:
	var place: BoardPlace = ActionLabels.place_of(game, entity)
	if place == null:
		return null
	return slot_view(game.owner_index_of(entity), place.line, place.slot)


func _update_highlights() -> void:
	var clickable: Dictionary[String, bool] = picker.clickable_keys()
	for view: CardView in _keyed_views:
		view.set_highlight(_highlight_of(view.key, clickable))
	for view: CardView in _viewer_hand_views:
		var usable: bool = picker.is_source(view.key) or clickable.has(view.key) or picker.is_selected(view.key)
		view.set_dimmed(not usable)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var any_clickable: bool = false
		for card: CardInstance in game.state.players[player_index].discard:
			any_clickable = any_clickable or clickable.has(ActionKeys.card(card))
		var highlight: CardView.Highlight = CardView.Highlight.CLICKABLE if any_clickable else CardView.Highlight.NONE
		_discard_views[player_index].set_highlight(highlight)


func _highlight_of(key: String, clickable: Dictionary[String, bool]) -> CardView.Highlight:
	if key == "":
		return CardView.Highlight.NONE
	if picker.is_selected(key):
		return CardView.Highlight.SELECTED
	if clickable.has(key):
		return CardView.Highlight.CLICKABLE
	return CardView.Highlight.NONE


# --- Barre du milieu et liste des choix ------------------------------------------------------------


## Pendant le délai de l'IA après une action du joueur, la phase affichée reste celle d'avant.
func _update_bar() -> void:
	var state: MatchState = game.state
	if not _view_held:
		var text: String = "Tour %d    ·    %s    ·    %s" % [
			state.turn_number, _names[state.active_player_index], PHASE_NAMES[state.phase]
		]
		if not state.is_over() and not _ai_thinking and viewer_index != state.active_player_index:
			text += "    ·    à %s de décider" % _names[viewer_index]
		_phase_label.text = text
		_end_phase_button.text = (
			"Terminer la phase de combat" if state.phase == MatchState.Phase.COMBAT
			else "Terminer la phase principale"
		)
	_instruction_label.text = _instruction()
	_notice_label.text = _notice
	var clickable: Dictionary[String, bool] = picker.clickable_keys()
	_end_phase_button.disabled = not clickable.has(ActionKeys.END_PHASE_BUTTON)
	_swap_button.disabled = not clickable.has(ActionKeys.SWAP_BUTTON)
	_pass_button.disabled = not clickable.has(ActionKeys.PASS_BUTTON)
	_pass_button.text = _pass_button_text()
	_cancel_button.disabled = picker.selected.is_empty()


## Le texte du bouton : celui de l'action qu'il joue (refuser le Têtard, renoncer à l'attaque…).
func _pass_button_text() -> String:
	for action: MatchAction in picker.actions:
		if action.kind == MatchAction.Kind.PASS:
			return ActionLabels.of(action, game)
	return "Passer"


## Ce que le moteur attend, en une phrase. Pendant le délai de l'IA, rien ne dit si le moteur
## l'attend : elle réfléchit, qu'elle ait une réponse ou non.
func _instruction() -> String:
	if ai != null and not game.state.is_over():
		if _ai_thinking:
			return "%s réfléchit…" % _names[ai_player_index]
		if game.awaited_player() == ai_player_index:
			return _ai_failure
	var who: String = _names[viewer_index]
	match game.awaited_decision():
		MatchState.Decision.PLAY:
			if game.state.phase == MatchState.Phase.COMBAT:
				return "%s : attaquez, changez de ligne, activez un artéfact ou terminez la phase." % who
			return "%s : invoquez, lancez un sort, activez une capacité ou un commandant, ou terminez la phase." % who
		MatchState.Decision.RESPOND:
			var attack: String = _pending_attack_text()
			if attack != "":
				return "%s : %s peut répondre avec un sort rapide, ou passer." % [attack, who]
			return "%s peut répondre avec un sort rapide, ou passer." % who
		MatchState.Decision.PHASE_WINDOW:
			return "%s peut jouer un sort rapide, ou passer." % who
		MatchState.Decision.TERRAIN_TOKEN:
			# Seul un terrain propose un jeton : il y en a donc un.
			return "Le %s propose un Têtard à %s : choisissez son emplacement, ou refusez-le." % [
				_factory.terrain.display_name, who
			]
		MatchState.Decision.NEW_ATTACK_TARGET:
			return "L'attaque de %s est rejouée : %s choisit sa nouvelle cible, ou y renonce." % [
				ActionLabels.entity_name(game, game.pending_attacker(), viewer_index), who
			]
		MatchState.Decision.HAND_DISCARD:
			return "%s défausse jusqu'à %d cartes en main : encore %d." % [
				who, RulesConfig.MAX_HAND_SIZE, game.pending_hand_discards()
			]
		MatchState.Decision.EFFECT_DISCARD:
			return "%s choisit la carte à défausser." % who
		MatchState.Decision.DECK_ORDER:
			return "%s remet les cartes regardées sur son deck : choisissez leur ordre dans la fenêtre." % who
	return "Le match est terminé."


func _update_choices() -> void:
	for child: Node in _choices_box.get_children():
		child.queue_free()
	var listed: Array[MatchAction] = []
	if game.state.is_over():
		_choices_hint.text = "Le match est terminé."
	elif _ai_thinking:
		_choices_hint.text = "%s réfléchit…" % _names[ai_player_index]
	elif not picker.selected.is_empty():
		listed = picker.candidates()
		_choices_hint.text = (
			"Cliquez une cible en surbrillance, recliquez un élément choisi pour valider, ou choisissez"
			+ " ci-dessous. Clic droit : annuler."
		)
	elif LISTED_DECISIONS.has(game.awaited_decision()):
		listed = picker.actions
		_choices_hint.text = "Cliquez un élément en surbrillance, ou choisissez ci-dessous."
	else:
		_choices_hint.text = "Cliquez une carte, une entité ou un commandant en surbrillance."
	for action: MatchAction in listed:
		var button := Button.new()
		button.text = ActionLabels.of(action, game)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(perform.bind(action))
		_choices_box.add_child(button)


func _update_panels() -> void:
	var state: MatchState = game.state
	if state.is_over():
		_response_panel.close()
		_deck_order_panel.close()
		if state.outcome == MatchState.Outcome.VICTORY:
			var side: ScenarioSide = _factory.scenario.sides[state.winner_index]
			_end_label.text = "Victoire : %s (%s) !" % [side.allegiance, side.people]
		else:
			_end_label.text = "Match nul : c'est un bug à étudier (graine %d)." % seed_value
		if not _end_shown:
			_end_shown = true
			_end_panel.open()
		return
	var decision: MatchState.Decision = game.awaited_decision()
	var asked: bool = not _ai_thinking and game.awaited_player() == viewer_index and not _response_answered
	if decision in [MatchState.Decision.RESPOND, MatchState.Decision.PHASE_WINDOW] and asked:
		_response_panel.title_label.text = _names[viewer_index]
		_response_label.text = _response_question(decision)
		_response_panel.open()
	else:
		_response_panel.close()
	_update_deck_order_panel(decision)


## La question posée au joueur qui peut répondre : à une attaque, elle dit qui attaque qui.
func _response_question(decision: MatchState.Decision) -> String:
	if decision == MatchState.Decision.PHASE_WINDOW:
		return PHASE_WINDOW_QUESTION
	var attack: String = _pending_attack_text()
	if attack == "":
		return RESPONSE_QUESTION
	return ATTACK_RESPONSE_QUESTION % attack


## L'attaque qui attend une réponse, vue par le joueur affiché : « Saigneur Milan (adverse, front 2)
## attaque Crapaud à Peau Toxique (arrière 2) » ; vide s'il n'y en a pas.
func _pending_attack_text() -> String:
	var attacker: CardInstance = game.pending_attacker()
	if attacker == null:
		return ""
	return "%s attaque %s" % [
		ActionLabels.entity_name(game, attacker, viewer_index),
		ActionLabels.entity_name(game, game.pending_attack_target(), viewer_index),
	]


## Le joueur ordonne les cartes qu'il regarde dans leur fenêtre, ouverte tant que le moteur attend
## cet ordre ; elle garde les numéros déjà choisis.
func _update_deck_order_panel(decision: MatchState.Decision) -> void:
	var ordering: bool = (
		decision == MatchState.Decision.DECK_ORDER and not _ai_thinking and game.awaited_player() == viewer_index
	)
	if not ordering:
		_deck_order_panel.close()
	elif not _deck_order_panel.visible:
		_deck_order_panel.show_cards(game, game.cards_to_put_back(), viewer_index)


# --- Clics ----------------------------------------------------------------------------------------


func _on_view_clicked(view: CardView) -> void:
	if game == null or _view_held:
		return
	if _discard_views.has(view):
		_open_discard(_discard_views.find(view))
		return
	if view.key == "":
		return
	click_key(view.key)


func _on_discard_card_clicked(view: CardView) -> void:
	_discard_panel.close()
	click_key(view.key)


func _open_discard(player_index: int) -> void:
	_discard_panel.title_label.text = "Défausse de %s" % _names[player_index]
	for child: Node in _discard_grid.get_children():
		child.queue_free()
	var clickable: Dictionary[String, bool] = picker.clickable_keys()
	for card: CardInstance in game.state.players[player_index].discard:
		var view := CardView.new(_glossary)
		view.show_card(game, card, player_index, false)
		view.key = ActionKeys.card(card)
		view.set_highlight(_highlight_of(view.key, clickable))
		view.clicked.connect(_on_discard_card_clicked)
		_discard_grid.add_child(view)
	_discard_panel.open()


## Le match n'a pas pu être monté : l'écran le dit, et ne propose plus rien.
func _show_failure(message: String) -> void:
	picker = ActionPicker.new()
	for child: Node in _choices_box.get_children():
		child.queue_free()
	for button: Button in [_end_phase_button, _swap_button, _pass_button, _cancel_button]:
		button.disabled = true
	_header_label.text = ""
	_instruction_label.text = message


func _on_pass_response() -> void:
	_response_panel.close()
	click_key(ActionKeys.PASS_BUTTON)


func _on_log_line(text: String) -> void:
	if _view_held:
		_held_log_lines.append(text)
	else:
		_log_text.add_text(text + "\n")


static func _initial_seed() -> int:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(SEED_ARGUMENT):
			return argument.trim_prefix(SEED_ARGUMENT).to_int()
	return randi() % MAX_RANDOM_SEED


static func _slot_id(player_index: int, line: Board.Line, slot: int) -> String:
	return "%d:%d:%d" % [player_index, line, slot]


# --- Construction de l'écran ----------------------------------------------------------------------


func _build_layout() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Theme.new()
	theme.default_font_size = FONT_SIZE
	var background := ColorRect.new()
	background.color = BACKGROUND_COLOR
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	margin.add_child(columns)
	var board_column := VBoxContainer.new()
	board_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_column.add_theme_constant_override("separation", 3)
	columns.add_child(board_column)
	columns.add_child(_build_side_panel())
	_hand_rows.resize(RulesConfig.PLAYER_COUNT)
	_info_labels.resize(RulesConfig.PLAYER_COUNT)
	_deck_views.resize(RulesConfig.PLAYER_COUNT)
	_discard_views.resize(RulesConfig.PLAYER_COUNT)
	_add_hand_row(board_column, TOP_PLAYER)
	_add_info_label(board_column, TOP_PLAYER)
	board_column.add_child(_build_board_half(TOP_PLAYER, [Board.Line.BACK, Board.Line.FRONT]))
	board_column.add_child(_build_middle_bar())
	board_column.add_child(_build_board_half(BOTTOM_PLAYER, [Board.Line.FRONT, Board.Line.BACK]))
	_add_info_label(board_column, BOTTOM_PLAYER)
	_add_hand_row(board_column, BOTTOM_PLAYER)
	_build_panels()
	# Au-dessus du voile de la question de la réponse, qui porte souvent sur cette attaque ; sous les
	# autres fenêtres.
	_attack_arrow = AttackArrow.new()
	add_child(_attack_arrow)
	move_child(_attack_arrow, _response_panel.get_index() + 1)
	_pre_combat = PreCombatScreen.new()
	_pre_combat.launch_requested.connect(launch_combat)
	add_child(_pre_combat)
	_ai_timer = Timer.new()
	_ai_timer.one_shot = true
	_ai_timer.timeout.connect(_on_ai_timer_timeout)
	add_child(_ai_timer)
	_music = AudioStreamPlayer.new()
	_music.stream = load(BATTLE_MUSIC_PATH) as AudioStream
	add_child(_music)


func _add_hand_row(parent: Control, player_index: int) -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, CardView.CARD_SIZE.y + 4)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	scroll.add_child(row)
	_hand_rows[player_index] = row


func _add_info_label(parent: Control, player_index: int) -> void:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	_info_labels[player_index] = label


## Une moitié du plateau (GDD, Plateau) : sur chaque ligne, le commandant à gauche, les trois
## emplacements, puis le deck (ligne arrière) ou la défausse (ligne de front) à droite.
func _build_board_half(player_index: int, lines: Array[Board.Line]) -> Control:
	var center := CenterContainer.new()
	var grid := GridContainer.new()
	grid.columns = RulesConfig.SLOTS_PER_LINE + 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	center.add_child(grid)
	for line: Board.Line in lines:
		var commander_view: CardView = _board_view(grid)
		_commander_views["%d:%d" % [player_index, line]] = commander_view
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			_slot_views[_slot_id(player_index, line, slot)] = _board_view(grid)
		var pile: CardView = _board_view(grid)
		if line == Board.Line.BACK:
			_deck_views[player_index] = pile
		else:
			_discard_views[player_index] = pile
	return center


func _board_view(grid: GridContainer) -> CardView:
	var view := CardView.new(_glossary)
	view.clicked.connect(_on_view_clicked)
	grid.add_child(view)
	return view


func _build_middle_bar() -> Control:
	var bar := VBoxContainer.new()
	bar.add_theme_constant_override("separation", 2)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	bar.add_child(top)
	_phase_label = Label.new()
	_phase_label.add_theme_font_size_override("font_size", 17)
	_phase_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_phase_label)
	_cancel_button = _bar_button(top, "Annuler", cancel_selection)
	_swap_button = _bar_button(top, "Échanger les commandants", click_key.bind(ActionKeys.SWAP_BUTTON))
	_pass_button = _bar_button(top, "Passer", click_key.bind(ActionKeys.PASS_BUTTON))
	_end_phase_button = _bar_button(top, "Terminer la phase", click_key.bind(ActionKeys.END_PHASE_BUTTON))
	var bottom := HBoxContainer.new()
	bar.add_child(bottom)
	_instruction_label = Label.new()
	_instruction_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_instruction_label.clip_text = true
	bottom.add_child(_instruction_label)
	_notice_label = Label.new()
	_notice_label.add_theme_color_override("font_color", NOTICE_COLOR)
	bottom.add_child(_notice_label)
	return bar


func _bar_button(parent: Control, text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	parent.add_child(button)
	return button


func _build_side_panel() -> Control:
	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(RIGHT_PANEL_WIDTH, 0)
	panel.add_theme_constant_override("separation", 6)
	var header := HBoxContainer.new()
	panel.add_child(header)
	_header_label = Label.new()
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_header_label)
	var new_match := Button.new()
	new_match.text = "Nouvelle partie"
	new_match.pressed.connect(_on_new_match_pressed)
	header.add_child(new_match)
	_add_title(panel, "Zone de résolution")
	_resolution_row = HBoxContainer.new()
	_resolution_row.custom_minimum_size = Vector2(0, CardView.CARD_SIZE.y)
	panel.add_child(_resolution_row)
	_add_title(panel, "Choix")
	_choices_hint = Label.new()
	_choices_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_choices_hint)
	var choices_scroll := ScrollContainer.new()
	choices_scroll.custom_minimum_size = Vector2(0, 280)
	choices_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(choices_scroll)
	_choices_box = VBoxContainer.new()
	_choices_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices_scroll.add_child(_choices_box)
	_add_title(panel, "Journal")
	_log_text = RichTextLabel.new()
	_log_text.scroll_following = true
	_log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_text.add_theme_font_size_override("normal_font_size", 13)
	panel.add_child(_log_text)
	return panel


func _add_title(parent: Control, text: String) -> void:
	var title := Label.new()
	title.text = text
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", CardView.BORDER_COLORS[CardView.Highlight.CLICKABLE])
	parent.add_child(title)


func _build_panels() -> void:
	# À droite, sur la colonne des choix, qui attendent la décision : le plateau et la flèche de
	# l'attaque restent visibles.
	_response_panel = ModalPanel.new()
	_response_panel.in_right_column(RIGHT_PANEL_WIDTH)
	_response_label = _response_panel.add_text("", RESPONSE_TEXT_WIDTH)
	var response_buttons: Array[Button] = _response_panel.add_buttons(["Répondre", "Passer"])
	response_buttons[0].pressed.connect(answer_response)
	response_buttons[1].pressed.connect(_on_pass_response)
	add_child(_response_panel)
	_discard_panel = ModalPanel.new("Défausse")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1100, 480)
	_discard_panel.content.add_child(scroll)
	_discard_grid = GridContainer.new()
	_discard_grid.columns = 6
	scroll.add_child(_discard_grid)
	_discard_panel.add_buttons(["Fermer"])[0].pressed.connect(_discard_panel.close)
	add_child(_discard_panel)
	_end_panel = ModalPanel.new("Fin du match")
	_end_label = _end_panel.add_text("")
	var end_buttons: Array[Button] = _end_panel.add_buttons(["Voir le plateau", "Nouvelle partie"])
	end_buttons[0].pressed.connect(_end_panel.close)
	end_buttons[1].pressed.connect(_on_new_match_pressed)
	add_child(_end_panel)
	_choice_panel = ModalPanel.new("Que voulez-vous faire ?")
	_choice_box = VBoxContainer.new()
	_choice_panel.content.add_child(_choice_box)
	_choice_panel.add_buttons(["Annuler"])[0].pressed.connect(cancel_selection)
	add_child(_choice_panel)
	_deck_order_panel = DeckOrderPanel.new(_glossary)
	_deck_order_panel.confirmed.connect(_on_deck_order_confirmed)
	add_child(_deck_order_panel)


## L'ordre choisi dans la fenêtre : l'écran joue l'action du moteur qui remet les cartes ainsi.
func _on_deck_order_confirmed(order: Array[CardInstance]) -> void:
	for action: MatchAction in picker.actions:
		if action.kind == MatchAction.Kind.PUT_BACK_ON_DECK and action.order == order:
			perform(action)
			return


func _open_choice(actions: Array[MatchAction]) -> void:
	_choice_actions = actions
	for child: Node in _choice_box.get_children():
		child.queue_free()
	var first_button: Button = null
	for action: MatchAction in actions:
		var button := Button.new()
		button.text = ActionLabels.of(action, game)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(560, 36)
		button.pressed.connect(choose.bind(action))
		_choice_box.add_child(button)
		if first_button == null:
			first_button = button
	_choice_panel.open()
	# Le clavier ne doit pas presser, sous la question, un bouton cliqué avant elle.
	first_button.grab_focus()


func _on_new_match_pressed() -> void:
	start_new_match(randi() % MAX_RANDOM_SEED)
