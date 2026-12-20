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
## L'écran est en pixel art, de 640×360 (T14, docs/ART.md) : chaque zone est à sa place du gabarit
## (ScreenLayout), sur le décor du terrain. Il est découpé en zones, une par script : les deux moitiés
## du plateau (BoardHalf), les deux mains (HandRow), les ressources et le compteur d'objectif de chaque
## joueur (PlayerCounters), le bandeau de phase, la consigne et le bouton de fin de phase (PhaseBar),
## la zone de résolution (ResolutionZone), l'en-tête du match (MatchHeader) et le panneau de droite
## (SidePanel), qui montre en grand la carte survolée et son texte complet. Chaque zone affiche ce que
## l'écran lui donne et lui remonte ses clics et ses survols par des signaux. L'écran les coordonne : il
## tient le match, les éléments choisis, les fenêtres (question de la réponse, défausse, fin du match,
## menu…) et le tour de l'IA.
##
## Le clavier : Échap annule les éléments choisis ou ferme la fenêtre ouverte, sinon ouvre le menu ; F11
## passe du plein écran à la fenêtre (WindowMode). Le clic droit annule aussi. La molette au-dessus du
## plateau fait défiler le texte de la carte survolée.
##
## Les événements que l'écran écoute (le journal du match, les attaques, les sorts lancés) passent tous
## par un point d'entrée unique, _receive_event, qui les distribue aux zones. Le reste de l'affichage
## se refait depuis l'état du moteur (_update_view).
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
## GDD, Quand jouer un sort rapide : la question posée quand le joueur a un sort rapide jouable.
const RESPONSE_QUESTION: String = (
	"Votre adversaire vient d'effectuer une action pour laquelle vous avez une réponse en main."
	+ " Voulez-vous répondre ?"
)
## La même question, quand l'action est une attaque : elle dit qui attaque qui.
const ATTACK_RESPONSE_QUESTION: String = "%s. Vous avez une réponse en main : voulez-vous répondre ?"
## Pendant la pioche et la fin de tour, personne ne vient d'agir : la question change de mots.
const PHASE_WINDOW_QUESTION: String = "Vous avez un sort rapide jouable à ce moment du tour. Voulez-vous le jouer ?"
## Les boutons de la question de la réponse, dans sa fenêtre étroite.
const RESPONSE_BUTTON_SIZE: Vector2i = Vector2i(72, 20)
## Le titre de la fenêtre de fin de match, en grand (Jacquard 12).
const VICTORY_TITLE: String = "Victoire"
const DEFEAT_TITLE: String = "Défaite"
const DRAW_TITLE: String = "Match nul"
## La question « Que voulez-vous faire ? » : ses boutons, et la hauteur au-delà de laquelle la liste
## défile.
const CHOICE_SEPARATION: int = 2
const CHOICE_TEXT_MARGIN: int = 8
const CHOICE_SCROLLBAR_ROOM: int = 5
const CHOICE_LIST_MAX_HEIGHT: int = 200
const MENU_TITLE: String = "Menu"
const MENU_ITEMS: Array[String] = ["Reprendre", "Nouvelle partie", "Plein écran ou fenêtre (F11)", "Quitter le jeu"]
const MENU_BUTTON_SIZE: Vector2i = Vector2i(150, 18)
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
## Les textes des races, des traits et des allégeances, rechargés à chaque match avec data/.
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

