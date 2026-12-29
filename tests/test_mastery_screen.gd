extends GutTest
## Œil vif à l'écran (T48) : la fenêtre des cartes regardées, la consigne et le journal disent « une
## dessus, l'autre dessous ». L'écran d'équipement, où l'on choisit une maîtrise, est celui de T50. Les
## animations durent zéro.

const PLAYER: int = 0
const SEED: int = 42
const MAX_STEPS: int = 3000

var screen: MatchScreen


func after_each() -> void:
	ImageLibrary.show_peoples()


## Le lettré, devant, regarde deux cartes : la fenêtre les montre à numéroter, sans « Mettre dessous » ;
## la 1 reste sur le dessus, l'autre va sous le deck, et le journal le dit.
func test_sharp_eye_keeps_one_card_on_top_and_puts_the_other_under_the_deck() -> void:
	var looked: Array[CardInstance] = _scholar_looks(true)
	var panel: DeckOrderPanel = screen.deck_order_panel()
	assert_true(panel.visible)
	assert_eq(panel.title_label.text, DeckOrderPanel.KEEP_ONE_TITLE)
	assert_false(panel.is_put_under_offered(), "pas les deux dessous")
	assert_eq(panel.card_views().size(), 2)
	assert_eq(panel.card_views()[0].card, looked[0])
	assert_eq(panel.card_views()[1].card, looked[1])
	assert_false(panel.is_confirm_enabled(), "rien n'est encore numéroté")
	assert_string_contains(screen.instruction_text(), "une dessus, l'autre dessous")
	panel.toggle(looked[1])
	panel.toggle(looked[0])
	assert_eq(panel.card_views()[1].badge(), "1")
	assert_true(panel.is_confirm_enabled())
	panel.confirm_button().pressed.emit()
	var deck: Array[CardInstance] = screen.game.state.players[PLAYER].deck
	assert_eq(deck[-1], looked[1], "la 1 sur le dessus")
	assert_eq(deck[0], looked[0], "l'autre sous le deck")
	assert_false(panel.visible)
	assert_false(screen.is_animating(), "l'événement est passé par la file")
	assert_string_contains(screen.log_text(), "Peuple du Grand-Étang regarde les 2 cartes du dessus de son deck.")
	assert_string_contains(
		screen.log_text(), "Peuple du Grand-Étang en remet une sur le dessus, et met l'autre sous son deck."
	)


## Sans Œil vif, la fenêtre du lettré ne change pas : une carte, « Laisser dessus » ou « Mettre dessous ».
func test_without_sharp_eye_the_scholar_window_does_not_change() -> void:
	_scholar_looks(false)
	var panel: DeckOrderPanel = screen.deck_order_panel()
	assert_eq(panel.title_label.text, DeckOrderPanel.UNDER_TITLE)
	assert_true(panel.is_put_under_offered())
	assert_eq(panel.card_views().size(), 1)


## L'attaque des bandits, lancée contre l'IA, les mains vides ; le lettré passe devant et produit son
## effet, avec ou sans Œil vif. Renvoie les deux cartes du dessus de son deck, celle du dessus d'abord.
func _scholar_looks(with_sharp_eye: bool) -> Array[CardInstance]:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.log_directory = ""
	screen.settings_path = ""
	screen.animation_time_scale = 0.0
	screen.opens_on_title = false
	screen.scenario_id = MatchFactory.ATTACK_SCENARIO
	screen.quit_game = func() -> void: pass
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	screen.launch_combat()
	for side: PlayerState in screen.game.state.players:
		side.hand.clear()
	_let_ai_play()
	var player: PlayerState = screen.game.state.players[PLAYER]
	if with_sharp_eye:
		var masteries := MasteryLoader.new().load_file(MatchFactory.MASTERIES_PATH)
		player.back_commander.data.set_mastery(MasteryLoader.find(masteries, "oeil_vif"))
	player.swap_commanders()
	screen.call("_refresh")
	var looked: Array[CardInstance] = [player.deck[-1], player.deck[-2]]
	for action: MatchAction in screen.picker.actions:
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER and action.commander_line == Board.Line.FRONT:
			screen.perform(action)
			_let_ai_play()
			break
	assert_eq(screen.game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	return looked


func _let_ai_play() -> void:
	for _step: int in MAX_STEPS:
		if not screen.is_ai_thinking():
			return
		screen.finish_ai_thinking()
