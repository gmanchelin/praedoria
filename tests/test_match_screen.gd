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
## T28 : la phrase de la victoire de chaque joueur, dans la fenêtre de fin et le journal.
const VICTORY_TEXTS: Array[String] = ["Victoire du Peuple du Grand-Étang !", "Victoire du Peuple des Prédateurs Aériens !"]

var screen: MatchScreen
var performed: Array[ActionResult] = []
var performed_actions: Array[MatchAction] = []


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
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


## T08b, T14, T22 : survolée, une carte de l'écran se montre en grand dans le panneau de droite, avec le
## texte de data/ : sa race, et au survol de sa race les traits de sa race (ici le Vol des Oiseaux).
func test_the_cards_of_the_screen_explain_their_race() -> void:
	var birds: PlayerState = screen.game.state.players[BIRDS]
	birds.hand.append(CardInstance.new(_card("res://data/deck_birds.csv", "faucon_pelerin")))
	screen.click_key(ActionKeys.PASS_BUTTON)
	var falcon: CardView = screen.hand_views(BIRDS)[-1]
	falcon.hovered.emit(falcon)
	assert_same(screen.side_panel().zoom().card, falcon.card, "la carte survolée, en grand")
	var text: String = screen.details_text()
	assert_string_contains(text, "Faucon Pèlerin")
	assert_string_contains(text, "Créature · Oiseau – Armée des prédateurs")
	assert_false(text.contains(CardGlossary.MISSING_TEXT))
	# T22 : la race est un lien de la ligne du type ; ses traits (le Vol) s'affichent à son survol.
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	for piece: TextLinks.Piece in box.links().pieces():
		if piece.link == CardText.RACE_LINK:
			var motion := InputEventMouseMotion.new()
			motion.position = Vector2(box.links().shown_rect(piece).get_center())
			box.label.gui_input.emit(motion)
	assert_true(screen.side_panel().glossary_popup().visible, "la race survolée")
	assert_string_contains(screen.side_panel().glossary_popup().text(), "%s : " % CardIds.FLYING_TRAIT)


## Le texte de la carte survolée suit l'état du match : la créature blessée dit ses PV du moment.
func test_the_hovered_card_text_follows_the_match() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var frog_view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	frog_view.hovered.emit(frog_view)
	var before: String = screen.details_text()
	fighters[1].damage = 1
	screen.cancel_selection()
	assert_ne(screen.details_text(), before, "les PV ont changé")
	assert_string_contains(screen.details_text(), "PV %d / %d" % [
		screen.game.remaining_hp_of(fighters[1]), screen.game.max_hp_of(fighters[1]),
	])


## Le survol des ressources et du compteur d'un joueur en donne le détail.
func test_hovering_the_counters_explains_them() -> void:
	screen.hover(screen.counters(BIRDS))
	var text: String = screen.details_text()
	assert_string_contains(text, "Peuple des Prédateurs Aériens")
	assert_string_contains(text, "Ressources : ")
	assert_string_contains(text, "Conquête : 0 / 7")
	assert_null(screen.side_panel().zoom().card, "pas de carte en grand")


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


## Une attaque sans réponse possible : la flèche va de l'attaquant à sa cible, puis s'efface quand
## l'attaque se joue à l'écran (le bond de l'attaquant, T15).
func test_an_attack_shows_an_arrow_from_the_attacker_to_its_target() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var arrow: AttackArrow = screen.attack_arrow()
	var declared: Array[Control] = []
	screen.animation_queue().step_finished.connect(
		func(step: AnimationStep) -> void:
			if step.event == &"attack_declared" and arrow.visible and arrow.is_pointing():
				declared.append_array([arrow.from_view, arrow.to_view])
	)
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	assert_true(performed[-1].ok)
	assert_eq_deep(declared, [
		screen.slot_view(BIRDS, Board.Line.FRONT, 0), screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	] as Array[Control])
	assert_false(arrow.is_pointing(), "l'attaque est finie")
	assert_false(arrow.visible, "elle s'est jouée à l'écran : la flèche s'est effacée")


