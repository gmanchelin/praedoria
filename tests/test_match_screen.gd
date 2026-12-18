extends GutTest
## MatchScreen : l'écran du match à deux joueurs sur le même écran (T08a). Il n'a aucune règle : il
## affiche le moteur et ne joue que les actions qu'il énumère.

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
## Les graines des parties jouées de bout en bout par l'écran.
const PLAYED_SEEDS: Array[int] = [11, 12]
## Garde-fou d'une partie jouée au hasard.
const MAX_ACTIONS: int = 3000

var screen: MatchScreen
var performed: Array[ActionResult] = []


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	performed.clear()
	screen.action_performed.connect(
		func(_action: MatchAction, result: ActionResult) -> void: performed.append(result)
	)


func test_the_hand_of_the_awaited_player_is_shown_and_the_other_is_hidden() -> void:
	assert_eq(screen.game.awaited_player(), BIRDS, "les Prédateurs Aériens commencent")
	assert_eq(screen.viewer_index, BIRDS)
	for view: CardView in screen.hand_views(BIRDS):
		assert_not_null(view.card)
	assert_eq(screen.hand_views(BATRACHIANS).size(), screen.game.state.players[BATRACHIANS].hand.size())
	for view: CardView in screen.hand_views(BATRACHIANS):
		assert_null(view.card, "face cachée")


func test_the_screen_offers_the_actions_of_the_engine() -> void:
	var expected := ActionCatalog.legal_actions(screen.game, BIRDS)
	assert_eq(screen.picker.actions.size(), expected.size())


func test_a_card_that_cannot_be_played_is_dimmed_and_its_click_explained() -> void:
	var hand: Array[CardView] = screen.hand_views(BIRDS)
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN, "le Marécage propose un Têtard")
	assert_eq(hand[0].modulate, CardView.DIMMED, "pendant le choix du Têtard, la main attend")
	screen.click_key(hand[0].key)
	assert_true(performed.is_empty())
	assert_string_contains(screen.notice_text(), "Rien à faire")


func test_clicking_the_elements_of_an_action_plays_it() -> void:
	screen.click_key(ActionKeys.place(BIRDS, Board.Line.FRONT, 1))
	assert_eq(performed.size(), 1)
	assert_true(performed[0].ok)
	assert_not_null(screen.game.state.players[BIRDS].board.entity_at(Board.Line.FRONT, 1), "le Têtard du Marécage")


## GDD, Quand jouer un sort rapide : la question posée au joueur qui a un sort rapide jouable.
func test_a_player_with_a_fast_spell_is_asked_whether_to_respond() -> void:
	var game: Match = screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var birds: PlayerState = game.state.players[BIRDS]
	birds.resources = 10
	batrachians.resources = 10
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	batrachians.board.place(frog, Board.Line.FRONT, 0)
	var other_frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	batrachians.board.place(other_frog, Board.Line.FRONT, 1)
	batrachians.hand.append(CardInstance.new(_card("res://data/deck_batrachians.csv", "repli_dans_le_grand_etang")))
	var claws := CardInstance.new(_card("res://data/deck_birds.csv", "serres_lacerantes"))
	birds.hand.append(claws)
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.perform(_action_casting(claws, frog))
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_true(screen.is_response_question_open())
	assert_eq(screen.viewer_index, BATRACHIANS, "on voit la main de celui qui peut répondre")
	assert_eq(
		screen.response_question_text(),
		"Votre adversaire vient d'effectuer une action pour laquelle vous avez une réponse en main."
		+ " Voulez-vous répondre ?"
	)
	screen.answer_response()
	assert_false(screen.is_response_question_open())
	screen.click_key(ActionKeys.PASS_BUTTON)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)
	assert_eq(screen.viewer_index, BIRDS)


## Critère T08a : un match complet se joue de bout en bout par l'écran, jusqu'à la victoire d'une
## allégeance. Chaque action se joue comme à la souris : en cliquant ses éléments, ou dans la liste
## des choix.
func test_whole_matches_are_played_through_the_screen() -> void:
	for seed_value: int in PLAYED_SEEDS:
		screen.start_new_match(seed_value)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var steps: int = 0
		while not screen.game.state.is_over() and steps < MAX_ACTIONS:
			var actions: Array[MatchAction] = screen.picker.actions
			assert_false(actions.is_empty(), "graine %d : le joueur attendu a une action" % seed_value)
			if actions.is_empty():
				return
			_play_like_a_player(actions[rng.randi_range(0, actions.size() - 1)])
			steps += 1
		assert_true(screen.game.state.is_over(), "graine %d : la partie se termine" % seed_value)
		assert_eq(screen.game.state.outcome, MatchState.Outcome.VICTORY)
		assert_true(screen.is_end_panel_open())
	for result: ActionResult in performed:
		assert_true(result.ok, result.reason)


## Clique les éléments de l'action ; si d'autres actions désignent les mêmes, la choisit dans la liste.
func _play_like_a_player(action: MatchAction) -> void:
	var count: int = performed.size()
	if screen.is_response_question_open():
		screen.answer_response()
	var keys: Array[String] = screen.picker.keys_of(action)
	for key: String in keys:
		if performed.size() == count:
			screen.click_key(key)
	if performed.size() == count and not keys.is_empty():
		screen.click_key(keys[-1])
	if performed.size() == count:
		screen.cancel_selection()
		screen.perform(action)


func _action_casting(spell: CardInstance, target: CardInstance) -> MatchAction:
	for action: MatchAction in screen.picker.actions:
		if action.card == spell and action.targets.creature == target:
			return action
	return null


static func _card(path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(path):
		if card.id == id:
			return card
	return null
