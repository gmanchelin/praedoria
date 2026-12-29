class_name PlaceholderArt
extends RefCounted
## Les images provisoires, dessinées par le code tant qu'une image de data/images/ manque (voir
## ImageLibrary). Elles ont la taille de l'image attendue et suivent ses règles (docs/ART.md) : les
## couleurs de la palette, chaque pixel opaque ou transparent, aucun texte. Elles suivent aussi
## l'anatomie des cartes (T21) : le cadre laisse la fenêtre de l'illustration, le bandeau du nom, celui
## du type et la bande du bas d'une couleur sombre unie ; les cases des chiffres sont des images à part.

## Les couleurs d'un peuple : contour, sombre, moyen, clair, lumière, accent.
const PEOPLE_COLORS: Dictionary[String, Array] = {
	ImageLibrary.BATRACHIANS: [
		Color8(14, 12, 22), Color8(36, 46, 36), Color8(62, 76, 58), Color8(90, 106, 82),
		Color8(150, 164, 130), Color8(86, 124, 134),
	],
	# T25 : l'acier, le blanc et le rouge des Oiseaux (Acier 1, 2, 3, 5, 7, Rouge 2), plus de brun-roux.
	ImageLibrary.BIRDS: [
		Color8(24, 28, 38), Color8(42, 50, 64), Color8(68, 80, 94), Color8(138, 150, 160),
		Color8(220, 226, 228), Color8(166, 40, 44),
	],
	ImageLibrary.NEUTRAL: [
		Color8(20, 20, 26), Color8(54, 58, 58), Color8(80, 84, 80), Color8(108, 112, 104),
		Color8(168, 168, 156), Color8(112, 124, 144),
	],
}
const OUTLINE: Color = Color8(14, 12, 22)
const WINDOW_DARK: Color = Color8(30, 31, 42)
const BAND_DARK: Color = Color8(20, 20, 26)
const COST_CELL: Color = Color8(232, 168, 90)
const ATTACK_CELL: Color = Color8(166, 40, 44)
const DEFENSE_CELL: Color = Color8(44, 66, 122)
const HP_CELL: Color = Color8(46, 106, 58)
const RANGE_CELL: Color = Color8(42, 122, 122)
const GOLD: Color = Color8(204, 146, 44)
const GOLD_LIGHT: Color = Color8(250, 220, 118)
const GOLD_DARK: Color = Color8(110, 66, 20)
const CLEAR: Color = Color(0, 0, 0, 0)
## La couleur de chaque case de stat.
const STAT_CELLS: Dictionary[String, Color] = {
	"cout": COST_CELL, "pv": HP_CELL, "attaque": ATTACK_CELL, "defense": DEFENSE_CELL, "portee": RANGE_CELL,
}
## Le fond des marqueurs de statut : vert pour le poison, noir pour l'hémorragie.
const STATUS_DISCS: Dictionary[String, Color] = {
	"poison": Color8(46, 106, 58), "hemorragie": Color8(20, 20, 26), "vol": Color8(44, 66, 122),
	"engage": Color8(78, 82, 104),
}

