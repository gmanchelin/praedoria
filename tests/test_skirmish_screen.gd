extends GutTest
## L'escarmouche à l'écran (T44 ; GDD, Escarmouche : les bandits). Critères :
## - les trois matchs se lancent depuis l'écran titre, et « Nouvelle partie » relance le même ;
## - en embuscade, rien ne permet d'échanger les commandants avant le combat ;
## - l'or affiché suit le GDD : une victoire avec 2 Butins donne +30, une défaite −25.
## Et le périmètre : une option de la ligne de commande lance un scénario ; l'avant-combat dit les deux
## objectifs et « Aucun commandant. » ; les compteurs Déroute et Butin et leur détail ; pas de commandants
## ni de bouton Échanger du côté des bandits ; le coût en ressources des effets des héros ; le lettré peut
## mettre sa carte dessous ; les gains de Butin et de Déroute passent par la file d'animations.
##
## La marque du voleur a son fichier : test_thief_mark.gd. Les animations durent zéro.

const PLAYER: int = 0
const BANDITS: int = 1
const SEED: int = 42
const BANDIT_DECK: String = "res://data/deck_bandits.csv"
const PLAYER_DECK: String = "res://data/deck_batrachians.csv"
const RAT: String = "rat_chapardeur"
const FROG: String = "grenouille_sentinelle"
const SCENARIO_NAMES: Array[String] = [
	"L'invasion du Grand-Étang", "L'embuscade des bandits", "L'attaque des bandits",
]
const MAX_STEPS: int = 3000

var screen: MatchScreen


func after_each() -> void:
	ImageLibrary.show_peoples()


# --- L'écran titre et la ligne de commande ------------------------------------------------------------


## « Nouvelle partie » ouvre le choix du combat, à la place de la fenêtre du titre : un bouton par match,
## du nom de son scénario dans data/scenarios.csv, puis Retour ; le clavier est sur le premier.
func test_new_match_offers_the_three_matches() -> void:
	screen = _new_screen(true)
	var title: TitleScreen = screen.title_screen()
	assert_false(title.is_scenario_choice_open())
	title.buttons()[0].pressed.emit()
	assert_true(title.is_scenario_choice_open())
	assert_true(screen.is_title_open(), "toujours sur l'écran titre")
	assert_null(screen.game)
	var texts: Array[String] = []
	for button: Button in title.scenario_buttons():
		texts.append(button.text)
	assert_eq(texts, SCENARIO_NAMES)
	assert_true(title.scenario_buttons()[0].has_focus(), "Entrée lance le premier combat")
	for button: Button in title.buttons():
		assert_false(button.is_visible_in_tree(), "%s caché sous le choix" % button.text)
	await wait_physics_frames(2)
	var panel: ModalPanel = title.scenario_panel()
	assert_eq(Rect2i(panel.box_rect()), ScreenLayout.TITLE_WINDOW, "à la place de la fenêtre du titre")
	for button: Button in title.scenario_buttons():
		assert_true(panel.box_rect().encloses(button.get_global_rect()), button.text)
		assert_lte(PixelTheme.text_width(button.text), float(ScreenLayout.TITLE_BUTTON_SIZE.x - 8), button.text)
	assert_true(panel.box_rect().encloses(title.scenario_back_button().get_global_rect()), "Retour")


## Critère : chacun des trois matchs se lance depuis l'écran titre, contre l'IA, par son avant-combat.
func test_each_match_is_launched_from_the_title() -> void:
	for index: int in MatchScreen.PLAYABLE_SCENARIOS.size():
		screen = _new_screen(true)
		var title: TitleScreen = screen.title_screen()
		title.buttons()[0].pressed.emit()
		title.scenario_buttons()[index].pressed.emit()
		var scenario: String = MatchScreen.PLAYABLE_SCENARIOS[index]
		assert_eq(screen.scenario_id, scenario)
		assert_false(screen.is_title_open(), scenario)
		assert_true(screen.pre_combat_screen().visible, scenario)
		assert_string_starts_with(screen.pre_combat_screen().title_text(), SCENARIO_NAMES[index])
		assert_not_null(screen.ai, "contre l'IA")
		screen.pre_combat_screen().launch()
		assert_not_null(screen.game, scenario)
		assert_string_starts_with(screen.header().text(), SCENARIO_NAMES[index])


