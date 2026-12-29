extends GutTest
## T29 : la carte zoomée à deux modes et les infobulles qui restent.
## - Le survol : la dernière carte survolée s'affiche dans le panneau de droite.
## - Le verrou : un clic sur une carte (main, plateau, commandant, zone de résolution, défausse) l'y
##   verrouille ; survoler d'autres cartes ne change plus rien. T38 : un clic qui joue ou choisit (une carte
##   à jouer, un attaquant, une cible, une carte du Grand-Duc qu'il numérote) ne verrouille pas. Un liseré
##   clair l'entoure, un cadenas s'allume à côté de la carte zoomée. Un clic hors du panneau de droite (une
##   autre carte se verrouille à son tour), Échap ou le clic droit (après les fenêtres et les éléments
##   choisis, avant le menu) l'enlèvent, comme toute action jouée, même depuis la liste du panneau de droite
##   (T38). Le clic garde son effet habituel ; le texte du panneau défile sans perdre la carte.
## - Les infobulles de la race et de l'allégeance : un clic sur le nom garde sa fenêtre ouverte jusqu'au
##   prochain clic ailleurs (ou Échap) ; le survol l'ouvre toujours.

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 7
const BIRDS_DECK: String = "res://data/deck_birds.csv"
const BATRACHIANS_DECK: String = "res://data/deck_batrachians.csv"
## Un point du plateau hors de toute carte et du panneau de droite : la dalle entre deux emplacements.
const EMPTY_SPOT: Vector2 = Vector2(241, 60)
const NOTHING_TO_DO: String = "Rien à faire avec cet élément maintenant."
## Le calque de l'écran, au-dessus de celui de la fenêtre de GUT.
const MOUSE_LAYER: int = 128

var screen: MatchScreen
var glossary: CardGlossary
var performed: Array[ActionResult] = []


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
	# L'écran sur un calque au-dessus de la fenêtre de GUT : la souris (push_input) va à ses cartes.
	var layer := CanvasLayer.new()
	layer.layer = MOUSE_LAYER
	add_child_autofree(layer)
	layer.add_child(screen)
	screen.start_new_match(SEED)
	glossary = screen.get("_glossary")
	performed.clear()
	screen.action_performed.connect(func(_action: MatchAction, result: ActionResult) -> void: performed.append(result))


# --- Le verrou -----------------------------------------------------------------------------------------


## Un clic verrouille la carte : elle reste en grand, son liseré se dessine, le cadenas s'allume.
func test_a_click_locks_the_card_in_the_right_panel() -> void:
	var frog: CardInstance = _place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	assert_false(screen.is_locked())
	assert_false(screen.side_panel().is_lock_shown())
	view.hovered.emit(view)
	view.clicked.emit(view)
	assert_true(screen.is_locked())
	assert_same(screen.locked_view(), view)
	assert_same(screen.side_panel().zoom().card, frog)
	assert_true(view.shows_lock(), "le liseré sur la carte verrouillée")
	assert_true(screen.side_panel().is_lock_shown(), "le cadenas dans le panneau")


## Le cadenas : l'icône 8×8 dessinée (pas une image provisoire), à droite de la carte zoomée, à la hauteur
## de la case de ses PV, dans le cadre du panneau ; il ne prend pas la souris.
func test_the_padlock_sits_beside_the_zoomed_card() -> void:
	var icon: TextureRect = screen.side_panel().lock_icon()
	var rect := Rect2i(icon.get_global_rect())
	assert_eq(rect, ScreenLayout.ZOOM_LOCK_ICON)
	assert_eq(rect.size, ScreenLayout.ICON_SIZE)
	assert_eq(rect.position.x, ScreenLayout.ZOOM_CARD.end.x + 3, "dans la marge à droite de la carte")
	assert_eq(rect.get_center().y, ScreenLayout.ZOOM_CARD.position.y + ScreenLayout.BIG_HP.get_center().y)
	assert_true(ScreenLayout.RIGHT_PANEL.encloses(rect))
	assert_false(ImageLibrary.missing_paths().has("interface/icones/%s.png" % SidePanel.LOCK_ICON), "l'icône existe")
	assert_eq(icon.mouse_filter, Control.MOUSE_FILTER_IGNORE)