## Les icônes 8×8, ligne par ligne : « . » transparent, « o » contour, les autres lettres selon
## ICON_COLORS.
const ICON_PIXELS: Dictionary[String, Array] = {
	"attaque": [".....ooo", "....oWWo", "...oWWo.", "o.oWWo..", "oooWo...", ".oHo....", "oHooo...", "oo..o..."],
	"defense": [".oooooo.", "oBLBBBBo", "oBLBBBBo", "oBLBBBBo", "oBBBBBBo", ".oBBBBo.", "..oBBo..", "...oo..."],
	"pv": ["........", ".oo..oo.", "oGGooGGo", "oGLGGGGo", "oGGGGGGo", ".oGGGGo.", "..oGGo..", "...oo..."],
	"portee": ["..oooo..", ".oCCCCo.", "oCooooCo", "oCoLLoCo", "oCoLLoCo", "oCooooCo", ".oCCCCo.", "..oooo.."],
	"ressource": ["...oo...", "..oYYo..", ".oYLYYo.", "oYLYYYYo", "oYYYYYDo", ".oYYYDo.", "..oYDo..", "...oo..."],
	"ressource_vide": ["...oo...", "..oSSo..", ".oSKKSo.", "oSKKKKSo", "oSKKKKSo", ".oSKKSo.", "..oSSo..", "...oo..."],
	"vol": ["ooo.....", "oWoo....", "oWWooo..", "oWWWWooo", "ooWWSWWo", ".ooWWWoo", "..ooooo.", "........"],
	"poison": [".oooooo.", "oPPPPPPo", "oPoPPoPo", "oPoPPoPo", "oPPPPPPo", ".oPooPo.", ".oPPPPo.", "..oooo.."],
	"hemorragie": ["...oo...", "...oRo..", "..oRRo..", ".oRRRRo.", "oRLRRRRo", "oRLRRRRo", ".oRRRRo.", "..oooo.."],
	"engage": ["..ooo...", ".oWWWo..", "oWoooWo.", "oWo.oWo.", "oWooWWWo", ".oWooWo.", "..o..o..", "........"],
}
const ICON_COLORS: Dictionary[String, Color] = {
	"o": Color8(14, 12, 22), "W": Color8(190, 200, 212), "H": Color8(122, 80, 24), "B": Color8(44, 66, 122),
	"L": Color8(128, 198, 236), "G": Color8(62, 138, 70), "C": Color8(58, 154, 154), "Y": Color8(204, 146, 44),
	"D": Color8(110, 66, 20), "S": Color8(78, 82, 104), "K": Color8(30, 31, 42), "P": Color8(116, 192, 94),
	"R": Color8(166, 40, 44),
}
## Pour la grande icône des PV et l'icône de la ressource, les reflets prennent la couleur de leur
## matière : vert clair, or clair, rouge clair.
const ICON_HIGHLIGHTS: Dictionary[String, Color] = {
	"pv": Color8(116, 192, 94), "ressource": Color8(250, 220, 118), "hemorragie": Color8(212, 82, 70),
	"portee": Color8(122, 208, 200),
}
## Les compteurs d'objectif : allumés en roux vif, éteints en brun.
const COUNTER_LIT: Array[Color] = [Color8(124, 52, 24), Color8(204, 122, 48), Color8(246, 208, 144)]
const COUNTER_UNLIT: Array[Color] = [Color8(42, 20, 24), Color8(78, 32, 24), Color8(124, 52, 24)]
## Les boutons : fond, lumière, ombre, et la couleur du liseré (doré au survol).
const BUTTON_COLORS: Dictionary[String, Array] = {
	"normal": [Color8(48, 50, 66), Color8(112, 124, 144), Color8(30, 31, 42), Color8(14, 12, 22)],
	"survol": [Color8(78, 82, 104), Color8(244, 206, 100), Color8(48, 50, 66), Color8(14, 12, 22)],
	"appuye": [Color8(30, 31, 42), Color8(20, 20, 26), Color8(112, 124, 144), Color8(14, 12, 22)],
	"desactive": [Color8(30, 31, 42), Color8(48, 50, 66), Color8(30, 31, 42), Color8(20, 20, 26)],
}
## Le décor provisoire du Marécage : du ciel brumeux à l'eau sombre, en bandes.
const SWAMP_BANDS: Array[Color] = [
	Color8(22, 48, 42), Color8(34, 70, 58), Color8(22, 48, 42), Color8(12, 26, 24),
]
const REED: Color = Color8(58, 74, 34)
const REED_LIGHT: Color = Color8(90, 106, 42)
const WATER_LINE: Color = Color8(34, 70, 58)
const LILY: Color = Color8(62, 76, 58)
const LILY_LIGHT: Color = Color8(90, 106, 82)
const MIST: Color = Color8(51, 96, 74)
## Les compteurs d'objectif de l'escarmouche (T44), 12×12, ligne par ligne comme les icônes : une bourse
## pour le Butin, un drapeau blanc sur sa hampe pour la Déroute. Éteints, ils gardent leur forme en brun.
const COUNTER_PIXELS: Dictionary[String, Array] = {
	"butin": [
		"....oooo....", "...oDYYDo...", "....oYYo....", "...oooooo...", "..oYYYYYYo..", ".oYLLYYYYDo.",
		".oYLYYYYYDo.", "oYLYYYYYYYDo", "oYYYYYYYYYDo", "oYYYYYYYYDDo", ".oYYYYYYDDo.", "..oooooooo..",
	],
	"deroute": [
		".ooo........", ".oWWooo.....", ".oWLWWWooo..", ".oWLWWWWWWo.", ".oWWWWWWWSo.", ".oWWWWSSoo..",
		".oWSooo.....", ".oHo........", ".oHo........", ".oHo........", ".oHo........", ".ooo........",
	],
}
const COUNTER_PIXEL_COLORS: Dictionary[String, Color] = {
	"o": Color8(14, 12, 22), "Y": Color8(204, 146, 44), "L": Color8(250, 220, 118), "D": Color8(110, 66, 20),
	"W": Color8(220, 226, 228), "S": Color8(138, 150, 160), "H": Color8(122, 80, 24),
}
const COUNTER_PIXEL_COLORS_UNLIT: Dictionary[String, Color] = {
	"o": Color8(14, 12, 22), "Y": Color8(78, 32, 24), "L": Color8(124, 52, 24), "D": Color8(42, 20, 24),
	"W": Color8(78, 82, 104), "S": Color8(48, 50, 66), "H": Color8(42, 20, 24),
}
## Le décor provisoire de la Route (T44) : du ciel de fin de jour à la terre battue, en bandes.
const ROAD_TERRAIN: String = "route"
const ROAD_BANDS: Array[Color] = [
	Color8(68, 80, 94), Color8(132, 106, 76), Color8(100, 78, 60), Color8(70, 54, 48),
]
const ROAD_HILL: Color = Color8(42, 50, 64)
const ROAD_RUT: Color = Color8(44, 34, 36)
const ROAD_STONE: Color = Color8(108, 112, 104)
const ROAD_GRASS: Color = Color8(90, 106, 42)
const ROAD_SLAB: Color = Color8(44, 34, 36)


