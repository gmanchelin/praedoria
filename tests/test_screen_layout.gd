extends GutTest
## L'écran du match suit le gabarit au pixel près (T14) : data/images/gabarits/make_gabarits.py, dans
## l'écran de 640×360. Les nombres de ces tests sont recopiés du gabarit : un écart est une erreur de
## l'écran, ou un changement du gabarit à reporter dans ScreenLayout.

const SEED: int = 7
## Le gabarit, ligne par ligne (make_gabarits.py : ROWS, X_CMD, X_SLOTS, X_PILE).
const ROW_TOPS: Array[int] = [30, 92, 168, 230]
const COLUMN_XS: Array[int] = [60, 112, 160, 208, 260]
const SLOT: Vector2i = Vector2i(44, 60)
const CARD: Vector2i = Vector2i(40, 56)

var screen: MatchScreen


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
	add_child_autofree(screen)
	screen.start_new_match(SEED)


# --- Les constantes ------------------------------------------------------------------------------------


func test_the_board_slots_are_those_of_the_template() -> void:
	for row: int in ROW_TOPS.size():
		for column: int in COLUMN_XS.size():
			assert_eq(ScreenLayout.board_slot(row, column), Rect2i(COLUMN_XS[column], ROW_TOPS[row], SLOT.x, SLOT.y))
	assert_eq(ScreenLayout.SLOT_SIZE, SLOT)
	assert_eq(ScreenLayout.CARD_SIZE, CARD)
	assert_eq(ScreenLayout.CARD_IN_SLOT, Vector2i(2, 2), "la carte est centrée dans son emplacement")


## La mini-carte 40×56 et la carte zoomée 120×168 (make_gabarits.py : mini_card, big_card).
func test_the_cards_have_the_zones_of_the_template() -> void:
	assert_eq(ScreenLayout.MINI_ART, Rect2i(2, 2, 36, 36))
	assert_eq(ScreenLayout.MINI_COST, Rect2i(1, 1, 10, 10))
	assert_eq(ScreenLayout.MINI_RANGE, Rect2i(29, 1, 10, 10))
	assert_eq(ScreenLayout.MINI_STATS_BAND, Rect2i(2, 40, 36, 14))
	assert_eq(ScreenLayout.MINI_ATTACK, Rect2i(3, 42, 10, 10))
	assert_eq(ScreenLayout.MINI_DEFENSE, Rect2i(15, 42, 10, 10))
	assert_eq(ScreenLayout.MINI_HP, Rect2i(27, 42, 10, 10))
	assert_eq(ScreenLayout.BIG_CARD_SIZE, Vector2i(120, 168))
	assert_eq(ScreenLayout.BIG_COST, Rect2i(4, 4, 14, 14))
	assert_eq(ScreenLayout.BIG_NAME, Rect2i(20, 4, 96, 14))
	assert_eq(ScreenLayout.BIG_ART, Rect2i(4, 20, 112, 96))
	assert_eq(ScreenLayout.BIG_TYPE, Rect2i(4, 118, 112, 12))
	assert_eq(ScreenLayout.BIG_STATS_BAND, Rect2i(4, 132, 112, 32))
	for index: int in 4:
		assert_eq(ScreenLayout.big_badge(index), Rect2i(10 + index * 28, 140, 16, 16))
	assert_eq(ScreenLayout.MINI_ART.size, ScreenLayout.THUMBNAIL_SIZE)
	assert_eq(ScreenLayout.BIG_ART.size, ScreenLayout.ART_SIZE)


func test_the_screen_zones_are_those_of_the_template() -> void:
	assert_eq(ScreenLayout.PHASE_BAND, Rect2i(60, 154, 244, 12))
	assert_eq(ScreenLayout.RESOLUTION_SLOT, Rect2i(336, 130, 44, 60))
	assert_eq(ScreenLayout.END_PHASE_BUTTON, Rect2i(8, 332, 100, 22))
	assert_eq(ScreenLayout.RIGHT_PANEL, Rect2i(480, 0, 160, 360))
	assert_eq(ScreenLayout.ZOOM_CARD, Rect2i(500, 8, 120, 168))
	assert_eq(ScreenLayout.CARD_TEXT_BOX, Rect2i(488, 184, 144, 80))
	assert_eq(ScreenLayout.ACTIONS_BOX, Rect2i(488, 270, 144, 82))
	assert_eq(ScreenLayout.BOXES_COLUMN, Rect2i(488, 184, 144, 168), "les deux boîtes, et l'espace entre elles")


