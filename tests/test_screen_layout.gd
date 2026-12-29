extends GutTest
## L'écran du match suit le gabarit au pixel près (T14) : data/images/gabarits/make_gabarits.py, dans
## l'écran de 640×360, pour la taille des cartes, des emplacements, des fenêtres et du panneau de droite.
## La disposition du reste suit la maquette de Gabriel (T20, docs/maquettes/ecran_combat_2026-12-20.png) :
## le plateau recentré, la zone de résolution à sa gauche, les compteurs à gauche, l'en-tête en haut à
## droite. Les nombres de ces tests sont recopiés de ScreenLayout : un écart est une erreur de l'écran, ou
## un changement de disposition à reporter ici.

const SEED: int = 7
## Les rangées du gabarit ; les colonnes du plateau recentré (T20), tous les 60 px pour qu'une carte
## couchée ne touche jamais sa voisine.
const ROW_TOPS: Array[int] = [30, 92, 168, 230]
const COLUMN_XS: Array[int] = [126, 186, 246, 306, 366]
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


## La mini-carte 40×56 et la carte zoomée 120×168 gardent les tailles du gabarit (make_gabarits.py :
## mini_card, big_card) ; leurs zones suivent l'anatomie de la bible (docs/ART.md section 6, T21) : le
## coût en haut à gauche, les PV en haut à droite, l'Attaque, la Défense et la Portée en bas.
func test_the_cards_have_the_zones_of_the_bible() -> void:
	assert_eq(ScreenLayout.MINI_ART, Rect2i(2, 2, 36, 36))
	assert_eq(ScreenLayout.MINI_COST, Rect2i(1, 1, 10, 10), "le coût en haut à gauche")
	assert_eq(ScreenLayout.MINI_HP, Rect2i(29, 1, 10, 10), "les PV en haut à droite")
	assert_eq(ScreenLayout.MINI_STATS_BAND, Rect2i(2, 40, 36, 14))
	assert_eq(ScreenLayout.MINI_ATTACK, Rect2i(3, 42, 10, 10), "en bas : l'Attaque")
	assert_eq(ScreenLayout.MINI_DEFENSE, Rect2i(15, 42, 10, 10), "la Défense")
	assert_eq(ScreenLayout.MINI_RANGE, Rect2i(27, 42, 10, 10), "la Portée")
	assert_eq(ScreenLayout.BIG_CARD_SIZE, Vector2i(120, 168))
	assert_eq(ScreenLayout.BIG_COST, Rect2i(4, 4, 14, 14), "le coût en haut à gauche")
	assert_eq(ScreenLayout.BIG_HP, Rect2i(102, 4, 14, 14), "les PV en haut à droite")
	assert_eq(ScreenLayout.big_name(ScreenLayout.CardKind.CARD), Rect2i(20, 4, 80, 14), "le nom entre les deux")
	assert_eq(ScreenLayout.big_art(false), Rect2i(4, 20, 112, 96))
	assert_eq(ScreenLayout.big_type(false), Rect2i(4, 118, 112, 12))
	assert_eq(ScreenLayout.big_stats_band(false), Rect2i(4, 132, 112, 32))
	assert_eq(ScreenLayout.big_cartouche(true, false, false), Rect2i(6, 138, 59, 20), "l'Attaque et la Défense en bas à gauche")
	assert_eq(ScreenLayout.big_cartouche(false, true, false), Rect2i(83, 138, 31, 20), "la Portée en bas à droite")
	assert_eq(ScreenLayout.MINI_ART.size, ScreenLayout.THUMBNAIL_SIZE)
	assert_eq(ScreenLayout.big_art(false).size, ScreenLayout.ART_SIZE, "sur une ligne, l'illustration entière")