## Critère : « Nouvelle partie » relance le même match (le bouton du menu ; celui de la fenêtre de fin
## appelle la même fonction).
func test_new_match_relaunches_the_same_scenario() -> void:
	screen = _new_screen(true)
	screen.title_screen().buttons()[0].pressed.emit()
	screen.title_screen().choose_scenario(MatchFactory.AMBUSH_SCENARIO)
	screen.pre_combat_screen().launch()
	for text: String in ["Nouvelle partie", "Nouvelle partie"]:
		screen.open_menu()
		_button(text).pressed.emit()
		assert_eq(screen.scenario_id, MatchFactory.AMBUSH_SCENARIO)
		assert_true(screen.pre_combat_screen().visible, "l'avant-combat de la même escarmouche")
		assert_string_starts_with(screen.pre_combat_screen().title_text(), "L'embuscade des bandits")
		screen.pre_combat_screen().launch()
		assert_eq(screen.game.terrain_id(), "route")


## La fenêtre de fin d'une escarmouche : son bouton « Nouvelle partie » relance la même.
func test_new_match_from_the_end_window_relaunches_the_same_scenario() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	screen.game.objective_of(PLAYER).counter = 4
	_kill_a_bandit()
	assert_true(screen.is_end_panel_open())
	_button("Nouvelle partie").pressed.emit()
	assert_eq(screen.scenario_id, MatchFactory.ATTACK_SCENARIO)
	assert_true(screen.pre_combat_screen().visible, "l'avant-combat de la même escarmouche")
	assert_string_starts_with(screen.pre_combat_screen().title_text(), "L'attaque des bandits")


## Lancé par la ligne de commande, le scénario est aussi celui que l'écran titre propose d'abord.
func test_the_title_remembers_the_scenario_of_the_command_line() -> void:
	screen = _launched(MatchFactory.AMBUSH_SCENARIO)
	screen.open_title()
	screen.title_screen().buttons()[0].pressed.emit()
	assert_true(screen.title_screen().scenario_buttons()[1].has_focus(), "l'embuscade")


## Revenu à l'écran titre, le choix du combat pose le clavier sur le dernier combat joué ; Retour et Échap
## ramènent à la fenêtre du titre.
func test_the_choice_remembers_the_last_match_and_closes() -> void:
	screen = _new_screen(true)
	var title: TitleScreen = screen.title_screen()
	title.buttons()[0].pressed.emit()
	title.scenario_buttons()[2].pressed.emit()
	screen.open_title()
	assert_false(title.is_scenario_choice_open(), "l'écran titre rouvre sur sa fenêtre")
	title.buttons()[0].pressed.emit()
	assert_true(title.scenario_buttons()[2].has_focus(), "le dernier combat choisi")
	title.scenario_back_button().pressed.emit()
	assert_false(title.is_scenario_choice_open())
	assert_true(title.buttons()[0].has_focus(), "le clavier revient sur Nouvelle partie")
	title.buttons()[0].pressed.emit()
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	screen._input(escape)
	assert_false(title.is_scenario_choice_open(), "Échap referme le choix")
	assert_false(screen.is_menu_open())
	title.buttons()[2].pressed.emit()
	title.buttons()[0].pressed.emit()
	assert_false(title.is_settings_open(), "une seule fenêtre à la fois")


## « À deux joueurs » reste le match du POC, même après une escarmouche.
func test_two_players_still_play_the_poc_match() -> void:
	screen = _new_screen(true)
	screen.title_screen().buttons()[0].pressed.emit()
	screen.title_screen().choose_scenario(MatchFactory.ATTACK_SCENARIO)
	screen.open_title()
	screen.title_screen().buttons()[1].pressed.emit()
	assert_eq(screen.scenario_id, MatchFactory.POC_SCENARIO)
	assert_eq(screen.game.terrain_id(), CardIds.SWAMP_TERRAIN)


## Une option de la ligne de commande lance directement un scénario : son id entier, ou son début. Elle
## saute l'écran titre.
func test_the_command_line_launches_a_scenario() -> void:
	assert_eq(MatchScreen.SCENARIO_ARGUMENT, "--scenario=")
	var cases: Dictionary[String, String] = {
		"--scenario=embuscade_des_bandits": MatchFactory.AMBUSH_SCENARIO,
		"--scenario=embuscade": MatchFactory.AMBUSH_SCENARIO,
		"--scenario=attaque": MatchFactory.ATTACK_SCENARIO,
		"--scenario=invasion": MatchFactory.POC_SCENARIO,
		"--scenario=inconnu": "inconnu",
	}
	for argument: String in cases:
		assert_eq(MatchScreen.scenario_from_arguments(PackedStringArray(["--seed=3", argument])), cases[argument], argument)
		assert_false(MatchScreen.launches_on_title(true, PackedStringArray([argument])), argument)
	assert_eq(MatchScreen.scenario_from_arguments(PackedStringArray(["--seed=3"])), "", "sans l'option")
	assert_eq(MatchScreen.scenario_from_arguments(PackedStringArray(["--scenario="])), "", "une option vide")


