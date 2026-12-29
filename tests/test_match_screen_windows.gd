extends GutTest
## Les fenêtres et les boutons de l'écran réagencé (T20) : le Têtard du Marécage proposé dans une fenêtre
## au milieu du plateau (Accepter, puis l'emplacement ; Refuser, le même passe qu'avant) ; les fenêtres de
## décision laissent passer la souris autour d'elles, mais leurs clics sur le plateau ne jouent rien ; le
## journal du combat en entier, derrière le bouton de l'en-tête ; Échap le referme d'abord ; le bouton
## Échanger n'apparaît qu'au joueur affiché, pendant sa phase de combat. L'écran est à deux joueurs, sans
## délai d'IA ; les animations durent zéro.

const BATRACHIANS: int = 0
const BIRDS: int = 1
## Au premier tour (graine 7), le Marécage propose un Têtard aux Prédateurs Aériens.
const SEED: int = 7

var screen: MatchScreen
var performed: Array[MatchAction] = []


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	performed.clear()
	screen.action_performed.connect(func(action: MatchAction, _result: ActionResult) -> void: performed.append(action))


# --- Le Têtard du terrain --------------------------------------------------------------------------------


## Le Marécage propose son Têtard dans une fenêtre au milieu du plateau, qui le nomme, avec « Accepter »
## et « Refuser ».
func test_the_swamp_offers_its_tadpole_in_a_window() -> void:
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	assert_true(screen.is_token_question_open())
	assert_string_contains(screen.token_question_text(), "Marécage")
	assert_string_contains(screen.token_question_text(), "Têtard")
	assert_eq(_button_texts(screen.token_panel()), MatchScreen.TOKEN_BUTTONS)
	assert_false(screen.token_panel().is_dimmed(), "le plateau reste lisible")


## « Accepter » ferme la fenêtre : le joueur choisit l'emplacement comme avant (en surbrillance), et le
## clic sur un emplacement invoque le Têtard par l'API du match.
func test_accepting_the_tadpole_lets_the_player_choose_its_place() -> void:
	_press(screen.token_panel(), "Accepter")
	assert_false(screen.is_token_question_open())
	assert_true(performed.is_empty(), "accepter ne joue encore rien")
	var view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 1)
	assert_eq(view.highlight(), CardView.Highlight.CLICKABLE, "les emplacements libres en surbrillance")
	view.clicked.emit(view)
	assert_eq(performed.size(), 1)
	assert_eq(performed[0].kind, MatchAction.Kind.SUMMON_TERRAIN_TOKEN)
	assert_not_null(screen.game.state.players[BIRDS].board.entity_at(Board.Line.FRONT, 1), "le Têtard est là")
	assert_false(screen.is_token_question_open(), "la question ne revient pas")