func test_the_windows_are_those_of_the_template() -> void:
	assert_eq(ScreenLayout.DECK_ORDER_WINDOW, Rect2i(40, 59, 400, 242))
	assert_eq(ScreenLayout.DECK_ORDER_TITLE, Rect2i(52, 71, 376, 16))
	assert_eq(ScreenLayout.DECK_ORDER_FIRST_CARD, Vector2i(52, 93))
	assert_eq(ScreenLayout.DECK_ORDER_STEP, 128)
	assert_eq(ScreenLayout.DECK_ORDER_BUTTON, Rect2i(190, 269, 100, 20))
	assert_eq(ScreenLayout.DISCARD_WINDOW, Rect2i(48, 55, 384, 250))
	assert_eq(ScreenLayout.DISCARD_TITLE, Rect2i(60, 67, 360, 16))
	assert_eq(ScreenLayout.DISCARD_FIRST_CARD, Vector2i(60, 89))
	assert_eq(ScreenLayout.DISCARD_SCROLLBAR, Rect2i(412, 89, 6, 176))
	assert_eq(ScreenLayout.DISCARD_BUTTON, Rect2i(190, 273, 100, 20))


## Les places hors gabarit ne chevauchent rien du gabarit : ni le plateau, ni la zone de résolution,
## ni la main du joueur, ni le panneau de droite.
func test_the_zones_outside_the_template_overlap_nothing() -> void:
	var template: Array[Rect2i] = [
		ScreenLayout.RESOLUTION_SLOT, ScreenLayout.RIGHT_PANEL, ScreenLayout.PHASE_BAND,
		Rect2i(ScreenLayout.HAND_BOTTOM_ORIGIN, Vector2i(ScreenLayout.HAND_WIDTH, CARD.y)),
	]
	for row: int in ROW_TOPS.size():
		for column: int in COLUMN_XS.size():
			template.append(ScreenLayout.board_slot(row, column))
	var outside: Dictionary[String, Rect2i] = {
		"en-tête": ScreenLayout.HEADER, "menu": ScreenLayout.MENU_BUTTON, "consigne": ScreenLayout.INSTRUCTION_BOX,
		"réponse": ScreenLayout.RESPONSE_WINDOW,
	}
	for zone_name: String in outside:
		for rect: Rect2i in template:
			assert_false(outside[zone_name].intersects(rect), "%s chevauche %s" % [zone_name, rect])
		assert_true(Rect2i(Vector2i.ZERO, ScreenLayout.SCREEN_SIZE).encloses(outside[zone_name]), "%s dans l'écran" % zone_name)


# --- L'écran -------------------------------------------------------------------------------------------


func test_the_screen_is_640_by_360() -> void:
	assert_eq(screen.size, Vector2(ScreenLayout.SCREEN_SIZE))
	assert_eq(screen.get_global_rect().position, Vector2.ZERO)


## Chaque emplacement, commandant et pile est à sa place du gabarit : le joueur du haut a sa ligne
## arrière en haut, celui du bas sa ligne arrière en bas.
func test_the_board_is_drawn_on_the_slots_of_the_template() -> void:
	var rows: Dictionary[int, Array] = {
		MatchScreen.TOP_PLAYER: [Board.Line.BACK, Board.Line.FRONT],
		MatchScreen.BOTTOM_PLAYER: [Board.Line.FRONT, Board.Line.BACK],
	}
	for player_index: int in rows:
		var first_row: int = 0 if player_index == MatchScreen.TOP_PLAYER else 2
		var half: BoardHalf = screen.board_half(player_index)
		for index: int in 2:
			var line: Board.Line = rows[player_index][index]
			var row: int = first_row + index
			assert_eq(_rect(half.commander_view(line)), ScreenLayout.board_slot(row, 0))
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				assert_eq(_rect(screen.slot_view(player_index, line, slot)), ScreenLayout.board_slot(row, slot + 1))
		assert_eq(_rect(half.deck_view()), ScreenLayout.board_slot(first_row + (0 if first_row == 0 else 1), 4), "le deck, côté ligne arrière")
		assert_eq(_rect(half.discard_view()), ScreenLayout.board_slot(first_row + (1 if first_row == 0 else 0), 4), "la défausse, côté front")


