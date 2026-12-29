extends GutTest
## T30 : jouer au doigt (Android). Le doigt passe comme sur un téléphone : Godot imite la souris avec le
## premier doigt (son bouton gauche et ses déplacements, device InputEvent.DEVICE_ID_EMULATION), juste avant
## l'événement du doigt lui-même (InputEventScreenTouch, InputEventScreenDrag) ; le dernier test passe par
## Godot lui-même (Input.parse_input_event).
## - Un toucher sur une carte fait ce que fait un clic, quand le doigt se lève : son action et le verrou (T29).
## - Un appui long la verrouille sans rien jouer : on lit une carte adverse sans l'attaquer.
## - Un doigt qui glisse ne joue rien ; sur le texte du panneau, il le fait défiler de lignes entières.
## - Un toucher sur un nom souligné ouvre sa fenêtre, qui reste ouverte ; le doigt ne survole rien.
## - Les petits boutons de l'en-tête (16×16) se touchent dans une zone plus large, sans changer de dessin.
## - La souris ne change pas.

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
const BIRDS_DECK: String = "res://data/deck_birds.csv"
const BATRACHIANS_DECK: String = "res://data/deck_batrachians.csv"
## Un point du plateau hors de toute carte et du panneau de droite : la dalle entre deux emplacements.
const EMPTY_SPOT: Vector2 = Vector2(241, 60)
## Le calque de l'écran, au-dessus de celui de la fenêtre de GUT.
const MOUSE_LAYER: int = 128
## Le premier doigt.
const FINGER: int = 0
## Un appui long, avec de la marge pour une machine chargée.
const LONG_PRESS_WAIT: float = TouchSettings.LONG_PRESS_SECONDS + 0.25

var screen: MatchScreen
var glossary: CardGlossary
var performed: Array[ActionResult] = []
## Où est le doigt (son dernier point), pour la souris imitée.
var _finger_at: Vector2 = Vector2.ZERO


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
	# L'écran sur un calque au-dessus de la fenêtre de GUT : le doigt (push_input) va à ses cartes.
	var layer := CanvasLayer.new()
	layer.layer = MOUSE_LAYER
	add_child_autofree(layer)
	layer.add_child(screen)
	screen.start_new_match(SEED)
	glossary = screen.get("_glossary")
	performed.clear()
	screen.action_performed.connect(func(_action: MatchAction, result: ActionResult) -> void: performed.append(result))


func after_each() -> void:
	TouchGesture.finger_active = false


# --- Les cartes ----------------------------------------------------------------------------------------


## Un toucher sur une carte de la main la choisit, comme un clic, mais quand le doigt se lève : posé, il ne
## joue rien. Comme le clic qui choisit (T38), il ne la verrouille pas. Un toucher sur l'emplacement
## l'invoque.
func test_a_tap_acts_like_a_click_when_the_finger_lifts() -> void:
	var falcon_view: CardView = _birds_with_a_falcon_in_hand()
	var falcon: CardInstance = falcon_view.card
	var played: int = performed.size()
	_finger_down(_center_of(falcon_view))
	assert_true(screen.picker.selected.is_empty(), "le doigt posé ne choisit rien")
	assert_false(screen.is_locked(), "ni ne verrouille")
	_finger_up()
	assert_eq_deep(screen.picker.selected, [falcon_view.key])
	assert_false(screen.is_locked(), "choisir ne verrouille pas")
	assert_same(screen.side_panel().zoom().card, falcon)
	var slot: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 2)
	_tap(_center_of(slot))
	assert_eq(performed.size(), played + 1)
	assert_true(performed[-1].ok)
	assert_same(screen.game.state.players[BIRDS].board.entity_at(Board.Line.FRONT, 2), falcon, "invoqué")