## Sur deux lignes, le bandeau du type grandit de 12 px : l'illustration perd 4 px (rognée, jamais réduite)
## et la plaque du bas 8 ; les cartouches y restent centrés.
func test_a_two_line_type_shrinks_the_window_and_the_bottom_band() -> void:
	assert_eq(ScreenLayout.big_art(true), Rect2i(4, 20, 112, 92))
	assert_eq(ScreenLayout.big_type(true), Rect2i(4, 114, 112, 24))
	assert_eq(ScreenLayout.big_stats_band(true), Rect2i(4, 140, 112, 24))
	assert_eq(ScreenLayout.big_cartouche(true, false, true), Rect2i(6, 142, 59, 20))
	assert_eq(ScreenLayout.big_type_line(0, true), Rect2i(5, 114, 110, 12))
	assert_eq(ScreenLayout.big_type_line(1, true), Rect2i(5, 126, 110, 12))
	for two_lines: bool in [false, true]:
		var art: Rect2i = ScreenLayout.big_art(two_lines)
		var type_band: Rect2i = ScreenLayout.big_type(two_lines)
		var band: Rect2i = ScreenLayout.big_stats_band(two_lines)
		assert_eq(type_band.position.y, art.end.y + ScreenLayout.BIG_GAP, "le type juste sous l'illustration")
		assert_eq(band.position.y, type_band.end.y + ScreenLayout.BIG_GAP, "la plaque juste sous le type")
		assert_eq(band.end.y, ScreenLayout.BIG_INNER_BOTTOM, "la plaque jusqu'au bord intérieur du cadre")
		for double: bool in [true, false]:
			var cartouche: Rect2i = ScreenLayout.big_cartouche(double, not double, two_lines)
			assert_true(band.encloses(cartouche), "le cartouche tient dans la plaque")


## Le nom de chaque genre : entre le coût et les PV d'une carte, jusqu'au bord quand l'un manque (un
## jeton n'a pas de coût, un sort pas de PV, un commandant ni l'un ni l'autre). Jamais sur leurs cases.
func test_each_kind_has_its_name_band() -> void:
	assert_eq(ScreenLayout.big_name(ScreenLayout.CardKind.TOKEN), Rect2i(4, 4, 96, 14))
	assert_eq(ScreenLayout.big_name(ScreenLayout.CardKind.SPELL), Rect2i(20, 4, 96, 14))
	assert_eq(ScreenLayout.big_name(ScreenLayout.CardKind.COMMANDER), Rect2i(4, 4, 112, 14))
	assert_false(ScreenLayout.big_name(ScreenLayout.CardKind.CARD).intersects(ScreenLayout.BIG_COST))
	assert_false(ScreenLayout.big_name(ScreenLayout.CardKind.CARD).intersects(ScreenLayout.BIG_HP))
	assert_false(ScreenLayout.big_name(ScreenLayout.CardKind.TOKEN).intersects(ScreenLayout.BIG_HP))
	assert_false(ScreenLayout.big_name(ScreenLayout.CardKind.SPELL).intersects(ScreenLayout.BIG_COST))


## Un nombre à deux chiffres déborde d'une case de 10 px : il reste centré, sauf si son contour sortait de
## la carte, et il se décale alors vers l'intérieur.
func test_a_two_digit_number_stays_inside_the_card() -> void:
	var card := Rect2i(Vector2i.ZERO, ScreenLayout.CARD_SIZE)
	assert_eq(ScreenLayout.fit_number(ScreenLayout.MINI_ATTACK, 6, card), ScreenLayout.MINI_ATTACK, "un chiffre ne bouge pas")
	assert_eq(ScreenLayout.fit_number(ScreenLayout.MINI_ATTACK, 12, card), ScreenLayout.MINI_ATTACK, "loin du bord non plus")
	var cost: Rect2i = ScreenLayout.fit_number(ScreenLayout.MINI_COST, 12, card)
	var left: int = cost.position.x + floori((cost.size.x - 12) / 2.0)
	assert_eq(left - 1, 0, "le contour du coût à deux chiffres touche le bord sans en sortir")
	var hp: Rect2i = ScreenLayout.fit_number(ScreenLayout.MINI_HP, 12, card)
	var hp_left: int = hp.position.x + floori((hp.size.x - 12) / 2.0)
	assert_lte(hp_left + 12, card.end.x, "le contour des PV à deux chiffres reste dans la carte")