## Un scénario qui n'existe pas : l'écran le dit, sans planter.
func test_an_unknown_scenario_is_explained() -> void:
	screen = _new_screen(false, "inconnu")
	assert_null(screen.game)
	assert_string_contains(screen.instruction_text(), "pas de scénario « inconnu »")


# --- L'avant-combat -----------------------------------------------------------------------------------


## L'avant-combat d'une embuscade : la prédiction de l'Oracle, la condition du joueur, « Aucun
## commandant. » du côté des bandits, les deux héros du joueur, et qui joue en premier.
func test_the_pre_combat_of_an_ambush_shows_both_objectives_and_no_bandit_commander() -> void:
	screen = _new_screen(false, MatchFactory.AMBUSH_SCENARIO)
	var pre_combat: PreCombatScreen = screen.pre_combat_screen()
	assert_true(pre_combat.visible)
	assert_eq(pre_combat.title_text(), "L'embuscade des bandits — Route")
	assert_eq(pre_combat.objective_heading(), "Votre condition de victoire : Mettre en fuite")
	assert_string_starts_with(pre_combat.objective_text(), "+1 compteur Déroute par créature adverse non-jeton détruite")
	assert_eq(pre_combat.oracle_text(), "« Ils n’en veulent qu’à nos bourses. Un bandit laissé au repos sur leur ligne de front nous volera à chaque tour ; au 5e Butin, ils s’enfuiront. »")
	assert_true(pre_combat.is_oracle_text_italic(), "la prédiction de l'Oracle")
	assert_eq(pre_combat.first_player_text(), "Les Bandits jouent en premier.")
	assert_eq(pre_combat.opponent_heading(), "Commandants adverses : Bandits")
	assert_eq(pre_combat.opponent_commander_texts().size(), 0)
	assert_eq(pre_combat.no_commander_texts(), ["", "Aucun commandant."] as Array[String])
	var heroes: Array[String] = pre_combat.own_commander_texts()
	assert_eq(heroes.size(), 2)
	assert_string_starts_with(heroes[0], "Le guerrier\nLigne de front, Épée de bois : Engager, 1 ressource : ")
	assert_string_starts_with(heroes[1], "Le lettré\nLigne de front, Longue-vue : Engager : regardez la carte du dessus")


## Critère : en embuscade, rien ne permet d'échanger les commandants avant le combat : pas de bouton, une
## phrase le dit, et l'échange demandé quand même ne change rien.
func test_nothing_swaps_the_commanders_before_an_ambush() -> void:
	screen = _new_screen(false, MatchFactory.AMBUSH_SCENARIO)
	var pre_combat: PreCombatScreen = screen.pre_combat_screen()
	assert_false(pre_combat.is_swap_offered())
	assert_eq(pre_combat.no_swap_text(), PreCombatScreen.NO_SWAP_TEXT)
	for found: Node in pre_combat.find_children("*", "Button", true, false):
		var button: Button = found as Button
		if button.is_visible_in_tree():
			assert_eq(button.text, "Lancer le combat", "le seul bouton de l'avant-combat")
	pre_combat.swap_commanders()
	assert_string_starts_with(pre_combat.own_commander_texts()[0], "Le guerrier\n", "rien n'a bougé")
	pre_combat.launch()
	assert_eq(screen.game.state.players[PLAYER].front_commander.data.id, "heros_guerrier")
	assert_eq(screen.game.state.active_player_index, BANDITS, "les bandits jouent en premier")


## L'attaque du joueur : il joue en premier, et peut échanger ses héros avant le combat.
func test_the_player_swaps_his_heroes_before_his_own_attack() -> void:
	screen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
	var pre_combat: PreCombatScreen = screen.pre_combat_screen()
	assert_true(pre_combat.is_swap_offered())
	assert_eq(pre_combat.no_swap_text(), "")
	assert_eq(pre_combat.first_player_text(), "Vous jouez en premier.")
	pre_combat.swap_commanders()
	pre_combat.launch()
	assert_eq(screen.game.state.players[PLAYER].front_commander.data.id, "heros_lettre")
	assert_eq(screen.game.state.active_player_index, PLAYER)


## Le match du POC garde son avant-combat : la prédiction de l'Oracle, le bouton d'échange, pas de phrase.
func test_the_poc_pre_combat_is_unchanged() -> void:
	screen = _new_screen(false)
	var pre_combat: PreCombatScreen = screen.pre_combat_screen()
	assert_true(pre_combat.is_oracle_text_italic())
	assert_true(pre_combat.is_swap_offered())
	assert_eq(pre_combat.no_swap_text(), "")
	assert_eq(pre_combat.no_commander_texts(), ["", ""] as Array[String])


# --- Le plateau d'une escarmouche ---------------------------------------------------------------------