## L'appui long sur une carte adverse la verrouille sans l'attaquer : l'attaquant choisi le reste. Un
## toucher, ensuite, attaque.
func test_a_long_press_on_an_enemy_card_locks_it_without_attacking() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var attacker: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	_tap(_center_of(attacker))
	assert_eq_deep(screen.picker.selected, [attacker.key])
	var target: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	var played: int = performed.size()
	_finger_down(_center_of(target))
	await wait_seconds(LONG_PRESS_WAIT)
	assert_true(screen.is_locked(), "verrouillée, le doigt encore posé")
	assert_same(screen.locked_view(), target)
	assert_same(screen.side_panel().zoom().card, fighters[1])
	assert_true(target.shows_lock())
	_finger_up()
	assert_eq(performed.size(), played, "aucune attaque")
	assert_eq(screen.picker.selected, [attacker.key], "l'attaquant reste choisi")
	assert_same(screen.locked_view(), target, "le verrou reste quand le doigt se lève")
	_tap(_center_of(target))
	assert_eq(performed.size(), played + 1, "un toucher attaque")
	assert_true(performed[-1].ok)
	assert_true(fighters[0].has_attacked, "la Buse a attaqué")


## Un appui long sur une carte de la main la verrouille sans la choisir.
func test_a_long_press_on_a_hand_card_does_not_choose_it() -> void:
	var falcon_view: CardView = _birds_with_a_falcon_in_hand()
	await _long_press(_center_of(falcon_view))
	assert_true(screen.picker.selected.is_empty())
	assert_same(screen.locked_view(), falcon_view)


## Un doigt qui glisse hors de la carte ne joue rien, ne verrouille rien, et ne fait pas d'appui long.
func test_a_finger_that_slides_does_nothing() -> void:
	var falcon_view: CardView = _birds_with_a_falcon_in_hand()
	var start: Vector2 = _center_of(falcon_view)
	var played: int = performed.size()
	_finger_down(start)
	_finger_move(start + Vector2(0, -TouchSettings.SLOP_PIXELS - 2.0))
	await wait_seconds(LONG_PRESS_WAIT)
	assert_false(screen.is_locked(), "pas d'appui long")
	_finger_up()
	assert_true(screen.picker.selected.is_empty(), "pas de toucher")
	assert_false(screen.is_locked())
	assert_eq(performed.size(), played)


## Un doigt qui tremble un peu, sans passer le seuil, touche quand même.
func test_a_trembling_finger_still_taps() -> void:
	var falcon_view: CardView = _birds_with_a_falcon_in_hand()
	var start: Vector2 = _center_of(falcon_view)
	_finger_down(start)
	_finger_move(start + Vector2(TouchSettings.SLOP_PIXELS - 2.0, 0))
	_finger_up()
	assert_eq_deep(screen.picker.selected, [falcon_view.key])


## Le doigt qui se pose enlève le verrou d'avant, comme un clic : toucher les compteurs montre leur détail.
func test_a_tap_on_the_counters_shows_their_details_after_a_lock() -> void:
	screen.refuse_token()
	_place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	_tap(_center_of(view))
	assert_true(screen.is_locked())
	var counters: PlayerCounters = screen.counters(BIRDS)
	_tap(counters.get_global_rect().get_center())
	assert_false(screen.is_locked())
	assert_eq(screen.side_panel().text_box().bbcode(), counters.details_text(), "le détail des compteurs")


## Dans la fenêtre du Grand-Duc, l'appui long verrouille une carte sans la numéroter ; le toucher la numérote,
## et enlève le verrou (T38).
func test_a_long_press_in_the_deck_order_window_does_not_number_the_card() -> void:
	_birds_look_at_their_deck()
	var views: Array[BigCardView] = screen.deck_order_panel().card_views()
	await _long_press(_center_of(views[1]))
	assert_eq(views[1].badge(), "", "pas de numéro")
	assert_same(screen.locked_view(), views[1])
	_tap(_center_of(views[0]))
	assert_eq(views[0].badge(), "1")
	assert_false(screen.is_locked())