func test_the_screen_zones_are_those_of_the_template() -> void:
	assert_eq(ScreenLayout.PHASE_BAND, Rect2i(126, 154, 284, 12), "sur toute la largeur du plateau")
	assert_eq(ScreenLayout.RESOLUTION_SLOT, Rect2i(36, 130, 44, 60))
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


## Les zones de texte et les boutons ne chevauchent rien du jeu : ni le plateau (cartes couchées
## comprises, avec leur surbrillance), ni la zone de résolution et son titre, ni la main du joueur, ni le
## bandeau de phase, ni le panneau de droite. Les fenêtres de décision, elles, s'ouvrent par-dessus le
## plateau (test_the_decision_windows_open_in_the_middle_of_the_board).
func test_the_zones_outside_the_board_overlap_nothing() -> void:
	var played: Array[Rect2i] = [
		ScreenLayout.RIGHT_PANEL, ScreenLayout.PHASE_BAND, _resolution_title(),
		Rect2i(ScreenLayout.RESOLUTION_SLOT.position, ScreenLayout.RESOLUTION_SLOT.size + Vector2i(2 * ResolutionZone.STACK_STEP, 0)),
		Rect2i(ScreenLayout.HAND_BOTTOM_ORIGIN, Vector2i(ScreenLayout.HAND_BOTTOM_WIDTH, CARD.y)),
	]
	for row: int in ROW_TOPS.size():
		for column: int in COLUMN_XS.size():
			played.append(ScreenLayout.board_slot(row, column))
			played.append(_lying_card(row, column).grow(ScreenLayout.CARD_IN_SLOT.x))
	var outside: Dictionary[String, Rect2i] = {
		"en-tête": ScreenLayout.HEADER, "journal": ScreenLayout.LOG_BUTTON, "menu": ScreenLayout.MENU_BUTTON,
		"consigne": ScreenLayout.INSTRUCTION_BOX, "aide": ScreenLayout.HELP_BOX,
		"ressources du haut": Rect2i(ScreenLayout.RESOURCES_TOP_ORIGIN, ScreenLayout.COUNTERS_SIZE),
		"ressources du bas": Rect2i(ScreenLayout.RESOURCES_BOTTOM_ORIGIN, ScreenLayout.COUNTERS_SIZE),
		"bouton principal": ScreenLayout.END_PHASE_BUTTON,
	}
	for zone_name: String in outside:
		for rect: Rect2i in played:
			assert_false(outside[zone_name].intersects(rect), "%s chevauche %s" % [zone_name, rect])
		assert_true(Rect2i(Vector2i.ZERO, ScreenLayout.SCREEN_SIZE).encloses(outside[zone_name]), "%s dans l'écran" % zone_name)
	var names: Array[String] = outside.keys()
	for first: int in names.size():
		for second: int in range(first + 1, names.size()):
			var both: bool = outside[names[first]].intersects(outside[names[second]])
			var buttons_in_header: bool = names[first] == "en-tête" and names[second] in ["journal", "menu"]
			assert_true(both == buttons_in_header, "%s et %s" % [names[first], names[second]])


## T20 (maquette) : le plateau recentré dans la partie gauche de l'écran ; la zone de résolution à sa
## gauche, à mi-hauteur entre les deux camps (le bandeau de phase) ; la consigne au-dessus d'elle, l'aide
## au-dessous.
func test_the_board_is_centred_with_the_resolution_on_its_left() -> void:
	var board: Rect2i = ScreenLayout.BOARD
	assert_eq(board, Rect2i(COLUMN_XS[0], ROW_TOPS[0], COLUMN_XS[-1] + SLOT.x - COLUMN_XS[0], ROW_TOPS[-1] + SLOT.y - ROW_TOPS[0]))
	var left_part: Rect2i = ScreenLayout.BOARD_AREA
	assert_gt(board.position.x, 100, "le plateau a quitté le bord gauche")
	assert_gt(left_part.end.x - board.end.x, 60, "il a quitté le bord du panneau de droite")
	var resolution: Rect2i = ScreenLayout.RESOLUTION_SLOT
	assert_lt(resolution.end.x, board.position.x, "la résolution à gauche du plateau")
	assert_eq(resolution.get_center().y, ScreenLayout.PHASE_BAND.get_center().y, "à mi-hauteur entre les camps")
	assert_lte(ScreenLayout.INSTRUCTION_BOX.end.y, _resolution_title().position.y, "la consigne au-dessus")
	assert_gte(ScreenLayout.HELP_BOX.position.y, resolution.end.y, "l'aide au-dessous")
	for box: Rect2i in [ScreenLayout.INSTRUCTION_BOX, ScreenLayout.HELP_BOX]:
		assert_lt(box.end.x, board.position.x, "%s à gauche du plateau" % box)