## Les deux mains, dans l'ordre des joueurs.
var _hand_rows: Array[HandRow] = []
## Les ressources et le compteur d'objectif de chaque joueur, dans l'ordre des joueurs.
var _counters: Array[PlayerCounters] = []
## Les deux moitiés du plateau, dans l'ordre des joueurs.
var _board_halves: Array[BoardHalf] = []
var _phase_bar: PhaseBar
var _side_panel: SidePanel
var _header: MatchHeader
var _resolution_zone: ResolutionZone
var _backdrop: TextureRect
var _response_panel: ModalPanel
var _response_label: Label
var _discard_panel: DiscardPanel
var _deck_order_panel: DeckOrderPanel
## L'écran d'avant-combat, et la configuration du match qu'il présente avant de le lancer.
var _pre_combat: PreCombatScreen
var _setup: MatchSetup = null
var _end_panel: ModalPanel
var _end_title: Label
var _end_label: Label
## Le menu (Échap) : reprendre, nouvelle partie, plein écran, quitter.
var _menu_panel: ModalPanel
## La question « Que voulez-vous faire ? », quand les éléments cliqués désignent plusieurs actions.
var _choice_panel: ModalPanel
var _choice_scroll: ScrollContainer
var _choice_box: VBoxContainer
var _choice_actions: Array[MatchAction] = []
## Le lanceur de chaque sort de la zone de résolution (l'événement spell_cast) : sa carte prend le cadre
## de son peuple.
var _casters: Dictionary[CardInstance, int] = {}
## L'élément survolé, que montre le panneau de droite : une carte, un commandant, une pile, des
## compteurs. Son texte suit l'état du match.
var _hovered: Control = null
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
	_casters.clear()
	_hovered = null
	ai = AiPlayer.new(ai_player_index) if ai_player_index != NO_AI else null
	_side_panel.reset()
	for panel: ModalPanel in [_response_panel, _discard_panel, _end_panel, _choice_panel, _deck_order_panel, _menu_panel]:
		panel.close()
	game = null
	_pre_combat.visible = false
	_setup = _factory.create_poc_setup(new_seed)
	if _setup == null:
		_show_failure("Impossible de monter le match :\n" + "\n".join(_factory.errors))
		return
	_backdrop.texture = ImageLibrary.backdrop(_terrain_id())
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
	_listen_to_events()
	var title: String = _factory.scenario.display_name
	if _factory.terrain != null:
		title += " — " + _factory.terrain.display_name
	_header.show_lines(_header_lines())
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
	return _phase_bar.notice_text()


func response_question_text() -> String:
	return _response_label.text


## Ce que le moteur attend, en une phrase, sous le plateau.
func instruction_text() -> String:
	return _phase_bar.instruction_text()


## Le tour, le joueur actif et la phase, au-dessus de la consigne.
func phase_text() -> String:
	return _phase_bar.phase_text()


## Le journal du match, tel qu'il est affiché.
func log_text() -> String:
	return _side_panel.log_text()


## La vue d'un emplacement du plateau de ce joueur.
func slot_view(player_index: int, line: Board.Line, slot: int) -> CardView:
	return _board_halves[player_index].slot_view(line, slot)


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
	return _hand_rows[player_index].views()


## Les cartes affichées dans la zone de résolution.
func resolution_views() -> Array[CardView]:
	return _resolution_zone.views()


func resolution_zone() -> ResolutionZone:
	return _resolution_zone


## Le panneau de droite : la carte survolée, son texte, les actions et le journal.
func side_panel() -> SidePanel:
	return _side_panel


func phase_bar() -> PhaseBar:
	return _phase_bar


func header() -> MatchHeader:
	return _header


func board_half(player_index: int) -> BoardHalf:
	return _board_halves[player_index]


func counters(player_index: int) -> PlayerCounters:
	return _counters[player_index]


func discard_panel() -> DiscardPanel:
	return _discard_panel


func end_title_text() -> String:
	return _end_title.text


## Le texte de l'élément survolé, dans le panneau de droite.
func details_text() -> String:
	return _side_panel.details_text()


## Montre cet élément dans le panneau de droite, comme au survol de la souris : une carte, un
## commandant, une pile (CardView), une carte en grand (BigCardView), des compteurs (PlayerCounters).
func hover(element: Control) -> void:
	_hovered = element
	_show_hovered()


## Ouvre la défausse de ce joueur en grand, comme un clic sur sa pile.
func open_discard(player_index: int) -> void:
	if game == null:
		return
	var clickable: Dictionary[String, bool] = picker.clickable_keys()
	var highlight: Callable = func(key: String) -> CardView.Highlight: return _highlight_of(key, clickable)
	_discard_panel.show_discard(game, game.state.players[player_index], _names[player_index], highlight)


func open_menu() -> void:
	_menu_panel.open()