# --- Cartes --------------------------------------------------------------------------------------------


## Un cadre de carte, mini ou zoomé selon sa taille : bois et liseré du peuple, fenêtre d'illustration
## sombre, bandeaux du nom et du type, bande du bas pour les stats (une gemme à la place pour un sort et
## un commandant). Les cases des chiffres n'y sont pas : le code les pose.
static func card_frame(size: Vector2i, people: String, kind: ScreenLayout.CardKind, two_lines: bool) -> Image:
	var colors: Array = PEOPLE_COLORS[people]
	var image: Image = _blank(size)
	image.fill(colors[2])
	_bevel(image, Rect2i(Vector2i.ZERO, size), colors[4], colors[1], OUTLINE)
	var has_stats: bool = kind == ScreenLayout.CardKind.CARD or kind == ScreenLayout.CardKind.TOKEN
	if size == ScreenLayout.CARD_SIZE:
		_cell(image, ScreenLayout.MINI_ART, WINDOW_DARK)
		if has_stats:
			_cell(image, ScreenLayout.MINI_STATS_BAND, BAND_DARK)
		else:
			_gem(image, ScreenLayout.MINI_STATS_BAND.get_center(), colors[5])
	else:
		_cell(image, ScreenLayout.big_art(two_lines), WINDOW_DARK)
		_cell(image, ScreenLayout.big_name(kind), BAND_DARK)
		_cell(image, ScreenLayout.big_type(two_lines), BAND_DARK)
		var band: Rect2i = ScreenLayout.big_stats_band(two_lines)
		if has_stats:
			_cell(image, band, BAND_DARK)
		else:
			_gem(image, band.get_center(), colors[5])
	return image


## Le dos de carte, le même pour tous les peuples : un fond violet, un liseré doré, une gemme au centre.
static func card_back() -> Image:
	var size: Vector2i = ScreenLayout.CARD_SIZE
	var image: Image = _blank(size)
	image.fill(Color8(96, 64, 150))
	_bevel(image, Rect2i(Vector2i.ZERO, size), GOLD, GOLD_DARK, OUTLINE)
	_rect_outline(image, Rect2i(4, 4, size.x - 8, size.y - 8), GOLD)
	_gem(image, Vector2i(size.x / 2, size.y / 2), GOLD_LIGHT, 6)
	return image