## La partie du 19/12 : deux créatures de même nom, le joueur ne savait pas laquelle était attaquée.
## La question dit qui attaque qui, avec les places ; la flèche le montre, et suit la cible repliée, puis
## pointe la nouvelle cible du replay. (T20 : la consigne, dans sa boîte étroite à gauche du plateau, reste
## courte, avant comme après « Répondre » : elle tient sans défiler.)
func test_the_question_and_the_arrow_tell_which_creature_is_attacked() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var bird: CardInstance = fighters[0]
	var frog: CardInstance = fighters[1]
	var other: CardInstance = fighters[2]
	var game: Match = screen.game
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var retreat := CardInstance.new(_card("res://data/deck_batrachians.csv", "repli_dans_le_grand_etang"))
	batrachians.hand.append(retreat)
	batrachians.resources = 10
	screen.perform(_action_of(MatchAction.Kind.ATTACK, bird, frog))
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	var attack: String = "Buse Chasseresse (adverse, front 1) attaque Grenouille Sentinelle (front 1)"
	assert_eq(screen.response_question_text(), attack + ". Vous avez une réponse en main : voulez-vous répondre ?")
	assert_eq(screen.instruction_text(), "Peuple du Grand-Étang peut répondre avec un sort rapide, ou passer.")
	var arrow: AttackArrow = screen.attack_arrow()
	assert_true(arrow.is_pointing(), "l'attaque attend la réponse")
	assert_same(arrow.to_view, screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0))
	screen.answer_response()
	assert_eq(screen.instruction_text(), "Peuple du Grand-Étang peut répondre avec un sort rapide, ou passer.")
	screen.perform(_retreat_action(retreat, frog, BoardPlace.new(Board.Line.BACK, 0)))
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_true(arrow.is_pointing(), "l'attaque est rejouée")
	assert_same(arrow.to_view, screen.slot_view(BATRACHIANS, Board.Line.BACK, 0), "la flèche suit la cible repliée")
	assert_eq(
		screen.instruction_text(),
		"L'attaque de Buse Chasseresse (front 1) est rejouée : Peuple des Prédateurs Aériens choisit sa cible,"
		+ " ou y renonce."
	)
	screen.perform(_action_of(MatchAction.Kind.CHOOSE_NEW_TARGET, null, other))
	assert_true(performed[-1].ok)
	assert_same(arrow.to_view, screen.slot_view(BATRACHIANS, Board.Line.FRONT, 1), "puis la nouvelle cible")
	assert_false(arrow.is_pointing(), "l'attaque est finie")


## T20 : tant que la question de la réponse attend, ses boutons seuls décident. La liste à droite ne
## propose pas les sorts rapides, le bouton du bas est grisé, et un clic sur la main ou le plateau ne joue
## rien. Après « Répondre », le joueur choisit son sort comme avant : surbrillance, liste à droite, et
## « Passer » en bas. À deux sur le même écran, c'est le joueur qui peut répondre qui la voit.
func test_before_answering_only_the_question_decides() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	var retreat := CardInstance.new(_card("res://data/deck_batrachians.csv", "repli_dans_le_grand_etang"))
	batrachians.hand.append(retreat)
	batrachians.resources = 10
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	var played: int = performed.size()
	assert_true(screen.is_response_question_open())
	assert_eq(screen.viewer_index, BATRACHIANS)
	assert_eq(screen.side_panel().choice_buttons().size(), 0, "pas de sort rapide à droite avant « Répondre »")
	assert_true(screen.phase_bar().button().disabled, "le bouton du bas attend la question")
	for view: CardView in screen.hand_views(BATRACHIANS):
		assert_eq(view.highlight(), CardView.Highlight.NONE, "rien en surbrillance dans la main")
		view.clicked.emit(view)
	var slot: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	slot.clicked.emit(slot)
	assert_eq(performed.size(), played, "ni la main ni le plateau ne jouent")
	assert_true(screen.picker.selected.is_empty(), "ni ne choisissent")
	assert_true(screen.is_response_question_open())
	screen.answer_response()
	assert_gt(screen.side_panel().choice_buttons().size(), 1, "le sort et « Passer », à droite")
	assert_false(screen.phase_bar().button().disabled)
	assert_eq(screen.phase_bar().button().text, "Passer")
	var retreat_view: CardView = screen.hand_views(BATRACHIANS)[screen.hand_row(BATRACHIANS).index_of(retreat)]
	assert_eq(retreat_view.highlight(), CardView.Highlight.CLICKABLE, "le sort rapide en surbrillance")