## T20 : chaque joueur a ses ressources et son compteur d'objectif à gauche, de son côté ; le bouton
## principal en bas à gauche ; la main de l'IA et l'en-tête du match en haut ; la main du joueur en bas.
func test_each_zone_is_on_the_side_of_its_player() -> void:
	var board: Rect2i = ScreenLayout.BOARD
	var top_counters := Rect2i(ScreenLayout.RESOURCES_TOP_ORIGIN, ScreenLayout.COUNTERS_SIZE)
	var bottom_counters := Rect2i(ScreenLayout.RESOURCES_BOTTOM_ORIGIN, ScreenLayout.COUNTERS_SIZE)
	assert_lte(top_counters.end.y, board.position.y, "les compteurs de l'IA au-dessus du plateau")
	assert_gte(bottom_counters.position.y, board.end.y, "ceux du joueur au-dessous")
	for counters: Rect2i in [top_counters, bottom_counters]:
		assert_lt(counters.position.x, board.position.x, "à gauche")
	assert_lt(ScreenLayout.END_PHASE_BUTTON.end.x, board.position.x, "le bouton principal à gauche")
	assert_eq(ScreenLayout.END_PHASE_BUTTON.end.y, 354, "en bas")
	var top_hand := Rect2i(ScreenLayout.HAND_TOP_ORIGIN, Vector2i(ScreenLayout.HAND_TOP_WIDTH, CARD.y))
	assert_lte(top_hand.end.y, ScreenLayout.TOP_STRIP_HEIGHT, "la main de l'IA dans la bande du haut")
	assert_lte(top_hand.end.x, ScreenLayout.HEADER.position.x, "avant l'en-tête")
	assert_lte(ScreenLayout.HEADER.end.y, ScreenLayout.TOP_STRIP_HEIGHT, "l'en-tête dans la bande du haut")
	assert_eq(ScreenLayout.HEADER.end.x, ScreenLayout.BOARD_AREA.end.x - 2, "à droite")
	assert_gte(ScreenLayout.HAND_BOTTOM_ORIGIN.y, board.end.y, "la main du joueur en bas")