## Les mains : 40×56 tous les 44 px, celle du joueur en bas de l'écran, les dos de l'autre en haut
## (seul leur bas dépasse).
func test_the_hands_are_drawn_where_the_template_puts_them() -> void:
	var viewer: int = screen.viewer_index
	var shown: Array[CardView] = screen.hand_views(viewer)
	var hidden: Array[CardView] = screen.hand_views(1 - viewer)
	assert_gt(shown.size(), 1)
	for index: int in shown.size():
		var card_rect: Rect2i = _card_rect(shown[index])
		assert_eq(card_rect, Rect2i(120 + index * 44, 300, CARD.x, CARD.y), "carte %d de la main" % index)
	for index: int in hidden.size():
		assert_eq(_card_rect(hidden[index]), Rect2i(120 + index * 44, -30, CARD.x, CARD.y), "dos %d" % index)


## Une main de plus de 8 cartes se resserre pour rester dans sa bande de 348 px.
func test_a_long_hand_stays_in_its_band() -> void:
	assert_eq(HandRow.card_step(8), 44)
	for count: int in [9, 10, 12]:
		var step: int = HandRow.card_step(count)
		assert_lte((count - 1) * step + CARD.x, ScreenLayout.HAND_WIDTH, "%d cartes" % count)


func test_the_resolution_zone_and_the_counters_are_on_the_template() -> void:
	assert_eq(_rect(screen.resolution_zone().slot_view()), ScreenLayout.RESOLUTION_SLOT)
	assert_eq(Vector2i(screen.counters(MatchScreen.TOP_PLAYER).get_global_rect().position), Vector2i(8, 4))
	assert_eq(Vector2i(screen.counters(MatchScreen.BOTTOM_PLAYER).get_global_rect().position), Vector2i(8, 300))
	# make_gabarits.py, counters() : 10 ressources 8×8 tous les 10 px, 7 compteurs 12×12 tous les 14 px,
	# 12 px plus bas.
	assert_eq(ScreenLayout.RESOURCES_TOP_ORIGIN, Vector2i(8, 4))
	assert_eq(ScreenLayout.OBJECTIVE_TOP_ORIGIN, Vector2i(8, 16))
	assert_eq(ScreenLayout.RESOURCES_BOTTOM_ORIGIN, Vector2i(8, 300))
	assert_eq(ScreenLayout.OBJECTIVE_BOTTOM_ORIGIN, Vector2i(8, 312))
	assert_eq(ScreenLayout.RESOURCES_STEP, 10)
	assert_eq(ScreenLayout.OBJECTIVE_STEP, 14)
	assert_eq(ScreenLayout.MAX_RESOURCE_ICONS, 10)
	assert_eq(ScreenLayout.MAX_OBJECTIVE_ICONS, 7)


## Les boutons et les fenêtres gardent la taille du gabarit une fois dans l'arbre, avec le thème du
## jeu : hors de l'arbre, la police par défaut les agrandissait.
func test_the_buttons_keep_the_size_of_the_template() -> void:
	await wait_process_frames(2)
	assert_eq(_rect(screen.phase_bar().button()), ScreenLayout.END_PHASE_BUTTON)
	assert_eq(_rect(screen.header().menu_button()), ScreenLayout.MENU_BUTTON)
	var swap: Button = screen.board_half(MatchScreen.BOTTOM_PLAYER).swap_button()
	assert_eq(Vector2i(swap.size), ScreenLayout.SWAP_BUTTON_SIZE)


func test_the_right_panel_follows_the_template() -> void:
	await wait_process_frames(2)
	var panel: SidePanel = screen.side_panel()
	assert_eq(_rect(panel), ScreenLayout.RIGHT_PANEL)
	assert_eq(_rect(panel.zoom()), ScreenLayout.ZOOM_CARD)
	assert_eq(_rect(panel.text_box()), ScreenLayout.CARD_TEXT_BOX, "sans carte survolée : la boîte du gabarit")