## Un emplacement vide : un contour discret et des coins marqués ; le décor se voit au travers.
static func slot() -> Image:
	var size: Vector2i = ScreenLayout.SLOT_SIZE
	var image: Image = _blank(size)
	var inner := Rect2i(Vector2i(2, 2), ScreenLayout.CARD_SIZE)
	_rect_outline(image, inner, Color8(30, 31, 42))
	var corner: Color = Color8(112, 124, 144)
	for point: Vector2i in [inner.position, Vector2i(inner.end.x - 1, inner.position.y),
			Vector2i(inner.position.x, inner.end.y - 1), inner.end - Vector2i.ONE]:
		var step_x: int = 1 if point.x == inner.position.x else -1
		var step_y: int = 1 if point.y == inner.position.y else -1
		for offset: int in 4:
			image.set_pixelv(point + Vector2i(offset * step_x, 0), corner)
			image.set_pixelv(point + Vector2i(0, offset * step_y), corner)
	return image


## Une illustration (112×96) ou une vignette (36×36) : un fond aux couleurs du peuple, en bandes, et
## au centre la forme du type de carte (rond pour une créature des proies, triangle pour une créature
## des prédateurs, carré pour un artéfact, losange pour un sort). La teinte de l'accent varie d'une
## carte à l'autre.
static func illustration(size: Vector2i, people: String, kind: CardData.CardType, seed_text: String) -> Image:
	var colors: Array = PEOPLE_COLORS[people]
	var image: Image = _blank(size)
	var bands: Array[Color] = [colors[1], colors[2], colors[1], colors[0]]
	for index: int in bands.size():
		var top: int = size.y * index / bands.size()
		image.fill_rect(Rect2i(0, top, size.x, size.y - top), bands[index])
	var accents: Array[Color] = [colors[5], colors[4], colors[3], GOLD, Color8(66, 126, 196)]
	var accent: Color = accents[absi(hash(seed_text)) % accents.size()]
	var center := Vector2i(size.x / 2, size.y / 2 + size.y / 12)
	var radius: int = maxi(5, size.y / 4)
	match kind:
		CardData.CardType.SPELL:
			_gem(image, center, accent, radius)
		CardData.CardType.ARTIFACT:
			_square(image, center, radius, accent, OUTLINE)
		_:
			if people == ImageLibrary.BIRDS:
				_triangle(image, center, radius + 2, accent, OUTLINE)
			else:
				_disc(image, center, radius, accent, OUTLINE)
	return image


## Un buste : tête ronde et yeux ronds pour les proies, tête anguleuse et bec pour les prédateurs ; fond
## transparent.
static func portrait(people: String) -> Image:
	var colors: Array = PEOPLE_COLORS[people]
	var size: Vector2i = ScreenLayout.PORTRAIT_SIZE
	var image: Image = _blank(size)
	_ellipse(image, Vector2i(32, 62), 26, 16, colors[2], OUTLINE)
	if people == ImageLibrary.BIRDS:
		_triangle(image, Vector2i(34, 30), 18, colors[3], OUTLINE)
		for row: int in 6:
			for column: int in range(0, 10 - row):
				image.set_pixel(12 + column + row, 28 + row, GOLD if row < 5 else OUTLINE)
		_disc(image, Vector2i(30, 26), 2, GOLD_LIGHT, OUTLINE)
	else:
		_disc(image, Vector2i(32, 30), 17, colors[3], OUTLINE)
		_disc(image, Vector2i(25, 22), 4, colors[4], OUTLINE)
		_disc(image, Vector2i(39, 22), 4, colors[4], OUTLINE)
		image.set_pixel(25, 22, OUTLINE)
		image.set_pixel(39, 22, OUTLINE)
	return image