## T20, bible section 6 : une carte engagée se couche (56×40, un quart de tour horaire). Deux voisines
## couchées ne se touchent jamais (4 px entre elles), leurs surbrillances (2 px autour) non plus ne se
## chevauchent, et une carte couchée reste dans sa rangée : elle ne couvre rien de la rangée du dessus ni
## de celle du dessous. Pour chaque paire d'emplacements voisins du plateau.
func test_two_lying_neighbours_never_touch() -> void:
	var margin: int = ScreenLayout.CARD_IN_SLOT.x
	for row: int in ROW_TOPS.size():
		for column: int in range(COLUMN_XS.size() - 1):
			var left: Rect2i = _lying_card(row, column)
			var right: Rect2i = _lying_card(row, column + 1)
			assert_false(left.grow(1).intersects(right), "rangée %d, colonnes %d et %d : un pixel au moins entre elles" % [row, column, column + 1])
			assert_false(left.grow(margin).intersects(right.grow(margin)), "rangée %d, colonnes %d et %d : leurs surbrillances" % [row, column, column + 1])
			assert_false(left.intersects(ScreenLayout.board_slot(row, column + 1)), "la carte couchée ne mord pas sur l'emplacement voisin")
		for column: int in COLUMN_XS.size():
			var lying: Rect2i = _lying_card(row, column).grow(margin)
			var slot: Rect2i = ScreenLayout.board_slot(row, column)
			assert_gte(lying.position.y, slot.position.y, "rangée %d, colonne %d : pas plus haut que son emplacement" % [row, column])
			assert_lte(lying.end.y, slot.end.y, "rangée %d, colonne %d : pas plus bas" % [row, column])
			for other_row: int in ROW_TOPS.size():
				if other_row != row:
					assert_false(lying.intersects(_lying_card(other_row, column).grow(margin)), "rangées %d et %d" % [row, other_row])
					assert_false(lying.intersects(ScreenLayout.board_slot(other_row, column)), "rangées %d et %d" % [row, other_row])
	assert_eq(ScreenLayout.LYING_CARD_SIZE, Vector2i(CARD.y, CARD.x), "couchée, la carte échange largeur et hauteur")
	assert_eq(_lying_card(0, 0).get_center(), ScreenLayout.board_slot(0, 0).get_center(), "autour du centre de l'emplacement")


## Le bouton Échanger, entre les deux commandants du joueur (T20) : centré sur leur colonne, à
## mi-hauteur entre ses deux rangées. Il ne couvre que le bord des cartes debout, rien d'une carte
## couchée ni de la colonne voisine.
func test_the_swap_button_sits_between_the_two_commanders() -> void:
	var button: Rect2i = ScreenLayout.swap_button(2)
	var upper: Rect2i = ScreenLayout.board_slot(2, 0)
	var lower: Rect2i = ScreenLayout.board_slot(3, 0)
	assert_eq(button.get_center().x, upper.get_center().x, "centré sur la colonne des commandants")
	assert_eq(button.get_center().y, (upper.end.y + lower.position.y) / 2, "entre les deux rangées")
	for row: int in [2, 3]:
		assert_false(button.intersects(_lying_card(row, 0)), "rien d'un commandant couché")
		assert_false(button.intersects(_lying_card(row, 1).grow(ScreenLayout.CARD_IN_SLOT.x)), "rien de la colonne voisine")
		var card := Rect2i(ScreenLayout.board_slot(row, 0).position + ScreenLayout.CARD_IN_SLOT, CARD)
		assert_lte(button.intersection(card).size.y, 4, "le bord d'un commandant debout seulement")
	assert_false(ScreenLayout.swap_button(0).intersects(ScreenLayout.PHASE_BAND))
	assert_false(button.intersects(ScreenLayout.PHASE_BAND))


## T20 : les fenêtres de décision (la question de la réponse, le Têtard du terrain) s'ouvrent au milieu
## du plateau ; le journal du combat sous la bande du haut, dont les boutons restent libres.
func test_the_decision_windows_open_in_the_middle_of_the_board() -> void:
	for window: Rect2i in [ScreenLayout.RESPONSE_WINDOW, ScreenLayout.TOKEN_WINDOW]:
		assert_eq(window.get_center(), ScreenLayout.BOARD.get_center(), "%s au milieu du plateau" % window)
		assert_true(ScreenLayout.BOARD.encloses(window), "%s sur le plateau" % window)
	assert_true(ScreenLayout.UNDER_TOP_STRIP.encloses(ScreenLayout.LOG_WINDOW))
	assert_false(ScreenLayout.UNDER_TOP_STRIP.intersects(ScreenLayout.LOG_BUTTON), "le bouton du journal reste libre")
	assert_false(ScreenLayout.UNDER_TOP_STRIP.intersects(ScreenLayout.MENU_BUTTON))