## Le décor de la Route, les cadres neutres des bandits (ils n'ont pas encore d'images) et ceux des
## Batraciens du joueur ; pas d'ambiance de marécage.
func test_a_skirmish_is_on_the_road_with_neutral_frames_for_the_bandits() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	assert_eq(ImageLibrary.people_of_player(PLAYER), ImageLibrary.BATRACHIANS)
	assert_eq(ImageLibrary.people_of_player(BANDITS), ImageLibrary.NEUTRAL)
	var rat: CardInstance = _put(BANDITS, RAT, Board.Line.FRONT, 0)
	_refresh()
	assert_eq(screen.slot_view(BANDITS, Board.Line.FRONT, 0).face().people, ImageLibrary.NEUTRAL)
	assert_eq(screen.slot_view(BANDITS, Board.Line.FRONT, 0).card, rat)
	assert_same(ImageLibrary.backdrop("route"), ImageLibrary.backdrop("route"))
	assert_eq(ImageLibrary.backdrop("route").get_size(), Vector2(ScreenLayout.BACKDROP_SIZE))
	assert_eq(screen.terrain_ambience().fireflies().size(), 0, "ni lucioles")
	assert_eq(screen.terrain_ambience().mist_sheets().size(), 0, "ni brume sur la Route")
	assert_eq(screen.header().text(), "L'attaque des bandits\nRoute · graine %d" % SEED)


## Un écran qui quitte l'arbre rend les cadres du POC aux écrans suivants.
func test_the_frames_of_the_poc_come_back_after_a_skirmish() -> void:
	screen = _launched(MatchFactory.AMBUSH_SCENARIO)
	assert_eq(ImageLibrary.people_of_player(BANDITS), ImageLibrary.NEUTRAL)
	screen.start_scenario(MatchFactory.POC_SCENARIO, SEED)
	assert_eq(ImageLibrary.people_of_player(BANDITS), ImageLibrary.BIRDS, "le match du POC")
	screen.start_scenario(MatchFactory.AMBUSH_SCENARIO, SEED)
	remove_child(screen)
	assert_eq(ImageLibrary.people_of_player(BANDITS), ImageLibrary.BIRDS, "l'écran parti")
	add_child(screen)


## Pas de commandants ni de bouton Échanger du côté des bandits ; le joueur garde les siens.
func test_the_bandits_have_no_commander_slot_and_no_swap_button() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	var bandit_half: BoardHalf = screen.board_half(BANDITS)
	var player_half: BoardHalf = screen.board_half(PLAYER)
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		assert_false(bandit_half.commander_view(line).visible, "pas d'emplacement de commandant")
		assert_eq(bandit_half.commander_view(line).key, "")
		assert_true(player_half.commander_view(line).visible)
		assert_eq(player_half.commander_view(line).mode, CardView.Mode.COMMANDER)
	assert_false(bandit_half.is_swap_shown())
	# Pendant la phase de combat du joueur, le bouton est le sien ; jamais celui des bandits.
	_player_plays(MatchAction.Kind.END_PHASE)
	assert_eq(screen.game.state.phase, MatchState.Phase.COMBAT)
	assert_true(player_half.is_swap_shown())
	assert_false(bandit_half.is_swap_shown())
	# Le match du POC les montre de nouveau pour les deux camps.
	screen.start_scenario(MatchFactory.POC_SCENARIO, SEED)
	screen.launch_combat()
	assert_true(screen.board_half(BANDITS).commander_view(Board.Line.FRONT).visible, "les Oiseaux ont les leurs")


## Les compteurs Déroute et Butin, cinq icônes chacun, et leur détail au survol comme au toucher.
func test_the_rout_and_loot_counters_and_their_details() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	var rout: PlayerCounters = screen.counters(PLAYER)
	var loot: PlayerCounters = screen.counters(BANDITS)
	assert_eq(rout.counter_image, "deroute")
	assert_eq(loot.counter_image, "butin")
	assert_eq(rout.threshold, 5)
	assert_eq(loot.threshold, 5)
	assert_eq(rout.resources, 3, "3 ressources au premier tour d'une escarmouche")
	screen.game.objective_of(BANDITS).counter = 2
	_refresh()
	assert_eq(loot.counter, 2)
	for counter_name: String in ["deroute", "butin"]:
		for lit: bool in [true, false]:
			assert_eq(ImageLibrary.counter(counter_name, lit).get_size(), Vector2(ScreenLayout.COUNTER_SIZE), counter_name)
	screen.hover(loot)
	var details: String = CardText.plain(screen.details_text())
	assert_string_contains(details, "Bandits")
	assert_string_contains(details, "Butin : 2 / 5 · Détrousser")
	assert_string_contains(details, "À la fin de votre phase de combat, si vous contrôlez sur votre ligne de front")
	screen.hover(rout)
	details = CardText.plain(screen.details_text())
	assert_string_contains(details, "Déroute : 0 / 5 · Mettre en fuite")
	# Au toucher (T30) : le geste du doigt donne le même détail.
	screen.hover(null)
	loot._touch.tapped.emit(Vector2.ZERO)
	assert_string_contains(CardText.plain(screen.details_text()), "Butin : 2 / 5")