## « Refuser » joue le même passe que le bouton du bas : le moteur n'attend plus le Têtard.
func test_refusing_the_tadpole_is_the_same_pass_as_before() -> void:
	var pass_action: MatchAction = null
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.PASS:
			pass_action = action
	assert_not_null(pass_action, "le moteur propose de passer")
	_press(screen.token_panel(), "Refuser")
	assert_eq(performed.size(), 1)
	assert_eq(performed[0].kind, MatchAction.Kind.PASS)
	assert_ne(screen.game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	assert_false(screen.is_token_question_open())
	for player_index: int in [BATRACHIANS, BIRDS]:
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				var entity: CardInstance = screen.game.state.players[player_index].board.entity_at(line, slot)
				assert_true(entity == null or entity.data.id != CardIds.TADPOLE_TOKEN, "aucun Têtard")


## Tant que la fenêtre attend, rien n'est en surbrillance sur le plateau ni dans la main : leurs clics ne
## jouent rien. Après « Accepter », les emplacements libres le sont.
func test_nothing_is_highlighted_while_the_tadpole_window_waits() -> void:
	var highlighted: Array[String] = []
	for player_index: int in [BATRACHIANS, BIRDS]:
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				var view: CardView = screen.slot_view(player_index, line, slot)
				if view.highlight() != CardView.Highlight.NONE:
					highlighted.append(view.key)
	assert_eq(highlighted, [] as Array[String])
	_press(screen.token_panel(), "Accepter")
	assert_eq(screen.slot_view(BIRDS, Board.Line.FRONT, 0).highlight(), CardView.Highlight.CLICKABLE)


## Tant que la fenêtre attend, la consigne et l'aide renvoient à la question du milieu du plateau ;
## après « Accepter », elles disent de choisir l'emplacement.
func test_the_instruction_follows_the_tadpole_window() -> void:
	var birds: String = "Peuple des Prédateurs Aériens"
	assert_eq(screen.instruction_text(), "%s : acceptez ou refusez le Têtard du Marécage." % birds)
	assert_eq(screen.phase_bar().hint_text(), "Répondez à la question au milieu du plateau.")
	_press(screen.token_panel(), "Accepter")
	assert_eq(screen.instruction_text(), "%s : choisissez l'emplacement du Têtard, ou refusez-le." % birds)
	assert_eq(screen.phase_bar().hint_text(), "Cliquez un élément en surbrillance, ou choisissez à droite.")


## Avant « Accepter », rien d'autre que la fenêtre ne décide du Têtard : la liste des actions à droite
## est vide (aucun emplacement n'y est proposé) et le bouton du bas est grisé. Après « Accepter », la
## liste propose les emplacements et le refus, et le bouton du bas refuse.
func test_before_accepting_only_the_window_decides_the_tadpole() -> void:
	assert_true(screen.is_token_question_open())
	assert_eq(screen.side_panel().choice_buttons().size(), 0, "aucun emplacement proposé à droite")
	assert_true(screen.phase_bar().button().disabled, "le bouton du bas attend la fenêtre")
	screen.phase_bar().button().pressed.emit()
	assert_true(performed.is_empty())
	_press(screen.token_panel(), "Accepter")
	var listed: Array[String] = []
	for button: Button in screen.side_panel().choice_buttons():
		listed.append(button.text)
	assert_eq(listed.size(), screen.picker.actions.size(), "les emplacements et le refus, à droite")
	assert_false(screen.phase_bar().button().disabled)
	assert_eq(screen.phase_bar().button().text, "Refuser")


## Ouverte sous une fenêtre de décision, la défausse se regarde : un clic sur une de ses cartes ne joue
## rien.
func test_a_card_of_a_discard_opened_under_a_window_plays_nothing() -> void:
	var discard: CardView = screen.board_half(BIRDS).discard_view()
	discard.clicked.emit(discard)
	var view := CardView.new(null)
	view.key = ActionKeys.PASS_BUTTON
	screen.discard_panel().card_clicked.emit(view)
	view.free()
	assert_true(performed.is_empty(), "rien ne se joue")
	assert_true(screen.is_token_question_open(), "la question attend toujours")


## Contre l'IA, chaque consigne tient dans sa boîte sans défiler : le joueur la lit pour agir. Les noms
## les plus longs du match : le peuple du joueur, son terrain, sa créature la plus longue à nommer, à la
## place la plus longue (« arrière 3 »).
func test_every_instruction_against_the_ai_fits_its_box() -> void:
	var human: String = "Peuple du Grand-Étang"
	var longest: String = ""
	for card: CardData in CardLoader.new().load_file("res://data/deck_batrachians.csv"):
		if card.card_type != CardData.CardType.SPELL and card.display_name.length() > longest.length():
			longest = card.display_name
	var attacker: String = "%s (%s)" % [longest, ActionLabels.place_name(BoardPlace.new(Board.Line.BACK, 2))]
	var instructions: Array[String] = [
		MatchScreen.INSTRUCTION_COMBAT % human, MatchScreen.INSTRUCTION_MAIN % human,
		MatchScreen.INSTRUCTION_RESPOND % human, MatchScreen.INSTRUCTION_PHASE_WINDOW % human,
		MatchScreen.INSTRUCTION_TOKEN_OFFERED % [human, "Marécage"], MatchScreen.INSTRUCTION_TOKEN_PLACE % human,
		MatchScreen.INSTRUCTION_NEW_TARGET % [attacker, human],
		MatchScreen.INSTRUCTION_HAND_DISCARD % [human, RulesConfig.MAX_HAND_SIZE, 9],
		MatchScreen.INSTRUCTION_EFFECT_DISCARD % human, MatchScreen.INSTRUCTION_DECK_ORDER % human,
		MatchScreen.INSTRUCTION_AI_THINKING % "Peuple des Prédateurs Aériens",
		MatchScreen.INSTRUCTION_AI_PLAYED % "Peuple des Prédateurs Aériens", MatchScreen.INSTRUCTION_OVER,
	]
	var box: TextBox = screen.phase_bar().instruction_box()
	var margins := Vector2i(box.get_theme_stylebox("panel").get_minimum_size())
	var text_size: Vector2i = ScreenLayout.INSTRUCTION_BOX.size - margins
	for instruction: String in instructions:
		assert_lte(PixelTheme.wrapped_height(instruction, text_size.x), text_size.y, instruction)


## Après « Accepter », le bouton du bas refuse encore le Têtard.
func test_after_accepting_the_main_button_still_refuses() -> void:
	_press(screen.token_panel(), "Accepter")
	assert_eq(screen.phase_bar().button().text, "Refuser")
	screen.phase_bar().button().pressed.emit()
	assert_eq(performed[-1].kind, MatchAction.Kind.PASS)


## La fenêtre de phase (un sort rapide jouable pendant la pioche ou la fin de tour) cache le bandeau de
## phase, au milieu du plateau : sa question commence par le texte du bandeau.
func test_the_phase_window_question_names_the_moment_of_the_turn() -> void:
	var birds: PlayerState = screen.game.state.players[BIRDS]
	for card: CardData in CardLoader.new().load_file("res://data/deck_birds.csv"):
		if card.id == "buse_chasseresse":
			birds.board.place(CardInstance.new(card), Board.Line.FRONT, 1)
		elif card.id == "cri_de_chasse":
			birds.hand.append(CardInstance.new(card))
	birds.resources = RulesConfig.MAX_RESOURCES
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.PHASE_WINDOW)
	assert_true(screen.is_response_question_open())
	assert_string_contains(screen.phase_text(), "Fin de tour")
	assert_true(screen.response_question_text().begins_with(screen.phase_text() + " : "), screen.response_question_text())