## T20 : les noms des lignes (« Ligne de front », « Ligne arrière ») ont quitté l'écran du match. Aucun
## texte de l'écran ne les porte, et aucun script de l'écran ne les écrit, ni en entier, ni coupés sur
## deux lignes comme avant (« Ligne » / « de front »). Seuls les gardent l'écran d'avant-combat, qui
## présente les commandants sur leurs lignes, et le texte d'un commandant survolé, qui dit son effet sur
## chaque ligne (CardText).
func test_the_match_screen_no_longer_names_the_rows() -> void:
	var names: Array[String] = ["Ligne de front", "Ligne arrière"]
	for text: String in _texts_of(screen):
		for word: String in names:
			assert_false(text.contains(word), "« %s » à l'écran" % text)
	var split_names: Array[String] = ["\"de front\"", "\"Ligne\""]
	var folder: String = "res://src/ui/"
	for file_name: String in DirAccess.get_files_at(folder):
		if not file_name.ends_with(".gd"):
			continue
		var source: String = FileAccess.get_file_as_string(folder + file_name)
		for word: String in split_names:
			assert_false(source.contains(word), "%s écrit %s" % [file_name, word])
		if file_name in ["pre_combat_screen.gd", "card_text.gd"]:
			continue
		for word: String in names:
			assert_false(source.contains(word), "%s écrit %s" % [file_name, word])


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


## Les mains : 40×56 tous les 44 px, celle du joueur en bas de l'écran, les dos de l'autre en haut, au
## bord gauche du plateau (seul leur bas dépasse), resserrés avant l'en-tête.
func test_the_hands_are_drawn_where_the_template_puts_them() -> void:
	var viewer: int = screen.viewer_index
	var shown: Array[CardView] = screen.hand_views(viewer)
	var hidden: Array[CardView] = screen.hand_views(1 - viewer)
	assert_gt(shown.size(), 1)
	for index: int in shown.size():
		var card_rect: Rect2i = _card_rect(shown[index])
		assert_eq(card_rect, Rect2i(120 + index * 44, 300, CARD.x, CARD.y), "carte %d de la main" % index)
	var step: int = HandRow.card_step(hidden.size(), false)
	for index: int in hidden.size():
		assert_eq(_card_rect(hidden[index]), Rect2i(126 + index * step, -30, CARD.x, CARD.y), "dos %d" % index)
		assert_lte(_card_rect(hidden[index]).end.x, ScreenLayout.HEADER.position.x, "avant l'en-tête")


## Une main de plus de 8 cartes (en bas) ou de 4 (en haut) se resserre pour rester dans sa bande.
func test_a_long_hand_stays_in_its_band() -> void:
	assert_eq(HandRow.card_step(8), 44)
	assert_eq(HandRow.card_step(4, false), 44)
	for count: int in [9, 10, 12]:
		var step: int = HandRow.card_step(count)
		assert_lte((count - 1) * step + CARD.x, ScreenLayout.HAND_BOTTOM_WIDTH, "%d cartes" % count)
	for count: int in [5, 8, 10, 12]:
		var step: int = HandRow.card_step(count, false)
		assert_lte((count - 1) * step + CARD.x, ScreenLayout.HAND_TOP_WIDTH, "%d dos" % count)


func test_the_resolution_zone_and_the_counters_are_on_the_template() -> void:
	assert_eq(_rect(screen.resolution_zone().slot_view()), ScreenLayout.RESOLUTION_SLOT)
	assert_eq(Vector2i(screen.counters(MatchScreen.TOP_PLAYER).get_global_rect().position), Vector2i(8, 4))
	assert_eq(Vector2i(screen.counters(MatchScreen.BOTTOM_PLAYER).get_global_rect().position), Vector2i(8, 300))
	# make_gabarits.py, counters() : 10 ressources 8×8 tous les 10 px, 7 compteurs 12×12 tous les 14 px,
	# 12 px plus bas. Depuis T34 (Conquête 8), jusqu'à 8 compteurs : voir le test suivant.
	assert_eq(ScreenLayout.RESOURCES_TOP_ORIGIN, Vector2i(8, 4))
	assert_eq(ScreenLayout.OBJECTIVE_TOP_ORIGIN, Vector2i(8, 16))
	assert_eq(ScreenLayout.RESOURCES_BOTTOM_ORIGIN, Vector2i(8, 300))
	assert_eq(ScreenLayout.OBJECTIVE_BOTTOM_ORIGIN, Vector2i(8, 312))
	assert_eq(ScreenLayout.RESOURCES_STEP, 10)
	assert_eq(ScreenLayout.OBJECTIVE_STEP, 14)
	assert_eq(ScreenLayout.MAX_RESOURCE_ICONS, 10)
	assert_eq(ScreenLayout.MAX_OBJECTIVE_ICONS, 8)