## Le fond d'un portrait sur la carte zoomée d'un commandant : un ciel et un sol aux couleurs du peuple.
static func portrait_backdrop(people: String) -> Image:
	var colors: Array = PEOPLE_COLORS[people]
	var size: Vector2i = ScreenLayout.ART_SIZE
	var image: Image = _blank(size)
	image.fill(colors[1])
	image.fill_rect(Rect2i(0, 0, size.x, 30), colors[2])
	image.fill_rect(Rect2i(0, 30, size.x, 4), colors[1])
	image.fill_rect(Rect2i(0, 72, size.x, size.y - 72), colors[0])
	_ellipse(image, Vector2i(size.x / 2, 96), 50, 14, colors[0], colors[0])
	return image


# --- Interface -------------------------------------------------------------------------------------------


static func icon(icon_name: String) -> Image:
	var image: Image = _blank(ScreenLayout.ICON_SIZE)
	var rows: Array = ICON_PIXELS.get(icon_name, ICON_PIXELS["engage"])
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			var letter: String = row[x]
			if letter == ".":
				continue
			var color: Color = ICON_COLORS.get(letter, OUTLINE)
			if letter == "L" and ICON_HIGHLIGHTS.has(icon_name):
				color = ICON_HIGHLIGHTS[icon_name]
			image.set_pixel(x, y, color)
	return image


## Un compteur d'objectif 12×12 : un nénuphar échancré pour la Paix, trois griffures pour la Conquête ;
## une bourse pour le Butin et un drapeau blanc pour la Déroute (T44, COUNTER_PIXELS).
static func counter(counter_name: String, lit: bool) -> Image:
	if COUNTER_PIXELS.has(counter_name):
		return _pixel_map(COUNTER_PIXELS[counter_name], COUNTER_PIXEL_COLORS if lit else COUNTER_PIXEL_COLORS_UNLIT)
	var ramp: Array[Color] = COUNTER_LIT if lit else COUNTER_UNLIT
	var image: Image = _blank(ScreenLayout.COUNTER_SIZE)
	_disc_at(image, Vector2(5.5, 5.5), 5.6, ramp[1], OUTLINE)
	_disc_at(image, Vector2(4.5, 4.5), 2.2, ramp[2], ramp[2])
	if counter_name == "conquete":
		for slash: int in 3:
			for step: int in 5:
				image.set_pixel(3 + slash * 2 + step / 2, 3 + step, OUTLINE)
	else:
		for step: int in 5:
			image.set_pixel(6 + step / 2, 6 - step / 2 - 1, OUTLINE)
			image.set_pixel(6, 6 - step, OUTLINE)
	return image


## Un bouton 16×16, coins 4×4 : relief vers le haut à gauche, creux une fois appuyé.
static func button(state: String) -> Image:
	var colors: Array = BUTTON_COLORS.get(state, BUTTON_COLORS["normal"])
	var size := Vector2i(ScreenLayout.BUTTON_FRAME_SIZE, ScreenLayout.BUTTON_FRAME_SIZE)
	var image: Image = _blank(size)
	image.fill(colors[0])
	_bevel(image, Rect2i(Vector2i.ZERO, size), colors[1], colors[2], colors[3])
	# Les coins arrondis d'un pixel.
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(15, 0), Vector2i(0, 15), Vector2i(15, 15)]:
		image.set_pixelv(corner, CLEAR)
	return image


## Le cadre d'une fenêtre 24×24, coins 8×8 : un liseré doré entre deux contours sombres, des coins
## ornés, un fond sombre.
static func window_frame() -> Image:
	var side: int = ScreenLayout.WINDOW_FRAME_SIZE
	var size := Vector2i(side, side)
	var image: Image = _blank(size)
	image.fill(Color8(20, 20, 26))
	_rect_outline(image, Rect2i(Vector2i.ZERO, size), OUTLINE)
	_rect_outline(image, Rect2i(1, 1, side - 2, side - 2), GOLD_DARK)
	_rect_outline(image, Rect2i(2, 2, side - 4, side - 4), GOLD)
	_rect_outline(image, Rect2i(3, 3, side - 6, side - 6), OUTLINE)
	for corner: Vector2i in [Vector2i(1, 1), Vector2i(side - 6, 1), Vector2i(1, side - 6), Vector2i(side - 6, side - 6)]:
		image.fill_rect(Rect2i(corner, Vector2i(5, 5)), GOLD_DARK)
		image.fill_rect(Rect2i(corner + Vector2i(1, 1), Vector2i(3, 3)), GOLD_LIGHT)
		image.set_pixelv(corner + Vector2i(2, 2), GOLD_DARK)
	return image