# --- Les fenêtres de décision et la souris -------------------------------------------------------------


## Une fenêtre de décision laisse passer la souris autour de sa boîte (on survole encore les cartes pour
## les lire), mais un clic sur le plateau ne joue rien tant qu'elle attend sa réponse.
func test_a_decision_window_lets_the_mouse_through_but_not_the_clicks() -> void:
	for panel: ModalPanel in [screen.token_panel(), screen.response_panel()]:
		assert_eq(panel.mouse_filter, Control.MOUSE_FILTER_IGNORE, "la souris passe autour")
	var view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 1)
	view.clicked.emit(view)
	assert_true(performed.is_empty(), "le clic sur l'emplacement ne joue rien")
	assert_true(screen.is_token_question_open(), "la question attend sa réponse")
	var commander: CardView = screen.board_half(BIRDS).commander_view(Board.Line.FRONT)
	screen.hover(commander)
	assert_string_contains(screen.details_text(), commander.commander.data.display_name, "le survol montre la carte")


## Un clic sur une défausse l'ouvre en grand, même sous une question : la regarder ne joue rien.
func test_a_discard_still_opens_under_a_decision_window() -> void:
	var discard: CardView = screen.board_half(BATRACHIANS).discard_view()
	discard.clicked.emit(discard)
	assert_true(screen.discard_panel().visible)
	assert_true(performed.is_empty())


# --- Le journal du combat ------------------------------------------------------------------------------


## Le bouton du journal, carré, dans l'en-tête : il ouvre le journal en entier, depuis le premier tour,
## et le referme.
func test_the_log_button_shows_the_whole_log_since_the_first_turn() -> void:
	_play_a_few_actions()
	var lines: Array[String] = screen.match_log.lines
	assert_gt(lines.size(), 5)
	var log_button: Button = screen.header().log_button()
	assert_eq(log_button.text, "", "un bouton à icône")
	assert_not_null(log_button.icon)
	log_button.pressed.emit()
	assert_true(screen.is_log_open())
	assert_eq(screen.log_panel().text(), "\n".join(lines), "toutes les lignes, dans l'ordre")
	assert_string_contains(screen.log_panel().text(), "Tour 1")
	log_button.pressed.emit()
	assert_false(screen.is_log_open(), "le même bouton le referme")


## Ouvert, le journal suit la partie : une nouvelle ligne s'y ajoute à son heure.
func test_the_open_log_follows_the_match() -> void:
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.toggle_log()
	var before: int = screen.match_log.lines.size()
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	assert_gt(screen.match_log.lines.size(), before)
	assert_eq(screen.log_panel().text(), "\n".join(screen.match_log.lines))


## Échap, le journal ouvert, le referme sans ouvrir le menu ; le clic droit aussi.
func test_escape_closes_the_log_before_opening_the_menu() -> void:
	screen.toggle_log()
	screen._input(_escape())
	assert_false(screen.is_log_open())
	assert_false(screen.is_menu_open(), "Échap ferme le journal, n'ouvre pas le menu")
	screen._input(_escape())
	assert_true(screen.is_menu_open(), "ensuite, Échap ouvre le menu")
	screen._input(_escape())
	screen.toggle_log()
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	screen._input(right_click)
	assert_false(screen.is_log_open(), "le clic droit le referme aussi")