## Le liseré du verrou se dessine par-dessus la surbrillance, juste autour de la carte ; une place vide n'en
## a pas (la carte qui bondit la laisse un instant).
func test_the_lock_outline_follows_what_the_view_shows() -> void:
	var view := CardView.new(glossary)
	add_child_autofree(view)
	view.set_locked(true)
	view.show_empty("front 1")
	assert_false(view.shows_lock(), "une place vide")
	view.show_card(screen.game, CardInstance.new(_card(BIRDS_DECK, "faucon_pelerin")), BIRDS, false)
	assert_true(view.shows_lock())
	view.set_locked(false)
	assert_false(view.shows_lock())
	var big := BigCardView.new(glossary)
	add_child_autofree(big)
	big.set_locked(true)
	assert_false(big.shows_lock(), "une carte zoomée vide")
	big.show_card(screen.game, CardInstance.new(_card(BIRDS_DECK, "faucon_pelerin")), BIRDS, false)
	assert_true(big.shows_lock())
	assert_gt(BigCardView.LOCK_OUTLINE_GROW, CardView.HIGHLIGHT_WIDTHS[CardView.Highlight.SELECTED], "au-delà de la surbrillance")
	assert_lt(CardView.LOCK_OUTLINE_GROW, ScreenLayout.CARD_IN_SLOT.x + 1, "dans la marge de l'emplacement")


## Tant qu'elle est verrouillée, survoler d'autres cartes, un commandant ou les compteurs ne change rien.
func test_hovering_other_cards_does_not_change_the_locked_panel() -> void:
	var frog: CardInstance = _place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	_place(BIRDS, "buse_chasseresse", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	view.clicked.emit(view)
	var text: String = screen.details_text()
	var others: Array[Control] = [
		screen.slot_view(BIRDS, Board.Line.FRONT, 0), screen.board_half(BIRDS).commander_view(Board.Line.FRONT),
		screen.hand_views(screen.viewer_index)[0], screen.counters(BIRDS),
	]
	for other: Control in others:
		screen.hover(other)
		assert_same(screen.side_panel().zoom().card, frog, "%s survolé" % other.get_class())
		assert_eq(screen.details_text(), text)
	assert_true(screen.is_locked())


## Un clic sur une autre carte la verrouille à son tour ; le liseré passe sur elle.
func test_a_click_on_another_card_locks_it_instead() -> void:
	_place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var bird: CardInstance = _place(BIRDS, "buse_chasseresse", Board.Line.FRONT, 0)
	var frog_view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	var bird_view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	frog_view.clicked.emit(frog_view)
	bird_view.clicked.emit(bird_view)
	assert_same(screen.locked_view(), bird_view)
	assert_same(screen.side_panel().zoom().card, bird)
	assert_false(frog_view.shows_lock(), "plus de liseré sur la première")
	assert_true(bird_view.shows_lock())
	var commander: CardView = screen.board_half(BIRDS).commander_view(Board.Line.BACK)
	commander.clicked.emit(commander)
	assert_same(screen.locked_view(), commander, "un commandant se verrouille aussi")
	assert_same(screen.side_panel().zoom().commander, commander.commander)
	assert_true(commander.shows_lock())


## Un clic ailleurs, hors des cartes et du panneau de droite, enlève le verrou : le panneau garde la carte
## jusqu'au prochain survol. Le clic passe par la souris, comme en jeu.
func test_a_click_elsewhere_removes_the_lock() -> void:
	screen.refuse_token()
	var frog: CardInstance = _place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var bird: CardInstance = _place(BIRDS, "buse_chasseresse", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	_click_at(_center_of(view))
	assert_true(screen.is_locked(), "le clic de la souris sur la carte la verrouille")
	assert_same(screen.locked_view(), view)
	_click_at(EMPTY_SPOT)
	assert_false(screen.is_locked())
	assert_false(view.shows_lock())
	assert_false(screen.side_panel().is_lock_shown())
	assert_same(screen.side_panel().zoom().card, frog, "le panneau la garde jusqu'au prochain survol")
	var bird_view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	bird_view.hovered.emit(bird_view)
	assert_same(screen.side_panel().zoom().card, bird, "le survol reprend")


## Un clic dans le panneau de droite (le texte, la carte zoomée) garde le verrou : on y lit la carte.
func test_a_click_in_the_right_panel_keeps_the_lock() -> void:
	screen.refuse_token()
	_place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	_click_at(_center_of(view))
	await wait_process_frames(2)
	for where: Vector2 in [Vector2(ScreenLayout.CARD_TEXT_BOX.end - Vector2i(10, 4)), Vector2(ScreenLayout.ZOOM_CARD.get_center())]:
		_click_at(where)
		assert_true(screen.is_locked(), "un clic en %s" % where)
		assert_same(screen.locked_view(), view)


## Le survol et le clic passent par la souris, comme en jeu : la souris qui passe sur une autre carte en
## allant vers le panneau de droite ne la change plus.
func test_the_mouse_crossing_other_cards_keeps_the_locked_card() -> void:
	screen.refuse_token()
	var frog: CardInstance = _place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 2)
	var bird: CardInstance = _place(BIRDS, "buse_chasseresse", Board.Line.FRONT, 2)
	var frog_view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 2)
	var bird_view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 2)
	_move_mouse_to(_center_of(frog_view))
	assert_same(screen.side_panel().zoom().card, frog, "le survol")
	_move_mouse_to(_center_of(bird_view))
	assert_same(screen.side_panel().zoom().card, bird, "sans verrou, le survol change la carte")
	_move_mouse_to(_center_of(frog_view))
	_click_at(_center_of(frog_view))
	_move_mouse_to(_center_of(bird_view))
	_move_mouse_to(Vector2(ScreenLayout.CARD_TEXT_BOX.get_center()))
	assert_same(screen.side_panel().zoom().card, frog, "verrouillée, la carte reste")