## La surbrillance d'un emplacement : un liseré clair d'un pixel dans la marge de la carte, à teinter.
static func slot_highlight() -> Image:
	var image: Image = _blank(ScreenLayout.SLOT_SIZE)
	_rect_outline(image, Rect2i(Vector2i(1, 1), ScreenLayout.SLOT_SIZE - Vector2i(2, 2)), Color.WHITE)
	return image


## Une case de stat de cette taille : cout, pv, attaque, defense ou portee.
static func cell(size: Vector2i, stat_name: String) -> Image:
	var image: Image = _blank(size)
	_cell(image, Rect2i(Vector2i.ZERO, size), STAT_CELLS.get(stat_name, BAND_DARK))
	return image


## Un cartouche du bas de la carte zoomée : un fond sombre et le liseré du peuple.
static func cartouche(size: Vector2i, people: String) -> Image:
	var colors: Array = PEOPLE_COLORS[people]
	var image: Image = _blank(size)
	image.fill(BAND_DARK)
	_bevel(image, Rect2i(Vector2i.ZERO, size), colors[4], colors[1], OUTLINE)
	return image


## La planche d'un marqueur de statut : par image, un disque de la couleur du statut, son icône au centre
## et un point clair qui tourne d'une image à l'autre (l'animation se voit, même provisoire).
static func status_sheet(status_name: String, frames: int) -> Image:
	var marker: Vector2i = ScreenLayout.STATUS_MARKER_SIZE
	var image: Image = _blank(Vector2i(marker.x * frames, marker.y))
	var glyph: Image = icon(status_name)
	var spots: Array[Vector2i] = [Vector2i(7, 2), Vector2i(12, 7), Vector2i(7, 12), Vector2i(2, 7)]
	for frame: int in frames:
		var left: int = frame * marker.x
		_disc_at(image, Vector2(left + 7.5, 7.5), 7.6, STATUS_DISCS.get(status_name, BAND_DARK), OUTLINE)
		image.blend_rect(glyph, Rect2i(Vector2i.ZERO, ScreenLayout.ICON_SIZE), Vector2i(left + 4, 4))
		if frames > 1:
			image.set_pixelv(Vector2i(left, 0) + spots[frame % spots.size()], GOLD_LIGHT)
	return image


## Le panneau des boîtes de texte, 12×12 : un fond sombre et un cadre plat d'un pixel.
static func text_panel() -> Image:
	var side: int = ScreenLayout.TEXT_PANEL_SIZE
	var image: Image = _blank(Vector2i(side, side))
	image.fill(BAND_DARK)
	_rect_outline(image, Rect2i(0, 0, side, side), Color8(78, 82, 104))
	return image


## Le bandeau de phase, 32×12 : un fond sombre et un cadre plat d'un pixel.
static func phase_band() -> Image:
	var size: Vector2i = ScreenLayout.PHASE_BAND_FRAME_SIZE
	var image: Image = _blank(size)
	image.fill(BAND_DARK)
	_rect_outline(image, Rect2i(Vector2i.ZERO, size), Color8(78, 82, 104))
	return image


