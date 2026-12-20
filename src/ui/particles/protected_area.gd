class_name ProtectedArea
extends RefCounted
## Les zones de l'écran où aucune particule ne se dessine jamais (T19) : celles qui portent une
## information. Les particules du combat et l'ambiance du terrain sautent chaque pixel qui y tombe : une
## plume qui passe sur une carte disparaît derrière son bandeau de stats, puis reparaît.
##
## Les zones, toutes tirées de ScreenLayout et grandies de ParticleSettings.PROTECTED_MARGIN :
## - sur chaque mini-carte du plateau (commandants, emplacements, deck et défausse) : la case du coût,
##   celle de la portée, la rangée des icônes de statut et le bandeau des stats (ou le nombre de cartes
##   d'une pile) ;
## - la main du joueur (ses cartes, soulevées au survol) ;
## - les ressources et le compteur d'objectif de chaque joueur, le bouton de fin de phase, le bandeau de
##   phase, l'en-tête et le bouton du menu, la consigne (et la question de la réponse qui s'ouvre à sa
##   place), la zone de résolution et son titre, les noms des lignes et les boutons d'échange ;
## - tout le panneau de droite.
## Hors de l'écran, tout est protégé. Ce qui est au-dessus du calque des particules (les cartes qui
## volent, les chiffres qui montent, la flèche de l'attaque, les fenêtres) n'a pas besoin de zone.
##
## Le masque (un octet par pixel de l'écran) se construit une fois : le plateau ne bouge pas.

static var _mask: PackedByteArray = PackedByteArray()


## Le pixel (pixels natifs de l'écran) est-il protégé ?
static func is_protected(point: Vector2i) -> bool:
	var screen: Vector2i = ScreenLayout.SCREEN_SIZE
	if point.x < 0 or point.y < 0 or point.x >= screen.x or point.y >= screen.y:
		return true
	if _mask.is_empty():
		_build_mask()
	return _mask[point.y * screen.x + point.x] != 0


## Les zones protégées, marge comprise.
static func rects() -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	for rect: Rect2i in _information_rects():
		found.append(rect.grow(ParticleSettings.PROTECTED_MARGIN))
	return found


## Les zones d'information d'une mini-carte, dans son repère (40×56) : coût, portée, icônes de statut,
## bandeau des stats.
static func card_cells() -> Array[Rect2i]:
	var statuses := Rect2i(
		Vector2i(ScreenLayout.MINI_ART.position.x, ScreenLayout.MINI_STATUS_ORIGIN.y),
		Vector2i(ScreenLayout.MINI_ART.size.x, ScreenLayout.ICON_SIZE.y)
	)
	return [ScreenLayout.MINI_COST, ScreenLayout.MINI_RANGE, statuses, ScreenLayout.MINI_STATS_BAND]


static func _information_rects() -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	var columns: int = RulesConfig.SLOTS_PER_LINE + 2
	for row: int in ScreenLayout.ROW_TOPS.size():
		for column: int in columns:
			var card: Vector2i = ScreenLayout.board_slot(row, column).position + ScreenLayout.CARD_IN_SLOT
			for cell: Rect2i in card_cells():
				found.append(Rect2i(card + cell.position, cell.size))
		found.append_array(_row_label_rects(row))
	found.append(_hand_rect())
	for origin: Vector2i in [ScreenLayout.RESOURCES_TOP_ORIGIN, ScreenLayout.RESOURCES_BOTTOM_ORIGIN]:
		found.append(Rect2i(origin, ScreenLayout.COUNTERS_SIZE))
	found.append_array(_swap_button_rects())
	found.append_array([
		ScreenLayout.END_PHASE_BUTTON, ScreenLayout.PHASE_BAND, ScreenLayout.HEADER, ScreenLayout.MENU_BUTTON,
		ScreenLayout.INSTRUCTION_BOX, ScreenLayout.RESPONSE_WINDOW, ScreenLayout.RIGHT_PANEL,
	])
	found.append_array(_resolution_rects())
	return found