## Le coût en ressources des effets des héros : dans la case du coût de leur mini-carte et de leur carte
## zoomée, pour l'effet de la ligne où ils se tiennent, dans leur texte et dans le nom de l'action.
func test_the_resource_cost_of_the_heroes_is_visible() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	var half: BoardHalf = screen.board_half(PLAYER)
	var warrior: CardView = half.commander_view(Board.Line.FRONT)
	var scholar: CardView = half.commander_view(Board.Line.BACK)
	assert_eq(warrior.commander.data.id, "heros_guerrier")
	assert_eq(warrior.commander_cost(), 1, "le guerrier, devant : 1 ressource")
	assert_eq(scholar.commander_cost(), 1, "le lettré, derrière : 1 ressource")
	assert_string_contains(warrior.full_text(), "Ligne de front : Engager, 1 ressource : ")
	_put(PLAYER, FROG, Board.Line.FRONT, 0)
	_refresh()
	screen.hover(warrior)
	var zoom: BigCardView = screen.side_panel().zoom()
	assert_eq(zoom.commander_cost(), 1)
	assert_true(Rect2i(zoom.art_rect()).encloses(zoom.commander_cost_rect()), "dans le coin de l'illustration")
	var labels: Array[String] = []
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER:
			labels.append(ActionLabels.of(action, screen.game))
	assert_gt(labels.size(), 0, "le joueur peut activer un héros")
	for label: String in labels:
		assert_string_contains(label, "1 ressource)")
	# Échangés, le lettré passe devant : son effet de front est gratuit, sa carte n'a pas de coût.
	screen.game.state.players[PLAYER].swap_commanders()
	_refresh()
	assert_eq(half.commander_view(Board.Line.FRONT).commander.data.id, "heros_lettre")
	assert_eq(half.commander_view(Board.Line.FRONT).commander_cost(), 0)
	assert_eq(half.commander_view(Board.Line.BACK).commander_cost(), 1, "le guerrier, derrière")
	# Les commandants du POC ne coûtent rien.
	screen.start_scenario(MatchFactory.POC_SCENARIO, SEED)
	screen.launch_combat()
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		assert_eq(screen.board_half(PLAYER).commander_view(line).commander_cost(), 0)
		assert_eq(screen.board_half(BANDITS).commander_view(line).commander_cost(), 0)


# --- Le lettré ------------------------------------------------------------------------------------------


## Le lettré, devant, regarde la carte du dessus : la fenêtre la montre avec « Laisser dessus » et
## « Mettre dessous », sans rien à numéroter. « Mettre dessous » la met sous le deck ; le journal le dit.
func test_the_scholar_puts_the_top_card_under_the_deck() -> void:
	var top: CardInstance = _scholar_looks()
	var panel: DeckOrderPanel = screen.deck_order_panel()
	assert_true(panel.visible)
	assert_true(panel.is_put_under_offered())
	assert_eq(panel.title_label.text, DeckOrderPanel.UNDER_TITLE)
	assert_eq(panel.confirm_button().text, "Laisser dessus")
	assert_true(panel.is_confirm_enabled(), "une seule carte : rien à numéroter")
	assert_eq(panel.put_under_button().text, "Mettre dessous")
	assert_true(panel.put_under_button().is_visible_in_tree())
	assert_eq(panel.card_views().size(), 1)
	assert_eq(panel.card_views()[0].card, top)
	assert_eq(panel.card_views()[0].badge(), "", "pas de numéro")
	assert_string_contains(screen.instruction_text(), "dessus ou dessous")
	panel.put_under_button().pressed.emit()
	var deck: Array[CardInstance] = screen.game.state.players[PLAYER].deck
	assert_eq(deck[0], top, "sous le deck")
	assert_ne(deck[-1], top)
	assert_false(panel.visible)
	assert_false(screen.is_animating(), "l'événement est passé par la file")
	assert_string_contains(screen.log_text(), "Peuple du Grand-Étang regarde la carte du dessus de son deck.")
	assert_string_contains(screen.log_text(), "Peuple du Grand-Étang la met sous son deck.")
	assert_false(screen.log_text().contains("les 1 cartes"))