func is_menu_open() -> bool:
	return _menu_panel.visible


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F11:
		WindowMode.toggle()
		get_viewport().set_input_as_handled()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	var right_click: bool = click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT
	var escape: bool = event.is_action_pressed("ui_cancel")
	if not right_click and not escape:
		return
	if _menu_panel.visible:
		_menu_panel.close()
	elif _choice_panel.visible:
		cancel_selection()
	elif _discard_panel.visible:
		_discard_panel.close()
	elif not picker.selected.is_empty():
		cancel_selection()
	elif escape:
		open_menu()
	else:
		return
	get_viewport().set_input_as_handled()


## La molette au-dessus du plateau fait défiler le texte de l'élément survolé.
func _gui_input(event: InputEvent) -> void:
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	if wheel == null or not wheel.pressed:
		return
	if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_side_panel.scroll_details(1)
		accept_event()
	elif wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
		_side_panel.scroll_details(-1)
		accept_event()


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
		_side_panel.add_log_line(line)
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
	for player_index: int in RulesConfig.PLAYER_COUNT:
		_update_player(player_index)
	_resolution_zone.show_zone(game, _casters)
	_update_attack_arrow()
	_update_highlights()
	_update_bar()
	_update_choices()
	_update_panels()
	_show_hovered()


# --- Événements ------------------------------------------------------------------------------------


## L'écran écoute le journal du match, les attaques (pour leur flèche) et les sorts lancés (pour le
## cadre de leur carte dans la zone de résolution) : chaque émission passe par _receive_event. Le journal s'est abonné au moteur juste avant : il traduit chaque événement au moment
## où le moteur l'émet (une entité est nommée à sa place de ce moment), et sa ligne arrive à l'écran
## avant l'événement du moteur qui l'a produite, si l'écran écoute aussi celui-ci.
func _listen_to_events() -> void:
	_listen(match_log.line_added)
	_listen(game.events.attack_declared)
	_listen(game.events.attack_retargeted)
	_listen(game.events.spell_cast)


## Chaque émission de ce signal passe par _receive_event, sous le nom du signal, avec ses arguments.
func _listen(source: Signal) -> void:
	source.connect(func(...args: Array) -> void: _receive_event(source.get_name(), args))


## Le point d'entrée unique des événements côté écran : chacun de ceux que l'écran écoute passe par ici,
## dans l'ordre où le moteur l'émet, avant d'aller aux zones qu'il concerne. Pour l'instant, il est
## distribué aussitôt ; c'est ici que se branchera la file d'animations (T15).
func _receive_event(event: StringName, args: Array) -> void:
	_dispatch_event(event, args)


## Remet l'événement aux zones qu'il concerne.
func _dispatch_event(event: StringName, args: Array) -> void:
	match event:
		&"line_added":
			_on_log_line(args[0])
		&"attack_declared", &"attack_retargeted":
			_on_attack_aimed(args[0], args[1], args[2])
		&"spell_cast":
			_on_spell_cast(args[0], args[1])
		_:
			push_error("L'écran ne sait pas distribuer l'événement %s." % event)


# --- Plateau ---------------------------------------------------------------------------------------


func _update_player(player_index: int) -> void:
	var player: PlayerState = game.state.players[player_index]
	var objective_text: String = _factory.scenario.sides[player_index].objective_description()
	_counters[player_index].show_player(game, player, _names[player_index], objective_text)
	_hand_rows[player_index].show_hand(game, player, player_index == viewer_index)
	_board_halves[player_index].show_player(game, player, player_index == viewer_index)


## Un sort est lancé : sa carte, dans la zone de résolution, aura le cadre du peuple de son lanceur.
func _on_spell_cast(player_index: int, card: CardInstance) -> void:
	_casters[card] = player_index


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