## Le nom de la carte zoomée s'écrit dans la partie unie de son bandeau (T18a) : il ne passe ni sur les
## liens, ni sur les rivets, ni sur le coin de métal des cadres.
func test_the_zoomed_card_writes_its_name_inside_its_band() -> void:
	assert_true(ScreenLayout.BIG_NAME.encloses(ScreenLayout.BIG_NAME_TEXT), "le texte du nom reste dans son bandeau")
	var line: ScrollingLine = screen.side_panel().zoom()._name_line
	assert_eq(Rect2i(Vector2i(line.position), Vector2i(line.size)), ScreenLayout.BIG_NAME_TEXT)


## Les flèches du bandeau de phase restent après ses bouts à queue d'aronde, et ne mordent jamais sur
## son texte : elles tiennent à côté, même au tour 99, pour les deux peuples, en pioche, en phase
## principale et au combat ; un texte trop long garde toutes ses lettres, sans flèches.
func test_the_phase_band_arrows_leave_its_ends_and_its_text_clear() -> void:
	var band := Rect2(ScreenLayout.PHASE_BAND)
	var lefts: Array[float] = PhaseBar.arrow_lefts(band)
	assert_gte(lefts[0], band.position.x + ScreenLayout.PHASE_BAND_FRAME_END, "la flèche de gauche après le bout")
	assert_lte(lefts[1] + PhaseBar.ARROW_WIDTH, band.end.x - ScreenLayout.PHASE_BAND_FRAME_END, "la flèche de droite avant le bout")
	var state := MatchState.new()
	state.turn_number = 99
	for phase: MatchState.Phase in [MatchState.Phase.DRAW, MatchState.Phase.MAIN, MatchState.Phase.COMBAT]:
		for player: int in screen._names.size():
			state.phase = phase
			state.active_player_index = player
			screen.phase_bar().show_phase(state, screen._names)
			var text: String = screen.phase_bar().phase_text()
			assert_true(PhaseBar.arrows_fit(band, text), "%s : les flèches tiennent à côté du texte" % text)
			var width: float = PixelTheme.text_width(text)
			var left: float = band.position.x + floorf((band.size.x - width) / 2.0)
			assert_gte(left, lefts[0] + PhaseBar.ARROW_WIDTH, "%s : après la flèche de gauche" % text)
			assert_lte(left + width, lefts[1], "%s : avant la flèche de droite" % text)
	assert_false(PhaseBar.arrows_fit(band, "M".repeat(60)), "un texte plus large que le bandeau : pas de flèches")


func test_the_windows_open_where_the_template_puts_them() -> void:
	screen.open_discard(MatchScreen.BOTTOM_PLAYER)
	await wait_process_frames(2)
	assert_eq(Rect2i(screen.discard_panel().box_rect()), ScreenLayout.DISCARD_WINDOW)
	screen.discard_panel().close()
	var panel: DeckOrderPanel = screen.deck_order_panel()
	panel.show_cards(screen.game, screen.game.state.players[screen.viewer_index].hand.slice(0, 3), screen.viewer_index)
	await wait_process_frames(2)
	assert_eq(Rect2i(panel.box_rect()), ScreenLayout.DECK_ORDER_WINDOW)
	var views: Array[BigCardView] = panel.card_views()
	for index: int in views.size():
		var expected := Vector2i(ScreenLayout.DECK_ORDER_FIRST_CARD.x + index * ScreenLayout.DECK_ORDER_STEP, ScreenLayout.DECK_ORDER_FIRST_CARD.y)
		assert_eq(Vector2i(views[index].get_global_rect().position), expected, "carte %d" % (index + 1))


func _rect(control: Control) -> Rect2i:
	var rect: Rect2 = control.get_global_rect()
	return Rect2i(Vector2i(rect.position), Vector2i(rect.size))


## Le rectangle de la carte dans sa vue (la vue d'une main a la taille d'un emplacement).
func _card_rect(view: CardView) -> Rect2i:
	return Rect2i(Vector2i(view.get_global_rect().position) + ScreenLayout.CARD_IN_SLOT, CARD)