## T20 : la question de la réponse s'ouvre au milieu du plateau, compacte. Elle ne cache rien des lignes
## arrière ; des lignes de front, elle laisse voir le haut des cartes adverses (coût, PV, le haut de
## l'illustration) et le bas des cartes du joueur (leurs stats). Le plateau n'est pas assombri ; la
## flèche passe sous la question (son texte reste lisible) et sous les autres fenêtres.
func test_the_response_question_leaves_the_board_and_the_arrow_visible() -> void:
	# Comme en jeu, la question s'ouvre une fois l'écran installé : une image après son entrée dans
	# l'arbre, chaque fenêtre reprend le rectangle de son gabarit (PixelTheme.place).
	await wait_process_frames(2)
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	batrachians.hand.append(CardInstance.new(_card("res://data/deck_batrachians.csv", "repli_dans_le_grand_etang")))
	batrachians.resources = 10
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	assert_true(screen.is_response_question_open())
	await wait_process_frames(2)
	var box: Rect2 = screen.response_panel().box_rect()
	assert_eq(box.get_center(), Vector2(ScreenLayout.BOARD.get_center()), "au milieu du plateau")
	for player_index: int in [BATRACHIANS, BIRDS]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			var back: Rect2 = screen.slot_view(player_index, Board.Line.BACK, slot).get_global_rect()
			assert_false(box.intersects(back), "la question cache l'arrière %d:%d" % [player_index, slot])
			var front: Rect2 = screen.slot_view(player_index, Board.Line.FRONT, slot).get_global_rect()
			var card := Rect2(front.position + Vector2(ScreenLayout.CARD_IN_SLOT), Vector2(ScreenLayout.CARD_SIZE))
			# Le joueur affiché (les Batraciens, attaqués) est en bas : le bas de ses cartes reste visible.
			var kept: Rect2i = ScreenLayout.MINI_STATS_BAND if player_index == BATRACHIANS else ScreenLayout.MINI_COST.merge(ScreenLayout.MINI_HP)
			var visible_part := Rect2(card.position + Vector2(kept.position), Vector2(kept.size))
			assert_false(box.intersects(visible_part), "la question cache %s du front %d:%d" % [kept, player_index, slot])
	assert_false(screen.response_panel().is_dimmed(), "le plateau n'est pas assombri")
	var arrow_index: int = screen.attack_arrow().get_index()
	assert_lt(arrow_index, screen.response_panel().get_index(), "sous la question")
	assert_lt(arrow_index, screen.deck_order_panel().get_index(), "sous les autres fenêtres")


## L'attaque tue la seule créature de front : la ligne arrière avance, une autre carte prend sa place.
## La flèche ne s'y attarde pas : elle la désignerait.
func test_after_a_kill_the_arrow_does_not_linger_on_the_card_that_took_the_place() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs(BoardPlace.new(Board.Line.BACK, 0))
	var frog: CardInstance = fighters[1]
	frog.damage = screen.game.max_hp_of(frog) - 1
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], frog))
	assert_same(screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0).card, fighters[2], "la ligne arrière a avancé")
	assert_false(screen.attack_arrow().visible)


## La cible tuée laisse sa place vide : la flèche ne s'y attarde plus (T15). Le bond de l'attaquant, le
## coup et la mort à l'écran ont montré l'attaque ; la flèche traverserait les animations suivantes.
func test_after_a_kill_the_arrow_does_not_linger_on_the_empty_place() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var frog: CardInstance = fighters[1]
	frog.damage = screen.game.max_hp_of(frog) - 1
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], frog))
	assert_null(screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0).card)
	assert_false(screen.attack_arrow().visible)


## Une nouvelle partie efface la flèche de la précédente.
func test_a_new_match_clears_the_arrow() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	screen.start_new_match(SEED)
	assert_false(screen.attack_arrow().visible)


## Critère T08a : un match complet se joue de bout en bout par l'écran, jusqu'à la victoire d'une
## allégeance. Chaque action se joue comme à la souris : en cliquant ses éléments, ou dans la liste
## des choix.
func test_whole_matches_are_played_through_the_screen() -> void:
	for seed_value: int in PLAYED_SEEDS:
		screen.start_new_match(seed_value)
		# T20 : la dernière partie se joue le journal ouvert ; la fin du match le referme.
		if seed_value == PLAYED_SEEDS[-1]:
			screen.toggle_log()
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
		assert_false(screen.is_log_open(), "la fenêtre de fin prend l'écran, le journal se referme")
		assert_eq(screen.end_title_text(), MatchScreen.VICTORY_TITLE, "à deux, le gagnant est devant l'écran")
		var winner: int = screen.game.state.winner_index
		assert_eq(screen.end_text(), VICTORY_TEXTS[winner], "graine %d" % seed_value)
		assert_has(screen.match_log.lines, VICTORY_TEXTS[winner])
		assert_eq(screen.sound_player().current_music(), SoundTable.Sound.VICTORY, "le jingle du gagnant")
	for result: ActionResult in performed:
		assert_true(result.ok, result.reason)


## Critère T28 : à deux joueurs, la fenêtre de fin et le journal disent la même phrase, avec l'article :
## « Victoire du Peuple des Prédateurs Aériens ! » (plus « Victoire de Peuple… »).
func test_two_players_read_the_victory_of_the_winning_people() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var frog: CardInstance = fighters[1]
	frog.damage = screen.game.max_hp_of(frog) - 1
	var objective: Objective = screen.game.objective_of(BIRDS)
	objective.counter = objective.threshold - 1
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], frog))
	assert_true(screen.game.state.is_over())
	assert_eq(screen.game.state.winner_index, BIRDS)
	assert_true(screen.is_end_panel_open())
	assert_eq(screen.end_title_text(), MatchScreen.VICTORY_TITLE)
	assert_eq(screen.end_text(), "Victoire du Peuple des Prédateurs Aériens !")
	assert_eq(screen.match_log.lines[-1], screen.end_text(), "la même phrase dans le journal")