## Les éléments qui ont une clé (la main du joueur affiché, les emplacements et les commandants) sont
## en surbrillance s'ils sont choisis ou cliquables ; une carte de la main qui ne peut rien faire est
## grisée.
func _update_highlights() -> void:
	var clickable: Dictionary[String, bool] = picker.clickable_keys()
	var viewer_hand: Array[CardView] = _hand_rows[viewer_index].keyed_views()
	var keyed_views: Array[CardView] = viewer_hand.duplicate()
	for half: BoardHalf in _board_halves:
		keyed_views.append_array(half.keyed_views())
	for view: CardView in keyed_views:
		view.set_highlight(_highlight_of(view.key, clickable))
	for view: CardView in viewer_hand:
		var usable: bool = picker.is_source(view.key) or clickable.has(view.key) or picker.is_selected(view.key)
		view.set_dimmed(not usable)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var any_clickable: bool = false
		for card: CardInstance in game.state.players[player_index].discard:
			any_clickable = any_clickable or clickable.has(ActionKeys.card(card))
		var highlight: CardView.Highlight = CardView.Highlight.CLICKABLE if any_clickable else CardView.Highlight.NONE
		_board_halves[player_index].discard_view().set_highlight(highlight)
		_board_halves[player_index].set_swap_enabled(clickable.has(ActionKeys.SWAP_BUTTON))


func _highlight_of(key: String, clickable: Dictionary[String, bool]) -> CardView.Highlight:
	if key == "":
		return CardView.Highlight.NONE
	if picker.is_selected(key):
		return CardView.Highlight.SELECTED
	if clickable.has(key):
		return CardView.Highlight.CLICKABLE
	return CardView.Highlight.NONE


# --- Bandeau de phase et liste des choix -----------------------------------------------------------


## Pendant le délai de l'IA après une action du joueur, la phase affichée reste celle d'avant.
func _update_bar() -> void:
	var state: MatchState = game.state
	if not _view_held:
		var decider: String = ""
		if not state.is_over() and not _ai_thinking and viewer_index != state.active_player_index:
			decider = _names[viewer_index]
		_phase_bar.show_phase(state, _names, decider)
	_phase_bar.show_instruction(_instruction())
	_phase_bar.show_notice(_notice)
	_phase_bar.show_buttons(picker, game)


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


## Que cliquer, sous la consigne, et les actions à choisir, dans le panneau de droite.
func _update_choices() -> void:
	var listed: Array[MatchAction] = []
	var hint: String = ""
	if game.state.is_over():
		pass # La consigne le dit déjà.
	elif _ai_thinking:
		hint = "%s réfléchit…" % _names[ai_player_index]
	elif not picker.selected.is_empty():
		listed = picker.candidates()
		# Court : la consigne est au-dessus, dans la même boîte, et « Annuler » est sur le bouton.
		hint = "Cliquez une cible en surbrillance, ou recliquez l'élément choisi pour valider."
	elif LISTED_DECISIONS.has(game.awaited_decision()):
		listed = picker.actions
		hint = "Cliquez un élément en surbrillance, ou choisissez à droite."
	else:
		hint = "Cliquez une carte, une entité ou un commandant en surbrillance."
	_phase_bar.show_hint(hint)
	_side_panel.show_choices(listed, game)


func _update_panels() -> void:
	var state: MatchState = game.state
	if state.is_over():
		_response_panel.close()
		_deck_order_panel.close()
		if state.outcome == MatchState.Outcome.VICTORY:
			var side: ScenarioSide = _factory.scenario.sides[state.winner_index]
			_end_label.text = "Victoire : %s (%s) !" % [side.allegiance, side.people]
			var lost: bool = ai != null and state.winner_index == ai_player_index
			_end_title.text = DEFEAT_TITLE if lost else VICTORY_TITLE
		else:
			_end_title.text = DRAW_TITLE
			_end_label.text = "Match nul : c'est un bug à étudier (graine %d)." % seed_value
		if not _end_shown:
			_end_shown = true
			_end_panel.open()
		return
	var decision: MatchState.Decision = game.awaited_decision()
	var asked: bool = not _ai_thinking and game.awaited_player() == viewer_index and not _response_answered
	if decision in [MatchState.Decision.RESPOND, MatchState.Decision.PHASE_WINDOW] and asked:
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
	for player_index: int in RulesConfig.PLAYER_COUNT:
		if view == _board_halves[player_index].discard_view():
			open_discard(player_index)
			return
	if view.key == "":
		return
	click_key(view.key)