## « Laisser dessus » la remet telle quelle.
func test_the_scholar_leaves_the_top_card_on_the_deck() -> void:
	var top: CardInstance = _scholar_looks()
	screen.deck_order_panel().confirm_button().pressed.emit()
	assert_eq(screen.game.state.players[PLAYER].deck[-1], top, "toujours sur le dessus")
	assert_false(screen.deck_order_panel().visible)
	assert_string_contains(screen.log_text(), "Peuple du Grand-Étang la laisse sur le dessus.")


## La fenêtre du Grand-Duc (trois cartes à ordonner) ne propose pas « Mettre dessous ».
func test_the_grand_duke_window_has_no_put_under_button() -> void:
	var fixture := MatchFixture.new()
	var cards: Array[CardInstance] = []
	for id: String in ["buse_chasseresse", "crecerelle_eclaireuse", "aigle_royal"]:
		cards.append(CardInstance.new(fixture.card(id)))
	var panel := DeckOrderPanel.new(CardGlossary.new())
	add_child_autofree(panel)
	panel.show_cards(fixture.game, cards, MatchFixture.FIRST_PLAYER)
	assert_false(panel.is_put_under_offered())
	assert_eq(panel.title_label.text, DeckOrderPanel.TITLE)
	assert_eq(panel.confirm_button().text, DeckOrderPanel.CONFIRM_TEXT)
	assert_false(panel.is_confirm_enabled())


# --- Les compteurs dans la file d'animations ------------------------------------------------------------


## Un gain de Déroute passe par la file d'animations : la mort d'abord, puis le compteur, qui pulse avec
## le son des compteurs.
func test_a_rout_gain_goes_through_the_animation_queue() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	var moments: Array[StringName] = _record_moments()
	_kill_a_bandit()
	assert_eq(screen.game.objective_of(PLAYER).counter, 1)
	assert_eq(screen.counters(PLAYER).counter, 1, "l'écran a rattrapé le moteur")
	assert_has(moments, AnimationMoment.COUNTER_PULSE)
	assert_lt(moments.find(AnimationMoment.DEATH_START), moments.find(AnimationMoment.COUNTER_PULSE), "après la mort")
	assert_string_contains(screen.log_text(), "Peuple du Grand-Étang gagne un compteur Déroute : 1 sur 5.")


## Un gain de Butin aussi : à la fin de la phase de combat des bandits, avec un voleur au front.
func test_a_loot_gain_goes_through_the_animation_queue() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	var moments: Array[StringName] = _record_moments()
	_bandits_steal_once()
	assert_eq(screen.game.objective_of(BANDITS).counter, 1)
	assert_eq(screen.counters(BANDITS).counter, 1)
	assert_eq(moments.count(AnimationMoment.COUNTER_PULSE), 1)
	assert_string_contains(screen.log_text(), "Bandits gagne un compteur Butin : 1 sur 5.")
	assert_has(SoundTable.MOMENT_SOUNDS, AnimationMoment.COUNTER_PULSE, "un son existant")


# --- La fin du match : l'or -----------------------------------------------------------------------------


## Critère : une victoire avec 2 Butins volés donne +30 or.
func test_a_victory_with_two_loots_shows_plus_30_gold() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	screen.game.objective_of(BANDITS).counter = 2
	screen.game.objective_of(PLAYER).counter = 4
	_kill_a_bandit()
	assert_true(screen.game.state.is_over())
	assert_eq(screen.game.state.winner_index, PLAYER)
	assert_true(screen.is_end_panel_open())
	assert_eq(screen.end_title_text(), "Victoire")
	assert_eq(screen.end_text(), "Victoire du Peuple du Grand-Étang !")
	assert_eq(screen.end_gold_text(), "+30 or")
	assert_string_contains(screen.end_gold_detail_text(), "40 or pour la victoire, −5 par Butin volé : 2.")
	assert_string_contains(screen.end_gold_detail_text(), "sans être gardé")


## Sans aucun Butin volé : +40 or.
func test_a_victory_without_loot_shows_plus_40_gold() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	screen.game.objective_of(PLAYER).counter = 4
	_kill_a_bandit()
	assert_eq(screen.end_gold_text(), "+40 or")


## Critère : une défaite donne −25 or ; la fenêtre dit « Défaite » et « Victoire des Bandits ! ».
func test_a_defeat_shows_minus_25_gold() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	screen.game.objective_of(BANDITS).counter = 4
	_bandits_steal_once()
	assert_true(screen.game.state.is_over())
	assert_eq(screen.game.state.winner_index, BANDITS)
	assert_true(screen.is_end_panel_open())
	assert_eq(screen.end_title_text(), "Défaite")
	assert_eq(screen.end_text(), "Victoire des Bandits !")
	assert_eq(screen.end_gold_text(), "−25 or")
	assert_string_contains(screen.end_gold_detail_text(), "sans être gardé")
	assert_string_contains(screen.log_text(), "Victoire des Bandits !")