## Échap enlève le verrou avant d'ouvrir le menu ; le clic droit l'enlève aussi.
func test_escape_and_the_right_click_remove_the_lock_before_the_menu() -> void:
	_place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	view.clicked.emit(view)
	screen._input(_escape())
	assert_false(screen.is_locked())
	assert_false(screen.is_menu_open(), "le verrou d'abord")
	screen._input(_escape())
	assert_true(screen.is_menu_open())
	screen._input(_escape())
	view.clicked.emit(view)
	screen._input(_right_click())
	assert_false(screen.is_locked(), "le clic droit")
	assert_false(screen.is_menu_open())


## Comme le journal, une fenêtre ouverte se ferme avant le verrou ; les éléments choisis s'annulent avant
## lui : la carte de la main cliquée est choisie, une carte adverse cliquée (rien à faire) est verrouillée ;
## Échap annule le choix, puis le verrou, puis ouvre le menu.
func test_escape_cancels_the_windows_and_the_selection_before_the_lock() -> void:
	var falcon_view: CardView = _birds_with_a_falcon_in_hand()
	falcon_view.clicked.emit(falcon_view)
	var enemy: CardView = screen.board_half(BATRACHIANS).commander_view(Board.Line.FRONT)
	enemy.clicked.emit(enemy)
	assert_eq_deep(screen.picker.selected, [falcon_view.key])
	assert_same(screen.locked_view(), enemy)
	screen.toggle_log()
	screen._input(_escape())
	assert_false(screen.is_log_open())
	assert_true(screen.is_locked())
	screen._input(_escape())
	assert_true(screen.picker.selected.is_empty(), "la carte choisie d'abord")
	assert_true(screen.is_locked())
	screen._input(_escape())
	assert_false(screen.is_locked(), "le verrou ensuite")
	assert_false(screen.is_menu_open())
	screen._input(_escape())
	assert_true(screen.is_menu_open(), "le menu enfin")


## Le clic garde son action : choisir la carte de la main, puis la jouer sur un emplacement. L'emplacement
## vide ne se verrouille pas ; le panneau montre la carte posée.
func test_the_click_keeps_its_action() -> void:
	var falcon_view: CardView = _birds_with_a_falcon_in_hand()
	var falcon: CardInstance = falcon_view.card
	var played: int = performed.size()
	falcon_view.clicked.emit(falcon_view)
	assert_eq_deep(screen.picker.selected, [falcon_view.key])
	assert_false(screen.is_locked(), "T38 : choisir ne verrouille pas")
	var slot: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 2)
	slot.hovered.emit(slot)
	assert_same(screen.side_panel().zoom().card, falcon, "l'emplacement vide ne change pas le panneau")
	slot.clicked.emit(slot)
	assert_eq(performed.size(), played + 1)
	assert_true(performed[-1].ok)
	assert_same(screen.game.state.players[BIRDS].board.entity_at(Board.Line.FRONT, 2), falcon, "invoqué")
	assert_false(screen.is_locked(), "l'emplacement vide ne se verrouille pas")
	assert_same(screen.side_panel().zoom().card, falcon, "le panneau montre la carte posée")


## Une carte sans rien à faire se verrouille, et dit toujours qu'il n'y a rien à faire avec elle.
func test_a_card_with_nothing_to_do_is_locked_and_explained() -> void:
	var bird: CardInstance = _place(BIRDS, "buse_chasseresse", Board.Line.FRONT, 0)
	screen.click_key(ActionKeys.PASS_BUTTON)
	var view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	view.clicked.emit(view)
	assert_true(screen.is_locked())
	assert_same(screen.side_panel().zoom().card, bird)
	assert_eq(screen.notice_text(), NOTHING_TO_DO, "le clic garde son message")