# --- Menu et clavier (T14) ----------------------------------------------------------------------------


## Échap, quand il n'y a rien à annuler, ouvre le menu ; Échap le referme.
func test_escape_opens_the_menu_when_there_is_nothing_to_cancel() -> void:
	assert_false(screen.is_menu_open())
	screen._input(_escape())
	assert_true(screen.is_menu_open())
	screen._input(_escape())
	assert_false(screen.is_menu_open())


## Échap annule d'abord la sélection en cours, sans ouvrir le menu.
func test_escape_cancels_the_selection_before_opening_the_menu() -> void:
	var birds: PlayerState = screen.game.state.players[BIRDS]
	birds.resources = 10
	birds.hand.append(CardInstance.new(_card("res://data/deck_birds.csv", "faucon_pelerin")))
	screen.click_key(ActionKeys.PASS_BUTTON)
	var falcon: CardView = screen.hand_views(BIRDS)[-1]
	screen.click_key(falcon.key)
	assert_eq_deep(screen.picker.selected, [falcon.key])
	screen._input(_escape())
	assert_true(screen.picker.selected.is_empty())
	assert_false(screen.is_menu_open())


## Le bouton « Menu » de l'en-tête ouvre le même menu, qui couvre tout l'écran.
func test_the_menu_button_opens_the_menu() -> void:
	screen.header().menu_button().pressed.emit()
	assert_true(screen.is_menu_open())


## L'en-tête dit le scénario, puis le terrain et la graine (T20 : deux lignes, comme sur la maquette ;
## l'adversaire se lit déjà dans le bandeau de phase et sur ses cartes).
func test_the_header_names_the_match() -> void:
	var header: String = screen.header().text()
	assert_eq(header, "L'invasion du Grand-Étang\nMarécage · graine %d" % SEED)


func _escape() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	return key


## Le Bubos, Grand-Duc Stratège fait regarder les 3 cartes du dessus du deck : une fenêtre les montre, le
## joueur les numérote dans l'ordre où il les piochera, puis confirme.
func test_the_player_orders_the_cards_put_back_on_the_deck_in_a_window() -> void:
	_birds_look_at_their_deck()
	var panel: DeckOrderPanel = screen.deck_order_panel()
	assert_true(panel.visible)
	assert_string_contains(screen.instruction_text(), "choisissez leur ordre dans la fenêtre")
	var views: Array[BigCardView] = panel.card_views()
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


## Les oiseaux, au premier tour, mettent le Bubos, Grand-Duc Stratège en ligne de front et l'activent : ils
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


## Les oiseaux en phase de combat, une Buse Chasseresse au front 1 ; en face, deux Grenouilles
## sentinelles, au front 1 et à `other_place` (le front 2 par défaut), et les Batraciens n'ont rien en
## main. Renvoie la Buse et les deux Grenouilles.
func _birds_in_combat_against_two_frogs(other_place: BoardPlace = null) -> Array[CardInstance]:
	var place: BoardPlace = other_place if other_place != null else BoardPlace.new(Board.Line.FRONT, 1)
	var game: Match = screen.game
	var bird := CardInstance.new(_card("res://data/deck_birds.csv", "buse_chasseresse"))
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var frog := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	batrachians.board.place(frog, Board.Line.FRONT, 0)
	var other := CardInstance.new(_card("res://data/deck_batrachians.csv", "grenouille_sentinelle"))
	batrachians.board.place(other, place.line, place.slot)
	batrachians.hand.clear()
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	assert_eq(game.awaited_player(), BIRDS)
	return [bird, frog, other]


## L'action de ce type que l'écran propose, avec cette carte (si elle n'est pas nulle) et cette cible.
func _action_of(kind: MatchAction.Kind, card: CardInstance, target: CardInstance) -> MatchAction:
	for action: MatchAction in screen.picker.actions:
		if action.kind == kind and (card == null or action.card == card) and action.target == target:
			return action
	return null


## Repli dans le Grand-Étang, tel que l'écran le propose, sur cette créature vers cette place.
func _retreat_action(retreat: CardInstance, creature: CardInstance, place: BoardPlace) -> MatchAction:
	for action: MatchAction in screen.picker.actions:
		var targets: EffectTargets = action.targets
		if action.card != retreat or targets == null or targets.creature != creature or targets.places.size() != 1:
			continue
		if targets.places[0].equals(place):
			return action
	return null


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