## Dans la défausse, l'appui long verrouille une carte et la fenêtre reste ouverte ; le toucher la ferme,
## comme un clic.
func test_a_long_press_in_the_discard_keeps_it_open() -> void:
	var falcon := CardInstance.new(_card(BIRDS_DECK, "faucon_pelerin"))
	screen.game.state.players[BIRDS].discard.append(falcon)
	screen.open_discard(BIRDS)
	var view: CardView = screen.discard_panel().card_views()[0]
	await _long_press(_center_of(view))
	assert_true(screen.discard_panel().visible, "la fenêtre reste ouverte")
	assert_same(screen.locked_view(), view)
	assert_same(screen.side_panel().zoom().card, falcon)
	_tap(_center_of(view))
	assert_false(screen.discard_panel().visible, "le toucher la ferme")


## Une défausse de plus de trois rangées défile quand le doigt glisse sur ses cartes, en suivant le doigt, et
## ce glisser ne clique aucune carte : la fenêtre reste ouverte.
func test_dragging_the_discard_scrolls_it() -> void:
	var discard: Array[CardInstance] = screen.game.state.players[BIRDS].discard
	for index: int in 4 * ScreenLayout.DISCARD_COLUMNS:
		discard.append(CardInstance.new(_card(BIRDS_DECK, "faucon_pelerin")))
	screen.open_discard(BIRDS)
	var view: CardView = screen.discard_panel().card_views()[ScreenLayout.DISCARD_COLUMNS]
	var before: Vector2 = view.get_global_rect().position
	var start: Vector2 = _center_of(view)
	_finger_down(start)
	_finger_move(start + Vector2(0, -10))
	_finger_move(start + Vector2(0, -25))
	assert_eq(view.get_global_rect().position, before + Vector2(0, -25), "les cartes suivent le doigt")
	_finger_move(start + Vector2(0, -5))
	assert_eq(view.get_global_rect().position, before + Vector2(0, -5))
	_finger_up()
	assert_true(screen.discard_panel().visible, "le glisser ne clique pas la carte")
	assert_false(screen.is_locked())


## Un doigt levé sur une carte qui ne se voit plus (sa fenêtre s'est fermée entre-temps) ne joue rien.
func test_a_finger_lifted_on_a_hidden_card_does_nothing() -> void:
	var falcon := CardInstance.new(_card(BIRDS_DECK, "faucon_pelerin"))
	screen.game.state.players[BIRDS].discard.append(falcon)
	screen.open_discard(BIRDS)
	var view: CardView = screen.discard_panel().card_views()[0]
	_finger_down(_center_of(view))
	screen.discard_panel().close()
	_finger_up()
	assert_false(screen.is_locked(), "pas de toucher sur une carte cachée")


## Le doigt qui fait défiler le texte d'une carte verrouillée ne la déverrouille pas.
func test_dragging_the_text_of_a_locked_card_keeps_the_lock() -> void:
	screen.refuse_token()
	_place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	await _long_press(_center_of(view))
	assert_same(screen.locked_view(), view)
	var start: Vector2 = screen.side_panel().text_box().label.get_global_rect().get_center()
	_finger_down(start)
	_finger_move(start + Vector2(0, -2 * PixelTheme.LINE_HEIGHT))
	_finger_up()
	assert_same(screen.locked_view(), view)


# --- Le texte du panneau --------------------------------------------------------------------------------