## La main du joueur : ses cartes, jusqu'au bas de l'écran, soulevées au survol.
static func _hand_rect() -> Rect2i:
	var top: int = ScreenLayout.HAND_BOTTOM_ORIGIN.y - AnimationSettings.HOVER_LIFT_PIXELS
	return Rect2i(ScreenLayout.HAND_BOTTOM_ORIGIN.x, top, ScreenLayout.HAND_WIDTH, ScreenLayout.SCREEN_SIZE.y - top)


## Les mots des noms des lignes posés sur cette rangée, tels que BoardHalf les écrit (centrés dans la
## colonne de gauche) : ceux des deux lignes, quelle que soit celle de la rangée.
static func _row_label_rects(row: int) -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	for line: Board.Line in BoardHalf.LINE_LABELS:
		var words: Array = BoardHalf.LINE_LABELS[line]
		var top: int = ScreenLayout.ROW_TOPS[row] + (ScreenLayout.SLOT_SIZE.y - words.size() * PixelTheme.LINE_HEIGHT) / 2
		for index: int in words.size():
			var width: int = ceili(PixelTheme.text_width(words[index]))
			var left: int = ScreenLayout.ROW_LABEL_X + floori((ScreenLayout.ROW_LABEL_WIDTH - width) / 2.0)
			found.append(Rect2i(left, top + index * PixelTheme.LINE_HEIGHT, width, PixelTheme.LINE_HEIGHT))
	return found


## Le bouton d'échange des commandants de chaque joueur, entre ses deux rangées (BoardHalf).
static func _swap_button_rects() -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	for upper: int in range(0, ScreenLayout.ROW_TOPS.size(), 2):
		var upper_bottom: int = ScreenLayout.ROW_TOPS[upper] + ScreenLayout.SLOT_SIZE.y
		var middle: int = (upper_bottom + ScreenLayout.ROW_TOPS[upper + 1]) / 2
		var top: int = middle - ScreenLayout.SWAP_BUTTON_SIZE.y / 2
		found.append(Rect2i(Vector2i(ScreenLayout.SWAP_BUTTON_X, top), ScreenLayout.SWAP_BUTTON_SIZE))
	return found


## La zone de résolution, ses cartes posées les unes sur les autres, et son titre au-dessus.
static func _resolution_rects() -> Array[Rect2i]:
	var slot: Rect2i = ScreenLayout.RESOLUTION_SLOT
	var cards := Rect2i(slot.position, slot.size + Vector2i(ParticleSettings.RESOLUTION_STACKED_CARDS * ResolutionZone.STACK_STEP, 0))
	var title_width: int = ceili(PixelTheme.text_width(ResolutionZone.TITLE))
	var title_left: int = slot.position.x + floori((slot.size.x - title_width) / 2.0)
	var title := Rect2i(title_left, slot.position.y - PixelTheme.LINE_HEIGHT, title_width, PixelTheme.LINE_HEIGHT)
	return [cards, title]


## Le masque, dessiné dans une image (un octet par pixel) : 255 dans les zones protégées.
static func _build_mask() -> void:
	_mask = mask_of(rects(), [])


## Un masque de l'écran, un octet par pixel (ligne après ligne) : 255 dans les rectangles `filled`, puis
## 0 dans les rectangles `cleared`, ailleurs 0. Dessiné dans une image : rapide.
static func mask_of(filled: Array[Rect2i], cleared: Array[Rect2i]) -> PackedByteArray:
	var screen: Vector2i = ScreenLayout.SCREEN_SIZE
	var image := Image.create(screen.x, screen.y, false, Image.FORMAT_L8)
	for rect: Rect2i in filled:
		image.fill_rect(rect, Color.WHITE)
	for rect: Rect2i in cleared:
		image.fill_rect(rect, Color.BLACK)
	return image.get_data()