## Le décor provisoire d'un terrain, 640×400. La Route (T44) : voir _road_backdrop ; tout autre terrain,
## le Marécage : brume, rive lointaine, eau sombre, nénuphars et roseaux.
static func backdrop(terrain_id: String = "") -> Image:
	if terrain_id == ROAD_TERRAIN:
		return _road_backdrop()
	var size: Vector2i = ScreenLayout.BACKDROP_SIZE
	var image: Image = _blank(size)
	var band_height: int = size.y / SWAMP_BANDS.size()
	for index: int in SWAMP_BANDS.size():
		image.fill_rect(Rect2i(0, index * band_height, size.x, size.y - index * band_height), SWAMP_BANDS[index])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1909
	# La rive lointaine : une ligne d'arbres irrégulière.
	for x: int in size.x:
		var height: int = 8 + int(6.0 * sin(x / 23.0)) + int(4.0 * sin(x / 7.0 + 1.3))
		image.fill_rect(Rect2i(x, 150 - height, 1, height), Color8(22, 48, 42))
	# Les reflets sur l'eau.
	for line: int in 70:
		var y: int = rng.randi_range(160, size.y - 4)
		var x: int = rng.randi_range(0, size.x - 40)
		image.fill_rect(Rect2i(x, y, rng.randi_range(8, 36), 1), WATER_LINE if y < 300 else MIST)
	# Les nénuphars.
	for pad: int in 18:
		var center := Vector2i(rng.randi_range(10, size.x - 10), rng.randi_range(180, size.y - 10))
		_ellipse(image, center, rng.randi_range(5, 9), 3, LILY, Color8(12, 26, 24))
		image.set_pixelv(center + Vector2i(-1, -1), LILY_LIGHT)
	# Les roseaux, le long des bords.
	for reed: int in 90:
		var x: int = rng.randi_range(0, size.x - 1)
		if x > 120 and x < 520 and rng.randf() < 0.7:
			continue
		var bottom: int = size.y - rng.randi_range(0, 30)
		var height: int = rng.randi_range(20, 70)
		image.fill_rect(Rect2i(x, bottom - height, 1, height), REED if rng.randf() < 0.7 else REED_LIGHT)
		image.fill_rect(Rect2i(x, bottom - height - 4, 1, 4), Color8(90, 106, 42))
	return image


## Le décor provisoire de la Route : un ciel de fin de jour, des collines, un talus d'herbe sèche et la
## terre battue du chemin, semée de cailloux et d'ornières ; la dalle du plateau et la pierre de la zone
## de résolution y sont marquées d'un ton plus sombre, comme sur le décor du Marécage.
static func _road_backdrop() -> Image:
	var size: Vector2i = ScreenLayout.BACKDROP_SIZE
	var image: Image = _blank(size)
	var band_height: int = size.y / ROAD_BANDS.size()
	for index: int in ROAD_BANDS.size():
		image.fill_rect(Rect2i(0, index * band_height, size.x, size.y - index * band_height), ROAD_BANDS[index])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	# Les collines, au loin.
	for x: int in size.x:
		var height: int = 10 + int(7.0 * sin(x / 41.0)) + int(3.0 * sin(x / 11.0 + 0.7))
		image.fill_rect(Rect2i(x, band_height - height, 1, height), ROAD_HILL)
	# Les ornières et les cailloux du chemin.
	for line: int in 60:
		var y: int = rng.randi_range(band_height + 6, size.y - 4)
		var x: int = rng.randi_range(0, size.x - 40)
		image.fill_rect(Rect2i(x, y, rng.randi_range(10, 40), 1), ROAD_RUT)
	for stone: int in 40:
		var center := Vector2i(rng.randi_range(6, size.x - 6), rng.randi_range(band_height + 8, size.y - 6))
		_ellipse(image, center, rng.randi_range(2, 4), 1, ROAD_STONE, ROAD_RUT)
	# Les touffes d'herbe sèche, le long des bords.
	for tuft: int in 70:
		var x: int = rng.randi_range(0, size.x - 1)
		if x > 110 and x < 430 and rng.randf() < 0.8:
			continue
		var bottom: int = size.y - rng.randi_range(0, 60)
		var height: int = rng.randi_range(6, 16)
		image.fill_rect(Rect2i(x, bottom - height, 1, height), ROAD_GRASS)
	for slab: Rect2i in [ScreenLayout.BOARD, ScreenLayout.RESOLUTION_SLOT.grow(4)]:
		var rect := Rect2i(slab.position - ScreenLayout.BACKDROP_POSITION, slab.size)
		image.fill_rect(rect, ROAD_SLAB)
		_rect_outline(image, rect, OUTLINE)
	return image