## Le glisser du doigt fait défiler le texte du panneau de lignes entières, en suivant le doigt, sans élan
## (le défilement au pixel de Godot est débranché) ; la carte reste verrouillée, aucune fenêtre ne s'ouvre.
func test_dragging_the_panel_text_scrolls_whole_lines() -> void:
	screen.refuse_token()
	var commander: CardView = screen.board_half(BIRDS).commander_view(Board.Line.FRONT)
	_tap(_center_of(commander))
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	assert_true(box.is_overflowing(), "un texte à faire défiler")
	assert_true(box.touch_scroll().is_native_scroll_unplugged())
	var bar: VScrollBar = box.label.get_v_scroll_bar()
	bar.value = 0.0
	var line: float = PixelTheme.LINE_HEIGHT
	var start := Vector2(box.label.get_global_rect().position) + Vector2(4, line * 3.5)
	_finger_down(start)
	for step: int in 5:
		_finger_move(start - Vector2(0, line / 2.0 * (step + 1)))
	assert_eq(bar.value, 2 * line, "deux lignes et demie glissées : deux lignes")
	_finger_up()
	await wait_process_frames(10)
	assert_eq(bar.value, 2 * line, "sans élan")
	assert_true(screen.is_locked())
	assert_same(screen.side_panel().zoom().commander, commander.commander)
	assert_false(screen.side_panel().glossary_popup().visible, "le doigt ne survole aucun nom")
	_finger_down(start)
	_finger_move(start + Vector2(0, line))
	_finger_up()
	assert_eq(bar.value, line, "le doigt qui descend le fait remonter")


## Le journal du panneau défile aussi au doigt de lignes entières.
func test_the_panel_log_scrolls_whole_lines_too() -> void:
	var log_view: RichTextLabel = screen.side_panel().log_view()
	for index: int in 30:
		screen.side_panel().add_log_line("Ligne %d du journal." % index)
	await wait_process_frames(2)
	var bar: VScrollBar = log_view.get_v_scroll_bar()
	assert_gt(bar.max_value, bar.page, "un journal à faire défiler")
	var before: float = bar.value
	var start: Vector2 = log_view.get_global_rect().get_center()
	_finger_down(start)
	_finger_move(start + Vector2(0, PixelTheme.LINE_HEIGHT))
	_finger_up()
	await wait_process_frames(5)
	assert_eq(bar.value, before - PixelTheme.LINE_HEIGHT, "une ligne plus haut")


## Un toucher sur la race ouvre sa fenêtre, qui reste ouverte une fois le doigt levé ; un toucher ailleurs la
## ferme.
func test_a_tap_on_a_name_keeps_its_window_open() -> void:
	screen.refuse_token()
	_hover_slot_card("grenouille_sentinelle")
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var popup: GlossaryPopup = screen.side_panel().glossary_popup()
	var race: TextLinks.Piece = _piece(box.links(), CardText.RACE_LINK)
	_finger_down(_screen_center(box, race))
	assert_false(popup.visible, "rien tant que le doigt est posé")
	_finger_up()
	assert_true(popup.visible)
	assert_true(screen.side_panel().is_glossary_popup_pinned())
	assert_string_contains(popup.text(), glossary.trait_effect("Batramorphose"))
	await wait_process_frames(2)
	assert_true(popup.visible, "le doigt levé, elle reste")
	_tap(EMPTY_SPOT)
	assert_false(popup.visible, "un toucher ailleurs la ferme")


## Un appui long sur un nom l'ouvre aussi ; un doigt qui glisse depuis un nom ne l'ouvre pas, ni ceux qu'il
## traverse.
func test_a_name_opens_on_a_long_press_but_not_under_a_sliding_finger() -> void:
	screen.refuse_token()
	_hover_slot_card("grenouille_sentinelle")
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var popup: GlossaryPopup = screen.side_panel().glossary_popup()
	var race: Vector2 = _screen_center(box, _piece(box.links(), CardText.RACE_LINK))
	var allegiance: Vector2 = _screen_center(box, _piece(box.links(), CardText.ALLEGIANCE_LINK))
	_finger_down(race)
	_finger_move(allegiance)
	assert_false(popup.visible, "le doigt passe sur l'allégeance sans l'ouvrir")
	_finger_up()
	assert_false(popup.visible, "il a glissé : rien ne s'ouvre")
	await _long_press(allegiance)
	assert_true(popup.visible)
	assert_string_contains(popup.text(), glossary.allegiance_lore("Pacifistes"))


# --- Les petits boutons ---------------------------------------------------------------------------------


