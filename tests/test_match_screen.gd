extends GutTest
## MatchScreen : l'écran du match à deux joueurs sur le même écran (T08a). Il n'a aucune règle : il
## affiche le moteur et ne joue que les actions qu'il énumère. Le jeu contre l'IA (T09) est essayé
## dans test_match_screen_ai.gd.

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
## Les graines des parties jouées de bout en bout par l'écran.
const PLAYED_SEEDS: Array[int] = [11, 12]
## Garde-fou d'une partie jouée au hasard.
const MAX_ACTIONS: int = 3000

var screen: MatchScreen
var performed: Array[ActionResult] = []
var performed_actions: Array[MatchAction] = []


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	performed.clear()
	performed_actions.clear()
	screen.action_performed.connect(
		func(action: MatchAction, result: ActionResult) -> void:
			performed.append(result)
			performed_actions.append(action)
	)


## À deux joueurs, pas d'écran d'avant-combat : le match se lance aussitôt.
func test_two_players_start_without_the_pre_combat_screen() -> void:
	assert_false(screen.pre_combat_screen().visible)
	assert_not_null(screen.game)
	assert_ne(screen.game.state.phase, MatchState.Phase.NOT_STARTED, "le match a commencé")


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


func test_choosing_another_playable_card_is_not_an_error() -> void:
	var birds: PlayerState = screen.game.state.players[BIRDS]
	birds.resources = 10
	birds.hand.append(CardInstance.new(_card("res://data/deck_birds.csv", "faucon_pelerin")))
	birds.hand.append(CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse")))
	screen.click_key(ActionKeys.PASS_BUTTON)
	var hand: Array[CardView] = screen.hand_views(BIRDS)
	var falcon: CardView = hand[-2]
	var hawk: CardView = hand[-1]
	screen.click_key(falcon.key)
	assert_eq(hawk.modulate, Color.WHITE, "la Buse reste jouable pendant que le Faucon est choisi")
	screen.click_key(hawk.key)
	assert_eq_deep(screen.picker.selected, [hawk.key])
	assert_eq(screen.notice_text(), "")


func test_clicking_the_elements_of_an_action_plays_it() -> void:
	screen.click_key(ActionKeys.place(BIRDS, Board.Line.FRONT, 1))
	assert_eq(performed.size(), 1)
	assert_true(performed[0].ok)
	assert_not_null(screen.game.state.players[BIRDS].board.entity_at(Board.Line.FRONT, 1), "le Têtard du Marécage")


## Une créature peut attaquer une cible, ou viser la même avec sa capacité : après les clics, l'écran
## demande laquelle.
func test_the_screen_asks_which_action_when_the_clicks_designate_several() -> void:
	var troubadour := _click_troubadour_and_target()
	var choices: Array[MatchAction] = screen.choice_actions()
	assert_eq(choices.size(), 2, "attaquer, ou engager avec la capacité")
	var attack: MatchAction = null
	for action: MatchAction in choices:
		if action.kind == MatchAction.Kind.ATTACK:
			attack = action
	assert_not_null(attack)
	screen.choose(attack)
	assert_true(screen.choice_actions().is_empty(), "la question se ferme")
	assert_same(performed_actions[-1], attack)
	assert_true(troubadour.has_attacked)


func test_cancelling_the_question_cancels_the_selection() -> void:
	_click_troubadour_and_target()
	assert_false(screen.choice_actions().is_empty())
	screen.cancel_selection()
	assert_true(screen.choice_actions().is_empty())
	assert_true(screen.picker.selected.is_empty())


## Une action jouée autrement ferme la question : ses réponses, d'un état passé, ne jouent plus rien.
func test_a_new_state_closes_the_question() -> void:
	_click_troubadour_and_target()
	var stale: Array[MatchAction] = screen.choice_actions()
	assert_false(stale.is_empty())
	var end_phase: MatchAction = null
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.END_PHASE:
			end_phase = action
	screen.perform(end_phase)
	assert_true(screen.choice_actions().is_empty())
	var count: int = performed.size()
	screen.choose(stale[0])
	assert_eq(performed.size(), count, "une réponse périmée ne joue rien")


## Un clic qui change les éléments choisis ferme la question : elle ne propose plus rien de choisi.
func test_another_click_closes_the_question() -> void:
	_click_troubadour_and_target()
	assert_false(screen.choice_actions().is_empty())
	var hawk: CardInstance = screen.game.state.players[BIRDS].board.entity_at(Board.Line.FRONT, 0)
	screen.click_key(ActionKeys.card(hawk))
	assert_eq_deep(screen.picker.selected, [ActionKeys.card(hawk)])
	assert_true(screen.choice_actions().is_empty())


func test_the_question_takes_the_keyboard_focus() -> void:
	_click_troubadour_and_target()
	var focused: Button = screen.get_viewport().gui_get_focus_owner() as Button
	assert_not_null(focused, "un bouton du bas ne reste pas sous la question")
	if focused != null:
		assert_eq(focused.text, ActionLabels.of(screen.choice_actions()[0], screen.game))


## T08b : l'écran donne aux cartes les textes de data/ pour leurs infobulles.
func test_the_cards_of_the_screen_explain_their_race() -> void:
	var birds: PlayerState = screen.game.state.players[BIRDS]
	birds.hand.append(CardInstance.new(_card("res://data/deck_birds.csv", "faucon_pelerin")))
	screen.click_key(ActionKeys.PASS_BUTTON)
	await wait_process_frames(2)
	var falcon: CardView = screen.hand_views(BIRDS)[-1]
	var found: Array[String] = []
	for x: int in range(0, int(falcon.size.x), 3):
		for y: int in range(0, int(falcon.size.y), 3):
			var tooltip: String = falcon.tooltip_at(Vector2(x, y))
			if tooltip.begins_with("Oiseau\n") and not found.has(tooltip):
				found.append(tooltip)
	assert_eq(found.size(), 1, "le survol de la race")
	if found.size() == 1:
		assert_string_contains(found[0], "%s : " % CardIds.FLYING_TRAIT)
		assert_false(found[0].contains(CardGlossary.MISSING_TEXT))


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


## Le Grand-Duc stratège fait regarder les 3 cartes du dessus du deck : une fenêtre les montre, le
## joueur les numérote dans l'ordre où il les piochera, puis confirme.
func test_the_player_orders_the_cards_put_back_on_the_deck_in_a_window() -> void:
	_birds_look_at_their_deck()
	var panel: DeckOrderPanel = screen.deck_order_panel()
	assert_true(panel.visible)
	assert_string_contains(screen.instruction_text(), "choisissez leur ordre dans la fenêtre")
	var views: Array[CardView] = panel.card_views()
	assert_eq(views.size(), 3)
	var chosen: Array[CardInstance] = [views[2].card, views[0].card, views[1].card]
	for index: int in [2, 0, 1]:
		views[index].clicked.emit(views[index])
	panel.confirm()
	assert_false(panel.visible)
	assert_true(performed[-1].ok)
	assert_ne(screen.game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	var deck: Array[CardInstance] = screen.game.state.players[BIRDS].deck
	var from_the_top: Array[CardInstance] = [deck[-1], deck[-2], deck[-3]]
	assert_eq_deep(from_the_top, chosen)


## Clique les éléments de l'action ; si d'autres actions désignent les mêmes, la choisit dans la liste.
func _play_like_a_player(action: MatchAction) -> void:
	var count: int = performed.size()
	if screen.is_response_question_open():
		screen.answer_response()
	var keys: Array[String] = screen.picker.keys_of(action)
	for key: String in keys:
		if performed.size() == count:
			screen.click_key(key)
	if performed.size() == count and not keys.is_empty() and screen.choice_actions().is_empty():
		screen.click_key(keys[-1])
	if performed.size() == count and screen.choice_actions().has(action):
		screen.choose(action)
	if performed.size() == count:
		screen.cancel_selection()
		screen.perform(action)
	assert_same(performed_actions[-1], action, "le clic joue l'action choisie, pas une autre")


## Les oiseaux, au premier tour, mettent le Grand-Duc stratège en ligne de front et l'activent : ils
## regardent les 3 cartes du dessus de leur deck.
func _birds_look_at_their_deck() -> void:
	screen.game.state.players[BIRDS].swap_commanders()
	if screen.game.awaited_decision() == MatchState.Decision.TERRAIN_TOKEN:
		screen.perform(_legal_action(BIRDS, MatchAction.Kind.PASS))
	var look: MatchAction = null
	for action: MatchAction in ActionCatalog.legal_actions(screen.game, BIRDS):
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER and action.commander_line == Board.Line.FRONT:
			look = action
	screen.perform(look)
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.DECK_ORDER)


func _legal_action(player_index: int, kind: MatchAction.Kind) -> MatchAction:
	for action: MatchAction in ActionCatalog.legal_actions(screen.game, player_index):
		if action.kind == kind:
			return action
	return null


## Le Troubadour Batracien (prêté aux oiseaux), en combat, puis une grenouille qu'il peut attaquer.
## Sa capacité ne se joue qu'en phase principale : une capacité qui se jouerait en combat, sur la même
## cible (aucune dans le POC), est ajoutée à la main aux actions de l'écran.
func _click_troubadour_and_target() -> CardInstance:
	var game: Match = screen.game
	var birds: PlayerState = game.state.players[BIRDS]
	birds.board.place(CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse")), Board.Line.FRONT, 0)
	var troubadour := CardInstance.new(_card("res://data/deck_batrachians.csv", "troubadour_batracien"))
	birds.board.place(troubadour, Board.Line.BACK, 1)
	var target := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	game.state.players[BATRACHIANS].board.place(target, Board.Line.FRONT, 1)
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	var ability := MatchAction.new(MatchAction.Kind.ACTIVATE, BIRDS)
	ability.card = troubadour
	ability.targets = EffectTargets.on(target)
	var actions: Array[MatchAction] = screen.picker.actions.duplicate()
	actions.append(ability)
	screen.picker = ActionPicker.new(actions, game)
	screen.click_key(ActionKeys.card(troubadour))
	screen.click_key(ActionKeys.card(target))
	return troubadour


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