## T34 : le seuil de Conquête passe de 7 à 8. Jusqu'à 7 icônes, le pas du gabarit ; au-delà, elles se
## resserrent pour tenir dans la largeur des compteurs, sans jamais se chevaucher.
func test_the_objective_icons_tighten_to_fit_the_counters() -> void:
	assert_eq(ScreenLayout.objective_step(3), ScreenLayout.OBJECTIVE_STEP, "la Paix")
	assert_eq(ScreenLayout.objective_step(7), ScreenLayout.OBJECTIVE_STEP, "l'ancien seuil de Conquête")
	assert_eq(ScreenLayout.objective_step(8), 12, "8 icônes de 12 px dans 100 px")
	for count: int in range(1, ScreenLayout.MAX_OBJECTIVE_ICONS + 1):
		var step: int = ScreenLayout.objective_step(count)
		assert_gte(step, ScreenLayout.COUNTER_SIZE.x, "%d icônes ne se chevauchent pas" % count)
		assert_lte(
			(count - 1) * step + ScreenLayout.COUNTER_SIZE.x, ScreenLayout.COUNTERS_SIZE.x,
			"%d icônes tiennent dans les compteurs" % count
		)


## Le compteur d'objectif montre une icône par compteur à gagner : le joueur ne doit pas en voir 7 quand
## il en faut 8 (T34). La dernière tient dans la zone des compteurs, que les particules évitent.
func test_the_poc_shows_an_icon_for_each_counter_to_win() -> void:
	for player_index: int in [MatchScreen.TOP_PLAYER, MatchScreen.BOTTOM_PLAYER]:
		var counters: PlayerCounters = screen.counters(player_index)
		var objective: Objective = screen.game.objective_of(counters.player_index)
		assert_eq(counters.threshold, objective.threshold, objective.counter_name())
		var last: Rect2i = counters.objective_icon_rect(counters.threshold - 1)
		assert_true(_rect(counters).encloses(last), "la dernière icône de %s" % objective.counter_name())


## Les boutons et les fenêtres gardent la taille du gabarit une fois dans l'arbre, avec le thème du
## jeu : hors de l'arbre, la police par défaut les agrandissait.
func test_the_buttons_keep_the_size_of_the_template() -> void:
	await wait_process_frames(2)
	assert_eq(_rect(screen.phase_bar().button()), ScreenLayout.END_PHASE_BUTTON)
	assert_eq(_rect(screen.header().menu_button()), ScreenLayout.MENU_BUTTON)
	assert_eq(_rect(screen.header().log_button()), ScreenLayout.LOG_BUTTON)
	for player_index: int in [MatchScreen.TOP_PLAYER, MatchScreen.BOTTOM_PLAYER]:
		var swap: Button = screen.board_half(player_index).swap_button()
		var first_row: int = 0 if player_index == MatchScreen.TOP_PLAYER else 2
		assert_eq(_rect(swap), ScreenLayout.swap_button(first_row))


func test_the_right_panel_follows_the_template() -> void:
	await wait_process_frames(2)
	var panel: SidePanel = screen.side_panel()
	assert_eq(_rect(panel), ScreenLayout.RIGHT_PANEL)
	assert_eq(_rect(panel.zoom()), ScreenLayout.ZOOM_CARD)
	assert_eq(_rect(panel.text_box()), ScreenLayout.CARD_TEXT_BOX, "sans carte survolée : la boîte du gabarit")