func _on_discard_card_clicked(view: CardView) -> void:
	_discard_panel.close()
	click_key(view.key)


func _on_view_hovered(view: Control) -> void:
	hover(view)


## Le panneau de droite montre l'élément survolé, dans l'état du moment : une carte ou un commandant en
## grand avec son texte, une pile (la carte du dessus de la défausse), le détail des compteurs. Le dos
## d'une carte cachée et un emplacement vide n'y changent rien.
func _show_hovered() -> void:
	if game == null or _hovered == null or not is_instance_valid(_hovered) or not _hovered.is_inside_tree():
		return
	var view: CardView = _hovered as CardView
	if view != null:
		_show_card_view(view)
		return
	var big: BigCardView = _hovered as BigCardView
	if big != null and big.card != null:
		var text: String = CardText.of_card(game, big.card, _glossary, false)
		_side_panel.show_card(game, big.card, viewer_index, false, text)
		return
	var shown_counters: PlayerCounters = _hovered as PlayerCounters
	if shown_counters != null:
		_side_panel.show_text_only(shown_counters.details_text())


func _show_card_view(view: CardView) -> void:
	match view.mode:
		CardView.Mode.CARD:
			_side_panel.show_card(game, view.card, view.owner_index, view.in_play, view.details_text())
		CardView.Mode.COMMANDER:
			_side_panel.show_commander(view.commander, view.commander_line, view.owner_index, view.details_text())
		CardView.Mode.PILE:
			if view.pile_top_visible and not view.pile_cards.is_empty():
				_side_panel.show_card(game, view.pile_cards[-1], view.owner_index, false, view.details_text())
			else:
				_side_panel.show_text_only(view.details_text())


## Le match n'a pas pu être monté : l'écran le dit, et ne propose plus rien.
func _show_failure(message: String) -> void:
	picker = ActionPicker.new()
	_side_panel.clear_choices()
	_phase_bar.disable_buttons()
	_header.show_lines([])
	_phase_bar.show_instruction(message)


func _on_pass_response() -> void:
	_response_panel.close()
	click_key(ActionKeys.PASS_BUTTON)


func _on_log_line(text: String) -> void:
	if _view_held:
		_held_log_lines.append(text)
	else:
		_side_panel.add_log_line(text)


## L'en-tête du match : le scénario, le terrain et la graine, l'adversaire.
func _header_lines() -> Array[String]:
	var place: String = _factory.terrain.display_name + " · " if _factory.terrain != null else ""
	var opponent: String = "Deux joueurs, même écran"
	if ai != null:
		opponent = "IA : " + PhaseBar.short_people_name(_names[ai_player_index])
	return [_factory.scenario.display_name, "%sgraine %d" % [place, seed_value], opponent]


## Le terrain du match, pour son décor ; vide sans terrain.
func _terrain_id() -> String:
	if _factory.terrain != null:
		return _factory.terrain.id
	return _factory.scenario.terrain_id if _factory.scenario != null else ""


static func _initial_seed() -> int:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(SEED_ARGUMENT):
			return argument.trim_prefix(SEED_ARGUMENT).to_int()
	return randi() % MAX_RANDOM_SEED


# --- Construction de l'écran ----------------------------------------------------------------------


