extends GutTest
## MatchScreen contre l'IA (T09) : par défaut, le joueur joue les Batraciens et l'IA les Oiseaux. L'IA
## prend le même délai après chaque action du joueur, qu'elle ait une réponse ou non : son temps de
## réflexion ne trahit pas sa main. Les tests n'attendent pas ce délai (finish_ai_thinking), sauf un.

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
	performed.clear()
	results.clear()
	screen.action_performed.connect(
		func(action: MatchAction, result: ActionResult) -> void:
			performed.append(action)
			results.append(result)
	)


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
## montre rien qui dise si le moteur attend l'IA.
func test_the_ai_takes_the_same_delay_whether_or_not_it_has_an_answer() -> void:
	var without_answer: Array[String] = _screen_after_a_player_action(false)
	before_each()
	var with_answer: Array[String] = _screen_after_a_player_action(true)
	assert_eq_deep(with_answer, without_answer)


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
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	var token: MatchAction = null
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.SUMMON_TERRAIN_TOKEN:
			token = action
			break
	screen.perform(token)
	var expected_awaited: int = BIRDS if ai_has_answer else BATRACHIANS
	assert_eq(screen.game.awaited_player(), expected_awaited, "le moteur attend l'IA seulement si elle peut répondre")
	return [
		str(screen.is_ai_thinking()), str(screen.picker.actions.size()), str(screen.is_response_question_open()),
		screen.instruction_text(), screen.phase_text(),
	]


static func _card(path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(path):
		if card.id == id:
			return card
	return null