## Le nom de la carte zoomée s'écrit dans la partie unie de son bandeau (T18a) : il ne passe ni sur les
## liens, ni sur les rivets, ni sur le coin de métal des cadres ; pour chaque genre de carte (T21).
func test_the_zoomed_card_writes_its_name_inside_its_band() -> void:
	for kind: ScreenLayout.CardKind in ScreenLayout.BIG_NAMES:
		var text: Rect2i = ScreenLayout.big_name_text(kind)
		assert_true(ScreenLayout.big_name(kind).encloses(text), "le texte du nom reste dans son bandeau")
		assert_eq(text, ScreenLayout.big_name(kind).grow_individual(-4, 0, -4, 0))
	var line: ScrollingLine = screen.side_panel().zoom().name_line()
	assert_eq(Rect2i(Vector2i(line.position), Vector2i(line.size)), ScreenLayout.big_name_text(ScreenLayout.CardKind.CARD))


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
	panel.close()
	screen.toggle_log()
	await wait_process_frames(2)
	assert_eq(Rect2i(screen.log_panel().box_rect()), ScreenLayout.LOG_WINDOW)


## T20 : à l'écran, les fenêtres de décision se posent au milieu du plateau, à leur rectangle : le
## Têtard du Marécage (au premier tour, seed 7), puis la question de la réponse.
func test_the_decision_windows_are_centred_on_the_board_on_screen() -> void:
	assert_true(screen.is_token_question_open(), "le Marécage propose un Têtard")
	await wait_process_frames(2)
	var board_center: Vector2 = Vector2(ScreenLayout.BOARD.get_center())
	assert_eq(Rect2i(screen.token_panel().box_rect()), ScreenLayout.TOKEN_WINDOW)
	assert_eq(screen.token_panel().box_rect().get_center(), board_center)
	screen.response_panel().open()
	await wait_process_frames(2)
	assert_eq(Rect2i(screen.response_panel().box_rect()), ScreenLayout.RESPONSE_WINDOW)
	assert_eq(screen.response_panel().box_rect().get_center(), board_center)


## La place d'une carte couchée (56×40) dans l'emplacement de cette rangée et de cette colonne.
func _lying_card(row: int, column: int) -> Rect2i:
	return Rect2i(ScreenLayout.board_slot(row, column).position + ScreenLayout.LYING_CARD_IN_SLOT, ScreenLayout.LYING_CARD_SIZE)


## Le titre de la zone de résolution, centré au-dessus d'elle.
func _resolution_title() -> Rect2i:
	var slot: Rect2i = ScreenLayout.RESOLUTION_SLOT
	var width: int = ceili(PixelTheme.text_width(ResolutionZone.TITLE))
	return Rect2i(slot.position.x + (slot.size.x - width) / 2, slot.position.y - PixelTheme.LINE_HEIGHT, width, PixelTheme.LINE_HEIGHT)


## Tous les textes de l'écran du match, hors écran d'avant-combat : étiquettes, boutons, textes riches,
## infobulles, et l'en-tête.
func _texts_of(node: Node) -> Array[String]:
	var found: Array[String] = []
	if node == screen.pre_combat_screen():
		return found
	var label: Label = node as Label
	if label != null:
		found.append(label.text)
	var button: Button = node as Button
	if button != null:
		found.append(button.text)
	var rich: RichTextLabel = node as RichTextLabel
	if rich != null:
		found.append(rich.get_parsed_text())
	var control: Control = node as Control
	if control != null:
		found.append(control.tooltip_text)
	var header: MatchHeader = node as MatchHeader
	if header != null:
		found.append(header.text())
	for child: Node in node.get_children():
		found.append_array(_texts_of(child))
	return found


func _rect(control: Control) -> Rect2i:
	var rect: Rect2 = control.get_global_rect()
	return Rect2i(Vector2i(rect.position), Vector2i(rect.size))


## Le rectangle de la carte dans sa vue (la vue d'une main a la taille d'un emplacement).
func _card_rect(view: CardView) -> Rect2i:
	return Rect2i(Vector2i(view.get_global_rect().position) + ScreenLayout.CARD_IN_SLOT, CARD)