## Ce qui n'a rien à lire ne se verrouille pas : un emplacement vide, le dos d'une carte, une pile (son clic
## ouvre la défausse, qu'on parcourt au survol).
func test_empty_places_backs_and_piles_are_not_locked() -> void:
	var birds: PlayerState = screen.game.state.players[BIRDS]
	birds.discard.append(CardInstance.new(_card(BIRDS_DECK, "faucon_pelerin")))
	screen.cancel_selection()
	var empty: CardView = screen.slot_view(BATRACHIANS, Board.Line.BACK, 1)
	empty.clicked.emit(empty)
	assert_false(screen.is_locked(), "un emplacement vide")
	var hidden: int = 1 - screen.viewer_index
	screen.lock(screen.hand_views(hidden)[0])
	assert_false(screen.is_locked(), "le dos d'une carte cachée")
	var pile: CardView = screen.board_half(BIRDS).discard_view()
	pile.clicked.emit(pile)
	assert_false(screen.is_locked(), "la défausse")
	assert_true(screen.discard_panel().visible, "son clic l'ouvre")
	var deck: CardView = screen.board_half(BIRDS).deck_view()
	screen.lock(deck)
	assert_false(screen.is_locked(), "le deck")


## Une fenêtre de décision attend : le clic verrouille la carte pour la lire, sans rien jouer ni choisir.
func test_the_lock_works_while_a_decision_window_waits() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	batrachians.hand.append(CardInstance.new(_card(BATRACHIANS_DECK, "repli_dans_le_grand_etang")))
	batrachians.resources = 10
	screen.perform(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1]))
	assert_true(screen.is_response_question_open())
	var played: int = performed.size()
	var attacker: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	attacker.clicked.emit(attacker)
	assert_true(screen.is_locked())
	assert_same(screen.side_panel().zoom().card, fighters[0])
	assert_eq(performed.size(), played, "rien ne se joue")
	assert_true(screen.picker.selected.is_empty(), "rien n'est choisi")
	assert_true(screen.is_response_question_open())
	var target: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	target.hovered.emit(target)
	assert_same(screen.side_panel().zoom().card, fighters[0], "le survol ne la change pas")


## La main se décale (une carte avant elle est jouée) : le verrou suit la carte à sa nouvelle place, le
## liseré aussi.
func test_the_lock_follows_the_card_when_the_hand_shifts() -> void:
	var viewer: PlayerState = screen.game.state.players[screen.viewer_index]
	assert_gt(viewer.hand.size(), 3)
	var views: Array[CardView] = screen.hand_views(screen.viewer_index)
	var locked: CardInstance = viewer.hand[2]
	views[2].clicked.emit(views[2])
	viewer.hand.remove_at(0)
	screen.cancel_selection()
	views = screen.hand_views(screen.viewer_index)
	assert_true(screen.is_locked())
	assert_same(screen.locked_view(), views[1])
	assert_same(views[1].card, locked)
	assert_true(views[1].shows_lock())
	assert_false(views[2].shows_lock(), "plus de liseré sur la carte qui a pris sa place")
	assert_same(screen.side_panel().zoom().card, locked)


## La zone de résolution se redessine à chaque image : le verrou suit le sort dans sa nouvelle vue.
func test_a_card_of_the_resolution_zone_is_locked_and_followed() -> void:
	var spell := CardInstance.new(_card(BIRDS_DECK, "cri_de_chasse"))
	screen.game.state.resolution_zone.append(spell)
	screen.cancel_selection()
	var view: CardView = screen.resolution_views()[0]
	view.clicked.emit(view)
	assert_true(screen.is_locked())
	assert_same(screen.side_panel().zoom().card, spell)
	screen.cancel_selection()
	var redrawn: CardView = screen.resolution_views()[0]
	assert_ne(redrawn, view, "une nouvelle vue")
	assert_same(screen.locked_view(), redrawn)
	assert_true(redrawn.shows_lock())


## Une carte de la défausse cliquée se verrouille ; la fenêtre se ferme, comme avant.
func test_a_card_of_the_discard_window_is_locked() -> void:
	var falcon := CardInstance.new(_card(BIRDS_DECK, "faucon_pelerin"))
	screen.game.state.players[BIRDS].discard.append(falcon)
	screen.open_discard(BIRDS)
	var view: CardView = screen.discard_panel().card_views()[0]
	view.clicked.emit(view)
	assert_false(screen.discard_panel().visible, "la fenêtre se ferme")
	assert_true(screen.is_locked())
	assert_same(screen.side_panel().zoom().card, falcon)
	var bird: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	screen.hover(bird)
	assert_same(screen.side_panel().zoom().card, falcon)


## Dans la fenêtre du Grand-Duc, le clic numérote la carte (un choix) : T38, il ne la verrouille pas. Le
## panneau la montre, le survol montre les autres.
func test_a_card_of_the_deck_order_window_is_numbered_without_a_lock() -> void:
	_birds_look_at_their_deck()
	var views: Array[BigCardView] = screen.deck_order_panel().card_views()
	views[1].clicked.emit(views[1])
	assert_eq(views[1].badge(), "1", "le clic garde son action")
	assert_false(screen.is_locked())
	assert_false(views[1].shows_lock())
	assert_same(screen.side_panel().zoom().card, views[1].card)
	views[0].hovered.emit(views[0])
	assert_same(screen.side_panel().zoom().card, views[0].card, "le survol montre l'autre carte")
	views[0].clicked.emit(views[0])
	assert_eq(views[0].badge(), "2")
	assert_false(screen.is_locked())