## Le journal, dans la police du corps, défile par lignes entières ; ouvert, il montre ses dernières
## lignes. Une nouvelle partie le vide.
func test_the_log_scrolls_by_whole_lines_and_a_new_match_clears_it() -> void:
	for index: int in 60:
		screen.log_panel().add_line("Ligne %d du journal, assez longue pour être coupée en deux dans la fenêtre." % index)
	screen.toggle_log()
	await wait_process_frames(3)
	var box: TextBox = screen.log_panel().text_box()
	assert_true(box.is_overflowing())
	assert_false(box.has_more_below(), "ouvert, il montre la fin")
	box.scroll_lines(-TextBox.SCROLL_LINES)
	var bar: VScrollBar = box.label.get_v_scroll_bar()
	assert_eq(int(bar.value) % PixelTheme.LINE_HEIGHT, 0, "par lignes entières")
	assert_eq(int(box.label.size.y) % PixelTheme.LINE_HEIGHT, 0, "des lignes entières se voient")
	screen.start_new_match(SEED + 1)
	assert_false(screen.is_log_open())
	assert_false(screen.log_panel().text().contains("Ligne 0 du journal"))


## Le menu est un bouton carré à icône (une roue dentée) : il ouvre le même menu qu'Échap.
func test_the_menu_is_a_square_icon_button() -> void:
	var button: Button = screen.header().menu_button()
	assert_eq(button.text, "")
	assert_not_null(button.icon)
	assert_eq(Vector2i(ScreenLayout.MENU_BUTTON.size), Vector2i(16, 16))
	assert_eq(ScreenLayout.LOG_BUTTON.size, ScreenLayout.MENU_BUTTON.size)
	button.pressed.emit()
	assert_true(screen.is_menu_open())


# --- Le bouton Échanger --------------------------------------------------------------------------------


## T20 : le bouton Échanger n'apparaît qu'au joueur affiché, pendant sa phase de combat, quand le moteur
## propose l'échange ; il disparaît une fois les commandants échangés (une fois par tour).
func test_the_swap_button_shows_only_in_the_combat_phase_when_allowed() -> void:
	var birds_half: BoardHalf = screen.board_half(BIRDS)
	var frogs_half: BoardHalf = screen.board_half(BATRACHIANS)
	assert_false(birds_half.is_swap_shown(), "pas pendant le choix du Têtard")
	screen.click_key(ActionKeys.PASS_BUTTON)
	assert_eq(screen.game.state.phase, MatchState.Phase.MAIN)
	assert_false(birds_half.is_swap_shown(), "pas en phase principale")
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	assert_eq(screen.game.state.phase, MatchState.Phase.COMBAT)
	assert_true(screen.game.can_swap_commanders(BIRDS))
	assert_true(birds_half.is_swap_shown(), "en phase de combat")
	assert_false(birds_half.swap_button().disabled)
	assert_false(frogs_half.is_swap_shown(), "jamais pour l'autre joueur")
	birds_half.swap_button().pressed.emit()
	assert_eq(performed[-1].kind, MatchAction.Kind.SWAP_COMMANDERS)
	assert_false(birds_half.is_swap_shown(), "une fois par tour")
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	for half: BoardHalf in [birds_half, frogs_half]:
		assert_false(half.is_swap_shown(), "hors de la phase de combat")


# --- Outils --------------------------------------------------------------------------------------------


## Les Prédateurs Aériens refusent le Têtard, passent leur phase principale et leur phase de combat ; puis
## les Batraciens commencent leur tour.
func _play_a_few_actions() -> void:
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	if screen.game.awaited_decision() == MatchState.Decision.TERRAIN_TOKEN:
		screen.click_key(ActionKeys.PASS_BUTTON)


func _press(panel: ModalPanel, text: String) -> void:
	for button: Button in _buttons(panel):
		if button.text == text:
			button.pressed.emit()
			return
	fail_test("pas de bouton « %s »" % text)


func _button_texts(panel: ModalPanel) -> Array[String]:
	var texts: Array[String] = []
	for button: Button in _buttons(panel):
		texts.append(button.text)
	return texts


func _buttons(node: Node) -> Array[Button]:
	var found: Array[Button] = []
	for child: Node in node.get_children():
		var button: Button = child as Button
		if button != null:
			found.append(button)
		found.append_array(_buttons(child))
	return found


func _escape() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	return key