# --- Outils de dessin ---------------------------------------------------------------------------------------


## Une image dessinée ligne par ligne : « . » transparent, les autres lettres selon `colors`.
static func _pixel_map(rows: Array, colors: Dictionary) -> Image:
	var first: String = rows[0]
	var image: Image = _blank(Vector2i(first.length(), rows.size()))
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != ".":
				image.set_pixel(x, y, colors.get(row[x], OUTLINE))
	return image


static func _blank(size: Vector2i) -> Image:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(CLEAR)
	return image


static func _rect_outline(image: Image, rect: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(rect.position, Vector2i(rect.size.x, 1)), color)
	image.fill_rect(Rect2i(rect.position.x, rect.end.y - 1, rect.size.x, 1), color)
	image.fill_rect(Rect2i(rect.position, Vector2i(1, rect.size.y)), color)
	image.fill_rect(Rect2i(rect.end.x - 1, rect.position.y, 1, rect.size.y), color)


## Un contour, puis une lumière en haut à gauche et une ombre en bas à droite, juste dedans.
static func _bevel(image: Image, rect: Rect2i, light: Color, shadow: Color, outline: Color) -> void:
	_rect_outline(image, rect, outline)
	var inner := rect.grow(-1)
	image.fill_rect(Rect2i(inner.position, Vector2i(inner.size.x, 1)), light)
	image.fill_rect(Rect2i(inner.position, Vector2i(1, inner.size.y)), light)
	image.fill_rect(Rect2i(inner.position.x, inner.end.y - 1, inner.size.x, 1), shadow)
	image.fill_rect(Rect2i(inner.end.x - 1, inner.position.y, 1, inner.size.y), shadow)


## Une case unie cernée de sombre.
static func _cell(image: Image, rect: Rect2i, color: Color) -> void:
	image.fill_rect(rect, color)
	_rect_outline(image, rect, OUTLINE)


static func _disc(image: Image, center: Vector2i, radius: int, color: Color, outline: Color) -> void:
	_disc_at(image, Vector2(center), float(radius) + 0.4, color, outline)


static func _disc_at(image: Image, center: Vector2, radius: float, color: Color, outline: Color) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			var distance: float = Vector2(x, y).distance_to(center)
			if distance <= radius - 1.0:
				image.set_pixel(x, y, color)
			elif distance <= radius:
				image.set_pixel(x, y, outline)


static func _ellipse(image: Image, center: Vector2i, radius_x: int, radius_y: int, color: Color, outline: Color) -> void:
	for y: int in range(center.y - radius_y, center.y + radius_y + 1):
		for x: int in range(center.x - radius_x, center.x + radius_x + 1):
			if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
				continue
			var normalized: float = pow((x - center.x) / float(radius_x), 2) + pow((y - center.y) / float(radius_y), 2)
			if normalized <= 0.7:
				image.set_pixel(x, y, color)
			elif normalized <= 1.0:
				image.set_pixel(x, y, outline)


## Un triangle pointe en haut, de cette demi-largeur.
static func _triangle(image: Image, center: Vector2i, half: int, color: Color, outline: Color) -> void:
	for row: int in range(0, half * 2):
		var y: int = center.y - half + row
		var width: int = row / 2
		for x: int in range(center.x - width, center.x + width + 1):
			if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
				continue
			var edge: bool = absi(x - center.x) == width or row == half * 2 - 1
			image.set_pixel(x, y, outline if edge else color)


static func _square(image: Image, center: Vector2i, half: int, color: Color, outline: Color) -> void:
	var rect := Rect2i(center - Vector2i(half, half), Vector2i(half * 2, half * 2))
	image.fill_rect(rect, color)
	_rect_outline(image, rect, outline)


## Un losange, comme une gemme.
static func _gem(image: Image, center: Vector2i, color: Color, half: int = 4) -> void:
	for dy: int in range(-half, half + 1):
		var width: int = half - absi(dy)
		for dx: int in range(-width, width + 1):
			var edge: bool = absi(dx) == width
			image.set_pixel(center.x + dx, center.y + dy, OUTLINE if edge else color)