## Chaque zone à sa place du gabarit, de l'arrière vers l'avant : le décor, le plateau, la zone de
## résolution, les mains, les compteurs, le bandeau de phase et la consigne, l'en-tête, le panneau de
## droite, puis les fenêtres.
func _build_layout() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	theme = PixelTheme.theme()
	clip_contents = true
	_backdrop = TextureRect.new()
	_backdrop.position = Vector2(ScreenLayout.BACKDROP_POSITION)
	_backdrop.size = Vector2(ScreenLayout.BACKDROP_SIZE)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.texture = ImageLibrary.backdrop(CardIds.SWAMP_TERRAIN)
	add_child(_backdrop)
	_hand_rows.resize(RulesConfig.PLAYER_COUNT)
	_counters.resize(RulesConfig.PLAYER_COUNT)
	_board_halves.resize(RulesConfig.PLAYER_COUNT)
	_add_board_half(TOP_PLAYER, [Board.Line.BACK, Board.Line.FRONT], 0)
	_add_board_half(BOTTOM_PLAYER, [Board.Line.FRONT, Board.Line.BACK], 2)
	_resolution_zone = ResolutionZone.new(_glossary)
	_resolution_zone.card_hovered.connect(_on_view_hovered)
	add_child(_resolution_zone)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		_add_hand_row(player_index)
	_add_counters(TOP_PLAYER, true)
	_add_counters(BOTTOM_PLAYER, false)
	_phase_bar = PhaseBar.new()
	_phase_bar.top_player_index = TOP_PLAYER
	_phase_bar.cancel_clicked.connect(cancel_selection)
	_phase_bar.key_clicked.connect(click_key)
	add_child(_phase_bar)
	_header = MatchHeader.new()
	_header.menu_requested.connect(open_menu)
	add_child(_header)
	_side_panel = SidePanel.new(_glossary)
	_side_panel.action_chosen.connect(perform)
	add_child(_side_panel)
	_build_panels()
	# Au-dessus du voile de la question de la réponse, qui porte souvent sur cette attaque ; sous les
	# autres fenêtres.
	_attack_arrow = AttackArrow.new()
	add_child(_attack_arrow)
	move_child(_attack_arrow, _response_panel.get_index() + 1)
	_pre_combat = PreCombatScreen.new()
	_pre_combat.launch_requested.connect(launch_combat)
	add_child(_pre_combat)
	_build_menu()
	_ai_timer = Timer.new()
	_ai_timer.one_shot = true
	_ai_timer.timeout.connect(_on_ai_timer_timeout)
	add_child(_ai_timer)
	_music = AudioStreamPlayer.new()
	_music.stream = load(BATTLE_MUSIC_PATH) as AudioStream
	add_child(_music)


func _add_hand_row(player_index: int) -> void:
	var hand := HandRow.new(_glossary)
	hand.card_clicked.connect(_on_view_clicked)
	hand.card_hovered.connect(_on_view_hovered)
	add_child(hand)
	_hand_rows[player_index] = hand


func _add_counters(player_index: int, at_top: bool) -> void:
	var shown := PlayerCounters.new(at_top)
	shown.hovered.connect(_on_view_hovered)
	add_child(shown)
	_counters[player_index] = shown


## La moitié du plateau de ce joueur, ses lignes de haut en bas à l'écran, à partir de cette rangée du
## gabarit.
func _add_board_half(player_index: int, lines: Array[Board.Line], first_row: int) -> void:
	var half := BoardHalf.new(lines, first_row, _glossary)
	half.view_clicked.connect(_on_view_clicked)
	half.view_hovered.connect(_on_view_hovered)
	half.swap_clicked.connect(click_key.bind(ActionKeys.SWAP_BUTTON))
	add_child(half)
	_board_halves[player_index] = half