## La fenêtre du Grand-Duc s'ouvre sur des cartes à lire, et son clic les numérote : le verrou d'avant (le
## commandant cliqué pour l'activer) tombe, le survol de ses cartes les montre sans les numéroter.
func test_the_deck_order_window_opens_without_the_lock_of_before() -> void:
	_place(BIRDS, "buse_chasseresse", Board.Line.FRONT, 0)
	var bird_view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	bird_view.clicked.emit(bird_view)
	assert_true(screen.is_locked())
	_birds_look_at_their_deck()
	assert_false(screen.is_locked(), "le verrou tombe quand la fenêtre s'ouvre")
	assert_false(bird_view.shows_lock())
	assert_false(screen.side_panel().is_lock_shown())
	var views: Array[BigCardView] = screen.deck_order_panel().card_views()
	views[2].hovered.emit(views[2])
	assert_same(screen.side_panel().zoom().card, views[2].card, "le survol montre la carte")
	assert_eq(views[2].badge(), "", "sans la numéroter")
	# Un verrou pris dans la fenêtre (l'appui long) y reste tant qu'elle est ouverte ; un clic qui numérote
	# une autre carte l'enlève (T38).
	screen.lock(views[1])
	screen.cancel_selection()
	assert_same(screen.locked_view(), views[1])
	views[0].clicked.emit(views[0])
	assert_eq(views[0].badge(), "1")
	assert_false(screen.is_locked(), "le clic qui numérote enlève le verrou")
	assert_false(views[1].shows_lock())
	assert_same(screen.side_panel().zoom().card, views[0].card)


## T38 : choisir un attaquant ne le verrouille pas. Le survol des cibles les montre dans le panneau de
## droite, et l'attaque se joue au clic sur la cible, sans verrou non plus.
func test_choosing_an_attacker_does_not_lock_it_and_the_targets_show_on_hover() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var played: int = performed.size()
	var attacker: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	attacker.hovered.emit(attacker)
	attacker.clicked.emit(attacker)
	assert_eq_deep(screen.picker.selected, [attacker.key])
	assert_false(screen.is_locked())
	assert_false(attacker.shows_lock())
	assert_false(screen.side_panel().is_lock_shown())
	assert_same(screen.side_panel().zoom().card, fighters[0], "le panneau montre l'attaquant")
	var target: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 1)
	target.hovered.emit(target)
	assert_same(screen.side_panel().zoom().card, fighters[2], "le survol montre la cible")
	target.clicked.emit(target)
	assert_eq(performed.size(), played + 1)
	assert_true(performed[-1].ok, performed[-1].reason)
	assert_false(screen.is_locked())


## T38 : une carte adverse cliquée pour la lire (rien à faire) se verrouille ; le clic suivant, qui choisit
## l'attaquant, enlève ce verrou.
func test_a_click_that_chooses_removes_the_lock_of_before() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var frog_view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	frog_view.clicked.emit(frog_view)
	assert_same(screen.locked_view(), frog_view)
	assert_eq(screen.notice_text(), NOTHING_TO_DO)
	var attacker: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	attacker.clicked.emit(attacker)
	assert_eq_deep(screen.picker.selected, [attacker.key])
	assert_false(screen.is_locked())
	assert_false(frog_view.shows_lock())
	assert_same(screen.side_panel().zoom().card, fighters[0])


## T38 : un attaquant choisi, une carte adverse verrouillée pour la lire (appui long) ; l'attaque jouée
## depuis la liste du panneau de droite enlève le verrou, et le survol montre de nouveau les cartes.
func test_an_action_chosen_in_the_right_panel_removes_the_lock() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var attacker: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	attacker.clicked.emit(attacker)
	assert_eq_deep(screen.picker.selected, [attacker.key])
	var frog_view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	frog_view.long_pressed.emit(frog_view)
	assert_same(screen.locked_view(), frog_view)
	var played: int = performed.size()
	screen.side_panel().action_chosen.emit(_action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[2]))
	assert_eq(performed.size(), played + 1)
	assert_true(performed[-1].ok, performed[-1].reason)
	assert_false(screen.is_locked(), "l'action jouée enlève le verrou")
	assert_false(frog_view.shows_lock())
	assert_false(screen.side_panel().is_lock_shown())
	attacker.hovered.emit(attacker)
	assert_same(screen.side_panel().zoom().card, fighters[0], "le survol montre de nouveau les cartes")