## Les boutons du journal et du menu (16×16) se touchent dans une zone plus large ; leur dessin ne change
## pas, et la souris ne les clique que dans leur rectangle.
func test_the_small_buttons_have_a_wider_touch_area() -> void:
	var menu: TouchButton = screen.header().menu_button()
	var journal: TouchButton = screen.header().log_button()
	assert_eq(Rect2i(menu.get_global_rect()), ScreenLayout.MENU_BUTTON, "le dessin ne change pas")
	assert_eq(Rect2i(journal.get_global_rect()), ScreenLayout.LOG_BUTTON)
	var below_menu := Vector2(ScreenLayout.MENU_BUTTON.get_center().x, ScreenLayout.MENU_BUTTON.end.y + 1)
	_click_at(below_menu)
	assert_false(screen.is_menu_open(), "la souris, hors du bouton")
	_tap(below_menu)
	assert_true(screen.is_menu_open(), "le doigt, dans sa zone")
	screen._input(_escape())
	assert_false(screen.is_menu_open())
	var left_of_log := Vector2(ScreenLayout.LOG_BUTTON.position.x - 5, ScreenLayout.LOG_BUTTON.get_center().y)
	_click_at(left_of_log)
	assert_false(screen.is_log_open(), "la souris, hors du bouton")
	_tap(left_of_log)
	assert_true(screen.is_log_open(), "le doigt, dans sa zone")


## Les zones de toucher contiennent leur bouton, restent dans la bande du haut, ne se chevauchent pas, ne
## touchent ni le plateau ni la carte zoomée, et sont nettement plus grandes que les boutons.
func test_the_touch_areas_stay_clear_of_everything_else() -> void:
	var zones: Array[Rect2i] = [ScreenLayout.LOG_BUTTON_TOUCH, ScreenLayout.MENU_BUTTON_TOUCH]
	var buttons: Array[Rect2i] = [ScreenLayout.LOG_BUTTON, ScreenLayout.MENU_BUTTON]
	for index: int in zones.size():
		var zone: Rect2i = zones[index]
		assert_true(zone.encloses(buttons[index]))
		assert_true(Rect2i(0, 0, ScreenLayout.SCREEN_SIZE.x, ScreenLayout.TOP_STRIP_HEIGHT).encloses(zone))
		assert_false(zone.intersects(ScreenLayout.BOARD))
		assert_false(zone.intersects(ScreenLayout.ZOOM_CARD))
		assert_false(zone.intersects(ScreenLayout.board_slot(0, 4)), "la défausse de l'IA")
		assert_gt(zone.get_area(), 2 * buttons[index].get_area())
	assert_false(zones[0].intersects(zones[1]))


# --- La souris, les réglages ----------------------------------------------------------------------------


## La souris ne change pas : son clic part à l'appui, et les petits boutons gardent leur rectangle.
func test_the_mouse_still_clicks_on_the_press() -> void:
	var falcon_view: CardView = _birds_with_a_falcon_in_hand()
	_press_at(_center_of(falcon_view), true)
	assert_eq(screen.picker.selected, [falcon_view.key], "choisie dès l'appui")
	assert_false(screen.is_locked(), "T38 : choisir ne verrouille pas")
	_press_at(_center_of(falcon_view), false)
	assert_false(TouchGesture.finger_active)


## L'écran note le dernier pointeur : un doigt, la souris qu'il fait imiter, ou une vraie souris ; une touche
## du clavier n'y change rien.
func test_the_screen_notes_whether_the_last_pointer_is_a_finger() -> void:
	TouchGesture.note(_touch_event(Vector2.ZERO, true))
	assert_true(TouchGesture.finger_active)
	TouchGesture.note(_escape())
	assert_true(TouchGesture.finger_active, "le clavier n'y change rien")
	var mouse := InputEventMouseMotion.new()
	TouchGesture.note(mouse)
	assert_false(TouchGesture.finger_active, "une vraie souris")
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	TouchGesture.note(mouse)
	assert_true(TouchGesture.finger_active, "la souris imitée par le doigt")