## La fenêtre de fin tient son or : ses textes et ses boutons sont dans son cadre.
func test_the_end_window_holds_its_gold() -> void:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	screen.game.objective_of(BANDITS).counter = 2
	screen.game.objective_of(PLAYER).counter = 4
	_kill_a_bandit()
	await wait_physics_frames(3)
	var box: Rect2 = screen.end_panel().box_rect()
	assert_true(Rect2(Vector2.ZERO, Vector2(ScreenLayout.SCREEN_SIZE)).encloses(box), "dans l'écran")
	for found: Node in screen.end_panel().find_children("*", "Control", true, false):
		var control: Control = found as Control
		if (control is Label or control is Button) and control.is_visible_in_tree():
			assert_true(box.encloses(control.get_global_rect()), control.name)


## Le match du POC n'affiche pas d'or.
func test_no_gold_at_the_end_of_the_poc_match() -> void:
	screen = _launched(MatchFactory.POC_SCENARIO)
	_drive_until_over()
	assert_true(screen.is_end_panel_open())
	assert_eq(screen.end_gold_text(), "", "le POC")
	assert_eq(screen.end_gold_detail_text(), "")


func test_the_victory_sentence_of_each_people() -> void:
	assert_eq(MatchLog.victory_text("Bandits"), "Victoire des Bandits !")
	assert_eq(MatchLog.victory_text("Peuple du Grand-Étang"), "Victoire du Peuple du Grand-Étang !")
	assert_eq(MatchLog.victory_text("Grand-Étang"), "Victoire de Grand-Étang !")


# --- Une escarmouche jouée en entier par l'écran -------------------------------------------------------


## Une embuscade et une attaque jouées en entier par l'écran, l'IA du jeu jouant aussi le joueur : à
## chaque fois que la file est vide, l'écran montre l'état du moteur ; la partie se termine sur sa fenêtre.
func test_whole_skirmishes_are_played_through_the_screen() -> void:
	for scenario: String in [MatchFactory.AMBUSH_SCENARIO, MatchFactory.ATTACK_SCENARIO]:
		screen = _launched(scenario)
		var human := AiPlayer.new(PLAYER)
		var steps: int = 0
		while not screen.game.state.is_over() and steps < MAX_STEPS:
			steps += 1
			if screen.is_ai_thinking():
				screen.finish_ai_thinking()
				continue
			_assert_screen_shows_the_engine(scenario)
			if screen.is_response_question_open():
				screen.answer_response()
			var action: MatchAction = human.choose_action(screen.game)
			assert_not_null(action, "%s : le joueur a une action" % scenario)
			if action == null:
				break
			screen.perform(action)
		assert_true(screen.game.state.is_over(), "%s : la partie se termine" % scenario)
		assert_false(screen.is_animating())
		assert_true(screen.is_end_panel_open(), scenario)
		if screen.game.state.outcome == MatchState.Outcome.VICTORY:
			assert_ne(screen.end_gold_text(), "", "%s : l'or de la fin" % scenario)


# --- Outils -------------------------------------------------------------------------------------------


func _new_screen(on_title: bool, scenario: String = MatchFactory.POC_SCENARIO) -> MatchScreen:
	var created: MatchScreen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	created.log_directory = ""
	created.settings_path = ""
	created.animation_time_scale = 0.0
	created.opens_on_title = on_title
	created.scenario_id = scenario
	created.quit_game = func() -> void: pass
	add_child_autofree(created)
	if not on_title:
		created.start_new_match(SEED)
	return created


## Un écran dont le combat de ce scénario est lancé, contre l'IA, les mains vides : rien ne répond aux
## actions des tests. Dans l'attaque du joueur, c'est à lui de jouer.
func _launched(scenario: String) -> MatchScreen:
	var created: MatchScreen = _new_screen(false, scenario)
	created.launch_combat()
	for side: PlayerState in created.game.state.players:
		side.hand.clear()
	screen = created
	_let_ai_play()
	_refresh()
	return created


func _refresh() -> void:
	screen.call("_refresh")


func _let_ai_play() -> void:
	for _step: int in MAX_STEPS:
		if not screen.is_ai_thinking():
			return
		screen.finish_ai_thinking()


func _put(player_index: int, id: String, line: Board.Line, slot: int) -> CardInstance:
	var path: String = BANDIT_DECK if player_index == BANDITS and screen.scenario_id != MatchFactory.POC_SCENARIO else PLAYER_DECK
	var card := CardInstance.new(_card(path, id))
	screen.game.state.players[player_index].board.place(card, line, slot)
	return card