## Une action refusée (l'attaquant a déjà attaqué) ne joue rien : le verrou reste.
func test_a_refused_action_keeps_the_lock() -> void:
	var fighters: Array[CardInstance] = _birds_in_combat_against_two_frogs()
	var attack: MatchAction = _action_of(MatchAction.Kind.ATTACK, fighters[0], fighters[1])
	var frog_view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 1)
	frog_view.long_pressed.emit(frog_view)
	assert_same(screen.locked_view(), frog_view)
	fighters[0].tapped = true
	fighters[0].has_attacked = true
	var played: int = performed.size()
	screen.perform(attack)
	assert_eq(performed.size(), played + 1)
	assert_false(performed[-1].ok, "refusée")
	assert_same(screen.locked_view(), frog_view)


## La carte verrouillée quitte l'écran (morte, jouée) : une fois les animations finies, le verrou tombe ;
## le panneau la garde telle quelle jusqu'au prochain survol.
func test_the_lock_falls_when_the_card_leaves_the_screen() -> void:
	var frog: CardInstance = _place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var bird: CardInstance = _place(BIRDS, "buse_chasseresse", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	view.clicked.emit(view)
	screen.game.state.players[BATRACHIANS].board.remove(frog)
	screen.cancel_selection()
	assert_false(screen.is_locked())
	assert_false(screen.side_panel().is_lock_shown())
	assert_same(screen.side_panel().zoom().card, frog, "le panneau la garde")
	var bird_view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	bird_view.hovered.emit(bird_view)
	assert_same(screen.side_panel().zoom().card, bird)


## Pendant les animations, la carte qui bondit laisse un instant sa place vide : le verrou tient, le
## panneau la garde ; elle revient, le liseré aussi.
func test_the_lock_holds_while_an_animation_hides_the_card() -> void:
	var frog: CardInstance = _place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	_place(BIRDS, "buse_chasseresse", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	view.clicked.emit(view)
	screen.animation_queue().push(&"line_added", ["Une animation joue."], null)
	assert_true(screen.is_animating())
	view.show_empty("")
	var bird_view: CardView = screen.slot_view(BIRDS, Board.Line.FRONT, 0)
	screen.hover(bird_view)
	assert_true(screen.is_locked(), "le verrou tient")
	assert_same(screen.side_panel().zoom().card, frog)
	assert_false(view.shows_lock(), "pas de liseré sur la place vide")
	view.show_card(screen.game, frog, BATRACHIANS, true)
	screen.hover(bird_view)
	assert_same(screen.locked_view(), view)
	assert_true(view.shows_lock())
	screen.animation_queue().clear()


## Le texte du panneau défile à la molette (au-dessus du texte ou du plateau) et au glisser de son
## ascenseur sans perdre la carte verrouillée : survoler d'autres cartes ne la change pas, ni sa lecture.
func test_the_locked_text_scrolls_without_losing_the_card() -> void:
	screen.refuse_token()
	var commander: CardView = screen.board_half(BIRDS).commander_view(Board.Line.FRONT)
	commander.clicked.emit(commander)
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	assert_true(box.is_overflowing(), "un texte à faire défiler")
	var bar: VScrollBar = box.label.get_v_scroll_bar()
	bar.value = 0.0
	screen._gui_input(_wheel(MOUSE_BUTTON_WHEEL_DOWN))
	var reading: float = bar.value
	assert_gt(reading, 0.0, "la molette au-dessus du plateau")
	var other: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	_place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	other.hovered.emit(other)
	assert_same(screen.side_panel().zoom().commander, commander.commander)
	assert_eq(bar.value, reading, "la lecture reste")
	# Au glisser : la souris prend l'ascenseur, descend, passe sur une carte, puis le lâche.
	var grabber := Vector2(bar.get_global_rect().position) + Vector2(bar.size.x / 2.0, 1.0)
	_press_at(grabber, true)
	_move_mouse_to(grabber + Vector2(0, PixelTheme.LINE_HEIGHT * 2), MOUSE_BUTTON_MASK_LEFT)
	_move_mouse_to(_center_of(other), MOUSE_BUTTON_MASK_LEFT)
	_press_at(_center_of(other), false)
	assert_true(screen.is_locked())
	assert_same(screen.side_panel().zoom().commander, commander.commander)
	assert_ne(bar.value, reading, "l'ascenseur a fait défiler le texte")


## Une nouvelle partie n'a plus de verrou.
func test_a_new_match_has_no_lock() -> void:
	_place(BATRACHIANS, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	view.clicked.emit(view)
	screen.start_new_match(SEED + 1)
	assert_false(screen.is_locked())
	assert_false(screen.side_panel().is_lock_shown())
	assert_false(view.shows_lock())


# --- Les infobulles ------------------------------------------------------------------------------------


## Un clic sur la race garde sa fenêtre ouverte : la souris peut quitter le nom, puis le texte ; le survol
## de l'allégeance ne la change pas. Le nom épinglé reste clair. Le prochain clic ailleurs la ferme.
func test_a_click_on_a_name_keeps_its_window_open_until_the_next_click_elsewhere() -> void:
	_hover_slot_card("grenouille_sentinelle")
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var popup: GlossaryPopup = screen.side_panel().glossary_popup()
	var race: TextLinks.Piece = _piece(box.links(), CardText.RACE_LINK)
	_press_on_piece(box, race)
	assert_true(popup.visible, "le clic ouvre la fenêtre")
	assert_true(screen.side_panel().is_glossary_popup_pinned())
	assert_string_contains(popup.text(), glossary.trait_effect("Batramorphose"))
	box.label.gui_input.emit(_motion(Vector2(1, 1)))
	box.label.mouse_exited.emit()
	assert_true(popup.visible, "la souris a quitté le nom et le texte : elle reste")
	assert_eq(box.links().text_color(race), PixelTheme.LINK_HOVER, "le nom épinglé reste clair")
	_move_mouse(box, _piece(box.links(), CardText.ALLEGIANCE_LINK))
	assert_string_contains(popup.text(), glossary.trait_effect("Batramorphose"), "le survol de l'autre nom ne la change pas")
	box.label.mouse_exited.emit()
	_click_at(EMPTY_SPOT)
	assert_false(popup.visible, "un clic ailleurs la ferme")
	assert_false(screen.side_panel().is_glossary_popup_pinned())
	assert_eq(box.links().text_color(race), PixelTheme.LINK)


## Le survol ouvre toujours la fenêtre, et la souris qui s'en va la ferme, sans clic.
func test_hovering_still_opens_the_window() -> void:
	_hover_slot_card("grenouille_sentinelle")
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var popup: GlossaryPopup = screen.side_panel().glossary_popup()
	_move_mouse(box, _piece(box.links(), CardText.ALLEGIANCE_LINK))
	assert_true(popup.visible)
	assert_false(screen.side_panel().is_glossary_popup_pinned())
	box.label.mouse_exited.emit()
	assert_false(popup.visible)


## Le clic sur l'autre nom, par la souris : la fenêtre de la race se relâche, celle de l'allégeance
## s'épingle à sa place ; un clic dans le texte, hors des noms, la ferme. La carte reste verrouillée.
func test_a_click_on_the_other_name_pins_it_instead() -> void:
	screen.refuse_token()
	var view: CardView = _hover_slot_card("grenouille_sentinelle")
	view.clicked.emit(view)
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var popup: GlossaryPopup = screen.side_panel().glossary_popup()
	_click_at(_screen_center(box, _piece(box.links(), CardText.RACE_LINK)))
	assert_true(popup.visible)
	assert_string_contains(popup.text(), glossary.trait_effect("Batramorphose"))
	_click_at(_screen_center(box, _piece(box.links(), CardText.ALLEGIANCE_LINK)))
	assert_true(screen.side_panel().is_glossary_popup_pinned())
	assert_string_contains(popup.text(), glossary.allegiance_lore("Pacifistes"))
	assert_false(popup.text().contains("Batramorphose"))
	box.label.mouse_exited.emit()
	_click_at(Vector2(box.label.get_global_rect().end) - Vector2(10, 4))
	assert_false(popup.visible, "un clic dans le texte, hors des noms")
	assert_true(screen.is_locked(), "la carte reste verrouillée")


## Échap ferme d'abord la fenêtre épinglée, puis enlève le verrou, puis ouvre le menu ; la souris restée
## sur le nom rouvre sa fenêtre, comme au survol.
func test_escape_closes_the_pinned_window_before_the_lock() -> void:
	var view: CardView = _hover_slot_card("grenouille_sentinelle")
	view.clicked.emit(view)
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var popup: GlossaryPopup = screen.side_panel().glossary_popup()
	_press_on_piece(box, _piece(box.links(), CardText.RACE_LINK))
	box.label.mouse_exited.emit()
	screen._input(_escape())
	assert_false(popup.visible)
	assert_true(screen.is_locked())
	_press_on_piece(box, _piece(box.links(), CardText.RACE_LINK))
	screen._input(_escape())
	assert_false(screen.side_panel().is_glossary_popup_pinned())
	assert_true(popup.visible, "la souris est encore sur le nom : sa fenêtre de survol")
	box.label.mouse_exited.emit()
	screen._input(_escape())
	assert_false(screen.is_locked())
	assert_false(screen.is_menu_open())
	screen._input(_escape())
	assert_true(screen.is_menu_open())


## La fenêtre épinglée suit son nom quand le texte défile, et se ferme quand il est caché.
func test_the_pinned_window_follows_its_name_and_closes_when_it_is_scrolled_away() -> void:
	var panel: SidePanel = screen.side_panel()
	var frog := CardInstance.new(_card(BATRACHIANS_DECK, "grenouille_sentinelle"))
	var text: String = CardText.of_card(screen.game, frog, glossary, false)
	for index: int in 30:
		text += "\nLigne %d." % index
	panel.show_details(text)
	await wait_process_frames(2)
	var box: TextBox = panel.text_box()
	var race: TextLinks.Piece = _piece(box.links(), CardText.RACE_LINK)
	assert_eq(race.rect.position.y, PixelTheme.LINE_HEIGHT, "la race, sur la deuxième ligne")
	_press_on_piece(box, race)
	box.label.mouse_exited.emit()
	var before: Rect2i = panel.glossary_popup().screen_rect()
	box.scroll_lines(1)
	assert_true(panel.glossary_popup().visible)
	assert_eq(panel.glossary_popup().screen_rect().position.y, before.position.y - PixelTheme.LINE_HEIGHT, "elle suit son nom")
	box.scroll_lines(1)
	assert_false(panel.glossary_popup().visible, "son nom est caché")
	assert_false(panel.is_glossary_popup_pinned())


## Le texte change pour une autre carte de la même race : la fenêtre épinglée reste, sur son nom ; pour une
## carte d'une autre race, elle se ferme.
func test_the_pinned_window_closes_with_a_text_that_no_longer_has_its_name() -> void:
	var panel: SidePanel = screen.side_panel()
	var frog := CardInstance.new(_card(BATRACHIANS_DECK, "grenouille_sentinelle"))
	panel.show_details(CardText.of_card(screen.game, frog, glossary, false))
	await wait_process_frames(2)
	var box: TextBox = panel.text_box()
	_press_on_piece(box, _piece(box.links(), CardText.RACE_LINK))
	box.label.mouse_exited.emit()
	var toad := CardInstance.new(_card(BATRACHIANS_DECK, "crapaud_a_peau_toxique"))
	panel.show_details(CardText.of_card(screen.game, toad, glossary, false))
	assert_true(panel.is_glossary_popup_pinned(), "un autre Batracien")
	var falcon := CardInstance.new(_card(BIRDS_DECK, "faucon_pelerin"))
	panel.show_details(CardText.of_card(screen.game, falcon, glossary, false))
	assert_false(panel.is_glossary_popup_pinned(), "un Oiseau")
	assert_false(panel.glossary_popup().visible)


# --- Outils ------------------------------------------------------------------------------------------------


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


## Une créature au front 0 des Batraciens, survolée : le panneau de droite montre son texte.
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
## (front 0 et front 1).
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


func _action_of(kind: MatchAction.Kind, card: CardInstance, target: CardInstance) -> MatchAction:
	for action: MatchAction in screen.picker.actions:
		if action.kind == kind and action.card == card and action.target == target:
			return action
	return null


static func _card(path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(path):
		if card.id == id:
			return card
	return null


static func _center_of(view: CardView) -> Vector2:
	return view.get_global_rect().get_center()


## Un clic du bouton gauche, appuyé puis relâché, par la souris : il passe par _input, puis par ce qu'il
## touche.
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
	screen.get_viewport().push_input(click, true)


## La souris se déplace jusqu'à ce point, boutons tenus (`buttons`) ou non.
func _move_mouse_to(where: Vector2, buttons: int = 0) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = where
	motion.global_position = where
	motion.button_mask = buttons
	screen.get_viewport().push_input(motion, true)


## La souris passe au milieu de ce morceau de lien, dans le texte de la boîte (sans passer par l'écran).
func _move_mouse(box: TextBox, piece: TextLinks.Piece) -> void:
	box.label.gui_input.emit(_motion(Vector2(box.links().shown_rect(piece).get_center())))


## La souris passe sur ce morceau de lien, puis le clique (sans passer par l'écran).
func _press_on_piece(box: TextBox, piece: TextLinks.Piece) -> void:
	var where := Vector2(box.links().shown_rect(piece).get_center())
	box.label.gui_input.emit(_motion(where))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = where
	box.label.gui_input.emit(click)


## Le milieu de ce morceau de lien, à l'écran.
static func _screen_center(box: TextBox, piece: TextLinks.Piece) -> Vector2:
	return box.label.get_global_rect().position + Vector2(box.links().shown_rect(piece).get_center())


func _piece(links: TextLinks, link: String) -> TextLinks.Piece:
	for piece: TextLinks.Piece in links.pieces():
		if piece.link == link:
			return piece
	fail_test("aucun lien « %s »" % link)
	return null


static func _motion(point: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	return motion


static func _wheel(button: MouseButton) -> InputEventMouseButton:
	var wheel := InputEventMouseButton.new()
	wheel.button_index = button
	wheel.pressed = true
	return wheel


static func _escape() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	return key


static func _right_click() -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	return click