## Sur un écran tactile, la boîte du texte dit de toucher les cartes, pas de les survoler.
func test_the_welcome_text_speaks_of_touching_on_a_touchscreen() -> void:
	assert_eq(SidePanel.welcome_text(false), SidePanel.WELCOME_TEXT)
	assert_eq(SidePanel.welcome_text(true), SidePanel.TOUCH_WELCOME_TEXT)
	assert_string_contains(SidePanel.TOUCH_WELCOME_TEXT, "Touchez")
	assert_false(SidePanel.TOUCH_WELCOME_TEXT.contains("Survolez"))


## Par Godot lui-même (Input.parse_input_event) : il imite la souris avec le doigt, et le toucher choisit la
## carte quand le doigt se lève, sans la verrouiller (T38) ; le panneau de droite la montre.
func test_a_tap_through_godot_input() -> void:
	var falcon_view: CardView = _birds_with_a_falcon_in_hand()
	var where: Vector2 = screen.get_viewport().get_final_transform() * _center_of(falcon_view)
	Input.parse_input_event(_touch_event(where, true))
	Input.flush_buffered_events()
	assert_true(screen.picker.selected.is_empty(), "le doigt posé ne choisit rien")
	assert_true(TouchGesture.finger_active)
	Input.parse_input_event(_touch_event(where, false))
	Input.flush_buffered_events()
	assert_eq_deep(screen.picker.selected, [falcon_view.key])
	assert_false(screen.is_locked())
	assert_same(screen.side_panel().zoom().card, falcon_view.card)


# --- Outils ------------------------------------------------------------------------------------------------


## Le doigt se pose à ce point de l'écran : Godot appuie le bouton de sa souris imitée, puis le dit au doigt.
func _finger_down(where: Vector2) -> void:
	_finger_at = where
	_push(_emulated_button(where, true))
	_push(_touch_event(where, true))


## Le doigt glisse jusqu'à ce point : la souris imitée suit, bouton tenu, puis le doigt glisse.
func _finger_move(to: Vector2) -> void:
	var relative: Vector2 = to - _finger_at
	_finger_at = to
	var motion := InputEventMouseMotion.new()
	motion.device = InputEvent.DEVICE_ID_EMULATION
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = to
	motion.global_position = to
	motion.relative = relative
	_push(motion)
	var drag := InputEventScreenDrag.new()
	drag.index = FINGER
	drag.position = to
	drag.relative = relative
	_push(drag)


## Le doigt se lève, là où il est.
func _finger_up() -> void:
	_push(_emulated_button(_finger_at, false))
	_push(_touch_event(_finger_at, false))


func _tap(where: Vector2) -> void:
	_finger_down(where)
	_finger_up()


## Le doigt reste posé ici le temps d'un appui long, puis se lève.
func _long_press(where: Vector2) -> void:
	_finger_down(where)
	await wait_seconds(LONG_PRESS_WAIT)
	_finger_up()


static func _emulated_button(where: Vector2, pressed: bool) -> InputEventMouseButton:
	var button := InputEventMouseButton.new()
	button.device = InputEvent.DEVICE_ID_EMULATION
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	button.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	button.position = where
	button.global_position = where
	return button


static func _touch_event(where: Vector2, pressed: bool) -> InputEventScreenTouch:
	var touch := InputEventScreenTouch.new()
	touch.index = FINGER
	touch.pressed = pressed
	touch.position = where
	return touch


func _push(event: InputEvent) -> void:
	screen.get_viewport().push_input(event, true)


## Un clic de la vraie souris, appuyé puis relâché.
func _click_at(where: Vector2) -> void:
	_press_at(where, true)
	_press_at(where, false)