## Le joueur joue la première action de ce genre que l'écran lui propose, puis l'IA joue.
func _player_plays(kind: MatchAction.Kind, card: CardInstance = null, target: CardInstance = null) -> void:
	_refresh()
	for action: MatchAction in screen.picker.actions:
		if action.kind == kind and (card == null or action.card == card) and (target == null or action.target == target):
			screen.perform(action)
			_let_ai_play()
			return
	fail_test("le joueur ne peut pas jouer %s" % MatchAction.Kind.keys()[kind])


## Le joueur tue un Rat des bandits, blessé, avec sa Grenouille : une Déroute.
func _kill_a_bandit() -> void:
	var rat: CardInstance = _put(BANDITS, RAT, Board.Line.FRONT, 0)
	rat.damage = rat.data.hp - 1
	var frog: CardInstance = _put(PLAYER, FROG, Board.Line.FRONT, 0)
	_player_plays(MatchAction.Kind.END_PHASE)
	assert_eq(screen.game.state.phase, MatchState.Phase.COMBAT)
	_player_plays(MatchAction.Kind.ATTACK, frog, rat)
	assert_false(screen.game.state.players[BANDITS].board.contains(rat), "le Rat est mort")


## Le joueur finit son tour sans créature ; les bandits, un Rat au front et rien à attaquer, finissent
## leur phase de combat : un Butin.
func _bandits_steal_once() -> void:
	_put(BANDITS, RAT, Board.Line.FRONT, 0)
	var before: int = screen.game.objective_of(BANDITS).counter
	for _step: int in 20:
		if screen.game.state.is_over() or screen.game.objective_of(BANDITS).counter > before:
			break
		_refresh()
		for side: PlayerState in screen.game.state.players:
			side.hand.clear()
		var kind: MatchAction.Kind = MatchAction.Kind.END_PHASE
		if screen.game.awaited_decision() != MatchState.Decision.PLAY:
			kind = MatchAction.Kind.PASS
		_player_plays(kind)
	_refresh()


## Les deux camps jouent par l'écran jusqu'à la fin du match (l'IA du jeu choisit aussi pour le joueur).
func _drive_until_over() -> void:
	var human := AiPlayer.new(PLAYER)
	for _step: int in MAX_STEPS:
		if screen.game.state.is_over():
			break
		if screen.is_ai_thinking():
			screen.finish_ai_thinking()
			continue
		if screen.is_response_question_open():
			screen.answer_response()
		screen.perform(human.choose_action(screen.game))
	_refresh()


## Le lettré passe devant et regarde la carte du dessus du deck du joueur ; renvoie cette carte.
func _scholar_looks() -> CardInstance:
	screen = _launched(MatchFactory.ATTACK_SCENARIO)
	var player: PlayerState = screen.game.state.players[PLAYER]
	player.swap_commanders()
	_refresh()
	var top: CardInstance = player.deck[-1]
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER and action.commander_line == Board.Line.FRONT:
			screen.perform(action)
			_let_ai_play()
			break
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	return top


## Les moments de la file d'animations, dans l'ordre, à partir de maintenant.
func _record_moments() -> Array[StringName]:
	var moments: Array[StringName] = []
	screen.animation_queue().moment_reached.connect(
		func(moment: AnimationMoment) -> void: moments.append(moment.name)
	)
	return moments


## La file vide, l'écran montre l'état du moteur : les entités de chaque emplacement, les compteurs
## d'objectif, les ressources et la taille des mains.
func _assert_screen_shows_the_engine(context: String) -> void:
	assert_false(screen.is_animating(), "%s : la file est vide" % context)
	for side: PlayerState in screen.game.state.players:
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				var shown: CardView = screen.slot_view(side.index, line, slot)
				var entity: CardInstance = side.board.entity_at(line, slot)
				if shown.card != entity:
					fail_test("%s : l'emplacement %d/%d/%d ne montre pas le moteur" % [context, side.index, line, slot])
				elif entity != null and shown.shows_thief_mark() != screen.game.will_steal(entity):
					fail_test("%s : la marque du voleur ne suit pas le moteur" % context)
		var counters: PlayerCounters = screen.counters(side.index)
		if counters.counter != screen.game.objective_of(side.index).counter or counters.resources != side.resources:
			fail_test("%s : les compteurs ne montrent pas le moteur" % context)
		if screen.hand_views(side.index).size() != side.hand.size():
			fail_test("%s : la main ne montre pas le moteur" % context)


func _button(text: String) -> Button:
	for found: Node in screen.find_children("*", "Button", true, false):
		var button: Button = found as Button
		if button.text == text and button.is_visible_in_tree():
			return button
	return null


static func _card(path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(path):
		if card.id == id:
			return card
	return null
