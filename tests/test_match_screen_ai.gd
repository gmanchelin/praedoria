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

var screen: MatchScreen
var performed: Array[MatchAction] = []
var results: Array[ActionResult] = []


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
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


## Le délai passé, l'écran rattrape le moteur : le Têtard invoqué paraît, au plateau et au journal.
func test_after_the_delay_the_screen_shows_the_player_action() -> void:
	_screen_after_a_player_action(false)
	var held_log: String = screen.log_text()
	var held_board: String = _board_text()
	screen.finish_ai_thinking()
	assert_ne(screen.log_text(), held_log, "le journal reprend")
	assert_ne(_board_text(), held_board, "le plateau montre le Têtard")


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


## Le joueur ne voit jamais les cartes que l'IA regarde sur son deck (Grand-Duc stratège).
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
	for result: ActionResult in results:
		assert_true(result.ok, result.reason)


# --- Outils ---------------------------------------------------------------------------------------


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


## Ce que montre l'écran : délai, actions, question, consigne, phase, journal, plateau et zone de
## résolution.
func _shown() -> Array[String]:
	var shown: Array[String] = [
		str(screen.is_ai_thinking()), str(screen.picker.actions.size()), str(screen.is_response_question_open()),
		screen.instruction_text(), screen.phase_text(), screen.log_text(), _board_text(),
		str(screen.resolution_views().size()),
	]
	return shown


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


## Une IA qui active le Grand-Duc stratège dès qu'elle le peut : elle regarde son deck.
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