func _build_panels() -> void:
	# À droite du plateau, sous la zone de résolution, à la place de la consigne : le plateau, la carte
	# en résolution et la flèche de l'attaque restent visibles.
	_response_panel = ModalPanel.new()
	_response_panel.place_at(ScreenLayout.RESPONSE_WINDOW, ScreenLayout.WINDOW_FRAME_CORNER)
	# Pas de voile : la question porte sur ce qui se passe sur le plateau, qui reste lisible.
	_response_panel.set_dimmed(false)
	var text_width: int = ScreenLayout.RESPONSE_WINDOW.size.x - 2 * ScreenLayout.WINDOW_FRAME_CORNER
	_response_label = _response_panel.add_text("", text_width)
	_response_panel.add_spacer()
	var response_buttons: Array[Button] = _response_panel.add_buttons(["Répondre", "Passer"], RESPONSE_BUTTON_SIZE)
	response_buttons[0].pressed.connect(answer_response)
	response_buttons[1].pressed.connect(_on_pass_response)
	add_child(_response_panel)
	_discard_panel = DiscardPanel.new(_glossary)
	_discard_panel.card_clicked.connect(_on_discard_card_clicked)
	_discard_panel.card_hovered.connect(_on_view_hovered)
	add_child(_discard_panel)
	_end_panel = ModalPanel.new()
	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_override("font", PixelTheme.title_font())
	_end_title.add_theme_font_size_override("font_size", PixelTheme.BIG_TITLE_FONT_SIZE)
	_end_title.add_theme_color_override("font_color", PixelTheme.GOLD)
	_end_panel.content.add_child(_end_title)
	_end_label = _end_panel.add_text("")
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var end_buttons: Array[Button] = _end_panel.add_buttons(["Voir le plateau", "Nouvelle partie"])
	end_buttons[0].pressed.connect(_end_panel.close)
	end_buttons[1].pressed.connect(_on_new_match_pressed)
	add_child(_end_panel)
	_choice_panel = ModalPanel.new("Que voulez-vous faire ?")
	_choice_scroll = ScrollContainer.new()
	_choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choice_panel.content.add_child(_choice_scroll)
	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", CHOICE_SEPARATION)
	_choice_scroll.add_child(_choice_box)
	_choice_panel.add_buttons(["Annuler"])[0].pressed.connect(cancel_selection)
	add_child(_choice_panel)
	_deck_order_panel = DeckOrderPanel.new(_glossary)
	_deck_order_panel.confirmed.connect(_on_deck_order_confirmed)
	_deck_order_panel.card_hovered.connect(_on_view_hovered)
	add_child(_deck_order_panel)


## Le menu, au-dessus de tout (l'écran d'avant-combat compris) : une colonne de boutons.
func _build_menu() -> void:
	_menu_panel = ModalPanel.new(MENU_TITLE, Rect2i(Vector2i.ZERO, ScreenLayout.SCREEN_SIZE))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ModalPanel.SEPARATION)
	_menu_panel.content.add_child(column)
	var actions: Array[Callable] = [_menu_panel.close, _on_new_match_pressed, WindowMode.toggle, _quit]
	for index: int in MENU_ITEMS.size():
		var button := Button.new()
		button.text = MENU_ITEMS[index]
		button.custom_minimum_size = Vector2(MENU_BUTTON_SIZE)
		button.pressed.connect(actions[index])
		column.add_child(button)
	add_child(_menu_panel)


func _quit() -> void:
	get_tree().quit()


## L'ordre choisi dans la fenêtre : l'écran joue l'action du moteur qui remet les cartes ainsi.
func _on_deck_order_confirmed(order: Array[CardInstance]) -> void:
	for action: MatchAction in picker.actions:
		if action.kind == MatchAction.Kind.PUT_BACK_ON_DECK and action.order == order:
			perform(action)
			return


## La question « Que voulez-vous faire ? » : un bouton par action ; au-delà de la hauteur permise, la
## liste défile.
func _open_choice(actions: Array[MatchAction]) -> void:
	_choice_actions = actions
	for child: Node in _choice_box.get_children():
		_choice_box.remove_child(child)
		child.queue_free()
	var first_button: Button = null
	var height: int = 0
	for action: MatchAction in actions:
		var button := Button.new()
		button.text = ActionLabels.of(action, game)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var text_height: int = PixelTheme.wrapped_height(button.text, ScreenLayout.DIALOG_TEXT_WIDTH - CHOICE_TEXT_MARGIN)
		var button_height: int = text_height + int(PixelTheme.button_box("normal").get_minimum_size().y)
		button.custom_minimum_size = Vector2(ScreenLayout.DIALOG_TEXT_WIDTH, button_height)
		button.pressed.connect(choose.bind(action))
		_choice_box.add_child(button)
		height += button_height + CHOICE_SEPARATION
		if first_button == null:
			first_button = button
	_choice_scroll.custom_minimum_size = Vector2(
		ScreenLayout.DIALOG_TEXT_WIDTH + CHOICE_SCROLLBAR_ROOM, mini(height - CHOICE_SEPARATION, CHOICE_LIST_MAX_HEIGHT)
	)
	_choice_panel.open()
	# Le clavier ne doit pas presser, sous la question, un bouton cliqué avant elle.
	first_button.grab_focus()


func _on_new_match_pressed() -> void:
	start_new_match(randi() % MAX_RANDOM_SEED)