func _press_at(where: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	click.position = where
	click.global_position = where
	_push(click)


## Une carte de ce peuple posée à cette place ; l'écran la montre.
func _place(player_index: int, id: String, line: Board.Line, slot: int) -> CardInstance:
	var deck: String = BIRDS_DECK if player_index == BIRDS else BATRACHIANS_DECK
	var board: Board = screen.game.state.players[player_index].board
	var existing: CardInstance = board.entity_at(line, slot)
	if existing != null:
		board.remove(existing)
	var card := CardInstance.new(_card(deck, id))
	board.place(card, line, slot)
	screen.cancel_selection()
	return card


## Une créature au front 0 des Batraciens, montrée dans le panneau de droite.
func _hover_slot_card(id: String) -> CardView:
	_place(BATRACHIANS, id, Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	view.hovered.emit(view)
	return view


## Les Oiseaux en phase principale, 10 ressources, un Faucon Pèlerin en main : sa vue.
func _birds_with_a_falcon_in_hand() -> CardView:
	var birds: PlayerState = screen.game.state.players[BIRDS]
	birds.resources = 10
	birds.hand.append(CardInstance.new(_card(BIRDS_DECK, "faucon_pelerin")))
	screen.click_key(ActionKeys.PASS_BUTTON)
	assert_eq(screen.viewer_index, BIRDS)
	return screen.hand_views(BIRDS)[-1]


## Les oiseaux en phase de combat, une Buse Chasseresse au front 0 ; en face, deux Grenouilles Sentinelles
## (front 0 et front 1), et pas de réponse en main.
func _birds_in_combat_against_two_frogs() -> Array[CardInstance]:
	var game: Match = screen.game
	var bird := CardInstance.new(_card(BIRDS_DECK, "buse_chasseresse"))
	game.state.players[BIRDS].board.place(bird, Board.Line.FRONT, 0)
	var batrachians: PlayerState = game.state.players[BATRACHIANS]
	var frog := CardInstance.new(_card(BATRACHIANS_DECK, "grenouille_sentinelle"))
	batrachians.board.place(frog, Board.Line.FRONT, 0)
	var other := CardInstance.new(_card(BATRACHIANS_DECK, "grenouille_sentinelle"))
	batrachians.board.place(other, Board.Line.FRONT, 1)
	batrachians.hand.clear()
	screen.click_key(ActionKeys.PASS_BUTTON)
	screen.click_key(ActionKeys.END_PHASE_BUTTON)
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	return [bird, frog, other]


## Les oiseaux mettent le Bubos, Grand-Duc Stratège en ligne de front et l'activent : ils regardent les
## 3 cartes du dessus de leur deck, dans la fenêtre du Grand-Duc.
func _birds_look_at_their_deck() -> void:
	screen.game.state.players[BIRDS].swap_commanders()
	if screen.game.awaited_decision() == MatchState.Decision.TERRAIN_TOKEN:
		screen.perform(_legal_action(BIRDS, MatchAction.Kind.PASS))
	screen.perform(_legal_action(BIRDS, MatchAction.Kind.ACTIVATE_COMMANDER, Board.Line.FRONT))
	assert_true(screen.deck_order_panel().visible)


func _legal_action(player_index: int, kind: MatchAction.Kind, line: Board.Line = Board.Line.FRONT) -> MatchAction:
	for action: MatchAction in ActionCatalog.legal_actions(screen.game, player_index):
		if action.kind == kind and (kind != MatchAction.Kind.ACTIVATE_COMMANDER or action.commander_line == line):
			return action
	return null


static func _card(path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(path):
		if card.id == id:
			return card
	return null


static func _center_of(view: Control) -> Vector2:
	return view.get_global_rect().get_center()


## Le milieu de ce morceau de lien, à l'écran.
static func _screen_center(box: TextBox, piece: TextLinks.Piece) -> Vector2:
	return box.label.get_global_rect().position + Vector2(box.links().shown_rect(piece).get_center())


func _piece(links: TextLinks, link: String) -> TextLinks.Piece:
	for piece: TextLinks.Piece in links.pieces():
		if piece.link == link:
			return piece
	fail_test("aucun lien « %s »" % link)
	return null


static func _escape() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	return key
