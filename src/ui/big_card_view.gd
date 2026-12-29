class_name BigCardView
extends Control
## Une carte zoomée 120×168 : dans le panneau de droite, la carte survolée ; dans la fenêtre du Grand-Duc,
## les cartes à remettre sur le deck. Elle suit l'anatomie de la bible (docs/ART.md section 6, T21) : le
## cadre du genre de la carte, la grande illustration (pour un commandant : le fond du portrait, puis son
## portrait 64×64 centré et posé en bas), le coût en haut à gauche, les PV en haut à droite, le nom entre
## les deux, le type et la race sur une ligne ou deux, l'Attaque et la Défense dans un cartouche en bas à
## gauche, la Portée dans un cartouche en bas à droite, et les marqueurs de statut en bas à gauche de
## l'illustration.
##
## Sur deux lignes de type, la carte prend la variante _2lignes de son cadre : la fenêtre de l'illustration
## y perd 4 px et l'image 112×96 est rognée par le bas (jamais réduite), le bandeau du bas en perd 8.
##
## Les marqueurs du poison et de l'hémorragie s'animent (des images dessinées d'avance, posées au pixel
## près) au rythme de AnimationSettings.STATUS_CYCLES, à l'échelle de temps de la file d'animations : à
## l'échelle 0, ils restent sur leur première image. La carte ne se redessine que quand une image change,
## et ne compte le temps que quand elle montre un statut animé.
##
## T29 : une carte de la fenêtre du Grand-Duc verrouillée dans le panneau de droite a un liseré clair d'un
## pixel autour d'elle, au-delà de sa surbrillance (set_locked).
##
## T30, au doigt (TouchGesture), comme une mini-carte : un toucher est un clic (quand le doigt se lève), un
## appui long n'est qu'un appui long (long_pressed) ; le clic de la souris imitée par le doigt est ignoré.

signal clicked(view: BigCardView)
signal hovered(view: BigCardView)
## Un doigt est resté posé sur la carte sans glisser (T30).
signal long_pressed(view: BigCardView)

enum Mode { EMPTY, CARD, COMMANDER }

## Le nom d'un commandant tient dans le bandeau du nom ; son titre, après la virgule, va dans celui du
## type (« Torita » / « Shogun Kaeru »).
const COMMANDER_NAME_SEPARATOR: String = ", "
## Le contour d'une carte zoomée absente : la place reste marquée.
const EMPTY_COLOR: Color = PixelTheme.PANEL_LIGHT
## Les stats de chaque cartouche, de gauche à droite : le double à gauche, le simple à droite (la Portée).
## Un artéfact n'a que sa Défense, dans un cartouche simple à gauche.
const DOUBLE_STATS: Array[CardFace.Stat] = [CardFace.Stat.ATTACK, CardFace.Stat.DEFENSE]
const RIGHT_STATS: Array[CardFace.Stat] = [CardFace.Stat.RANGE]
## Le liseré du verrou (T29) : à tant de pixels autour de la carte, au-delà de sa surbrillance (2 px).
const LOCK_OUTLINE_GROW: int = 3

var key: String = ""
var card: CardInstance = null
var commander: Commander = null
var mode: Mode = Mode.EMPTY
## La file d'animations de l'écran : les marqueurs de statut suivent son échelle de temps. Sans file,
## l'échelle par défaut (AnimationSettings.TIME_SCALE).
var animation_queue: AnimationQueue = null
var _glossary: CardGlossary
var _face: CardFace = null
var _people: String = ImageLibrary.NEUTRAL
var _kind: ScreenLayout.CardKind = ScreenLayout.CardKind.CARD
var _two_lines: bool = false
var _commander_line: Board.Line = Board.Line.FRONT
var _name_line: ScrollingLine
var _type_lines: Array[ScrollingLine] = []
var _highlight: CardView.Highlight = CardView.Highlight.NONE
var _badge: String = ""
var _locked: bool = false
## Le temps des marqueurs animés : le pas en cours, et le temps passé dans ce pas.
var _status_tick: int = 0
var _status_clock: float = 0.0
## Le doigt posé sur la carte (T30).
var _touch: TouchGesture


func _init(glossary: CardGlossary) -> void:
	_glossary = glossary
	custom_minimum_size = ScreenLayout.BIG_CARD_SIZE
	size = ScreenLayout.BIG_CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS
	_name_line = _band(ScreenLayout.big_name_text(ScreenLayout.CardKind.CARD), false)
	for index: int in 2:
		_type_lines.append(_band(ScreenLayout.big_type_line(index, true), true))
	set_process(false)
	_touch = TouchGesture.new(self)
	_touch.tapped.connect(func(_where: Vector2) -> void: clicked.emit(self))
	_touch.long_pressed.connect(func(_where: Vector2) -> void: long_pressed.emit(self))
	gui_input.connect(_on_gui_input)
	mouse_entered.connect(func() -> void: hovered.emit(self))


## `shown_face`, s'il est donné, remplace la face lue dans le moteur : celle que montre l'écran pendant
## les animations (DisplayFrame, T15).
func show_card(game: Match, shown: CardInstance, owner_index: int, in_play: bool, shown_face: CardFace = null) -> void:
	mode = Mode.CARD
	card = shown
	commander = null
	_face = shown_face if shown_face != null else CardFace.of(game, shown, owner_index, in_play, _glossary)
	_people = _face.people
	var type_and_race: Array[String] = CardText.type_and_race(shown)
	_show_texts(_face.kind, shown.data.display_name, CardText.band_lines(type_and_race[0], type_and_race[1], type_width()))
	_update_status_clock()
	queue_redraw()


## Un commandant : son nom, et son titre dans le bandeau du type (sur deux lignes s'il le faut, coupé entre
## ses mots) ; son cadre dit déjà que c'est un commandant.
func show_commander(shown: Commander, line: Board.Line, owner_index: int) -> void:
	mode = Mode.COMMANDER
	card = null
	commander = shown
	_commander_line = line
	_face = null
	_people = ImageLibrary.people_of_player(owner_index)
	var parts: PackedStringArray = shown.data.display_name.split(COMMANDER_NAME_SEPARATOR, true, 1)
	var title: String = parts[1] if parts.size() > 1 else "Commandant"
	_show_texts(ScreenLayout.CardKind.COMMANDER, parts[0], CardText.band_lines(title, "", type_width()))
	_update_status_clock()
	queue_redraw()


## Plus de carte : la place reste marquée d'un contour.
func clear() -> void:
	mode = Mode.EMPTY
	card = null
	commander = null
	_face = null
	var no_type: Array[String] = [""]
	_show_texts(ScreenLayout.CardKind.CARD, "", no_type)
	_update_status_clock()
	queue_redraw()


func set_highlight(highlight: CardView.Highlight) -> void:
	_highlight = highlight
	queue_redraw()


func set_badge(text: String) -> void:
	_badge = text
	queue_redraw()


## T29 : la carte est verrouillée dans le panneau de droite (le liseré clair), ou ne l'est plus.
func set_locked(locked: bool) -> void:
	if locked != _locked:
		_locked = locked
		queue_redraw()


## Le liseré du verrou se dessine : la vue est verrouillée et montre une carte.
func shows_lock() -> bool:
	return _locked and mode != Mode.EMPTY


func badge() -> String:
	return _badge


func name_text() -> String:
	return _name_line.text


## Le type et la race, tels qu'ils s'affichent : une ligne, ou deux séparées d'un saut de ligne.
func type_text() -> String:
	return "\n".join(type_lines())


func type_lines() -> Array[String]:
	var shown: Array[String] = []
	for line: ScrollingLine in _type_lines:
		if line.visible:
			shown.append(line.text)
	return shown


## Les lignes du nom et du type, pour vérifier qu'elles tiennent dans leurs bandeaux.
func name_line() -> ScrollingLine:
	return _name_line


func type_line_views() -> Array[ScrollingLine]:
	return _type_lines.duplicate()


## La largeur d'une ligne du type où un texte tient sans défiler.
static func type_width() -> float:
	return ScreenLayout.big_type_line(0, false).size.x - 2 * ScrollingLine.MARGIN


func face() -> CardFace:
	return _face


## Le genre de la carte affichée, et si son type tient sur deux lignes : ce qui choisit son cadre.
func kind() -> ScreenLayout.CardKind:
	return _kind


func is_two_lines() -> bool:
	return _two_lines


## La teinte de toute la fenêtre de l'illustration : assombrie quand la carte ou le commandant est
## engagé (pour un commandant, le fond du portrait comme le portrait).
func illustration_tint() -> Color:
	var tapped: bool = (_face != null and _face.tapped) or (commander != null and commander.tapped)
	return CardView.TAPPED_ART if tapped else Color.WHITE


# --- Ce que la carte dessine, pour les tests ---------------------------------------------------------------


## Les cases du haut que la carte pose : le coût et les PV, s'ils sont là (repère de la carte).
func top_cells() -> Dictionary[String, Rect2i]:
	var cells: Dictionary[String, Rect2i] = {}
	if mode != Mode.CARD:
		return cells
	if _face.cost_text != "":
		cells["cout"] = ScreenLayout.BIG_COST
	if _face.stats.has(CardFace.Stat.HP):
		cells["pv"] = ScreenLayout.BIG_HP
	return cells


## Les cartouches que la carte pose, avec leurs stats, de gauche à droite.
func cartouches() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	if mode != Mode.CARD:
		return shown
	var left: Array[CardFace.Stat] = []
	for stat: CardFace.Stat in DOUBLE_STATS:
		if _face.stats.has(stat):
			left.append(stat)
	if not left.is_empty():
		var double: bool = left.size() > 1
		shown.append({"rect": ScreenLayout.big_cartouche(double, false, _two_lines), "double": double, "stats": left})
	var right: Array[CardFace.Stat] = []
	for stat: CardFace.Stat in RIGHT_STATS:
		if _face.stats.has(stat):
			right.append(stat)
	if not right.is_empty():
		shown.append({"rect": ScreenLayout.big_cartouche(false, true, _two_lines), "double": false, "stats": right})
	return shown


## La fenêtre de l'illustration, et la partie de l'image 112×96 qui s'y voit (rognée par le bas).
func art_rect() -> Rect2i:
	return ScreenLayout.big_art(_two_lines)


func art_source() -> Rect2i:
	return Rect2i(Vector2i.ZERO, art_rect().size)


## Les marqueurs de statut affichés, dans l'ordre : poison, hémorragie, engagée, vol.
func status_markers() -> Array[String]:
	if mode == Mode.CARD:
		return _face.status_icons.duplicate()
	if mode == Mode.COMMANDER and commander.tapped:
		return [CardFace.TAPPED_ICON]
	return []


func status_rect(index: int) -> Rect2i:
	return ScreenLayout.big_status(index, _two_lines)


## L'image du marqueur de ce statut en ce moment, et la partie de sa planche qui se dessine.
func status_frame(status_name: String) -> int:
	var cycle: Array = AnimationSettings.STATUS_CYCLES.get(status_name, [0])
	if _time_scale() <= 0.0:
		return cycle[0]
	return cycle[_status_tick % cycle.size()]


func status_source(status_name: String) -> Rect2i:
	var marker: Vector2i = ScreenLayout.STATUS_MARKER_SIZE
	return Rect2i(Vector2i(status_frame(status_name) * marker.x, 0), marker)


# --- Dessin -------------------------------------------------------------------------------------------------


## Une ligne qui défile dans ce rectangle. Le nom s'écrit en sombre sur un bandeau clair, sans contour ;
## le type en clair, cerné de sombre (`outlined`).
func _band(rect: Rect2i, outlined: bool) -> ScrollingLine:
	var line := ScrollingLine.new()
	line.outlined = outlined
	_place(line, rect)
	add_child(line)
	return line


static func _place(line: ScrollingLine, rect: Rect2i) -> void:
	line.position = Vector2(rect.position)
	line.size = Vector2(rect.size)


## Le nom dans le bandeau de ce genre, le type sur une ligne ou deux.
func _show_texts(shown_kind: ScreenLayout.CardKind, card_name: String, lines: Array[String]) -> void:
	_kind = shown_kind
	_two_lines = lines.size() > 1
	_place(_name_line, ScreenLayout.big_name_text(shown_kind))
	_name_line.show_text(card_name, PixelTheme.NAME_TEXT)
	for index: int in _type_lines.size():
		var line: ScrollingLine = _type_lines[index]
		_place(line, ScreenLayout.big_type_line(index, _two_lines))
		line.visible = index < lines.size()
		line.show_text(lines[index] if index < lines.size() else "", PixelTheme.TYPE_TEXT)


func _draw() -> void:
	match mode:
		Mode.EMPTY:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1), EMPTY_COLOR, false, 1.0)
		Mode.CARD:
			_draw_card()
		Mode.COMMANDER:
			_draw_commander()
	_draw_status_markers()
	var width: int = CardView.HIGHLIGHT_WIDTHS[_highlight]
	for step: int in width:
		draw_rect(Rect2(Vector2.ZERO, size).grow(step + 1), CardView.HIGHLIGHT_COLORS[_highlight], false, 1.0)
	if shows_lock():
		draw_rect(Rect2(Vector2.ZERO, size).grow(LOCK_OUTLINE_GROW), PixelTheme.LOCKED, false, 1.0)
	if _badge != "":
		var rect := Rect2(Vector2(ScreenLayout.BIG_COST.position), Vector2(ScreenLayout.BIG_COST.size))
		draw_rect(rect, PixelTheme.SELECTED)
		draw_rect(rect, PixelTheme.OUTLINE, false, 1.0)
		PixelTheme.draw_centered_text(self, rect, _badge, PixelTheme.TEXT)


## Le cadre, l'illustration rognée, puis le coût, les PV et les cartouches des stats.
func _draw_card() -> void:
	draw_texture(ImageLibrary.card_frame(_face.people, _kind, true, _two_lines), Vector2.ZERO)
	var art: Texture2D = ImageLibrary.card_art(card.data.id, _face.people, card.data.card_type)
	draw_texture_rect_region(art, _rect(art_rect()), _rect(art_source()), illustration_tint())
	var cells: Dictionary[String, Rect2i] = top_cells()
	if cells.has("cout"):
		draw_texture(ImageLibrary.cost_cell(true), Vector2(ScreenLayout.BIG_COST.position))
		_draw_number(ScreenLayout.BIG_COST, _face.cost_text, PixelTheme.STAT_NORMAL)
	if cells.has("pv"):
		draw_texture(ImageLibrary.zoom_hp_cell(), Vector2(ScreenLayout.BIG_HP.position))
		_draw_number(ScreenLayout.BIG_HP, _face.stat_text(CardFace.Stat.HP), _face.colors[CardFace.Stat.HP])
	for shown: Dictionary in cartouches():
		var rect: Rect2i = shown["rect"]
		draw_texture(ImageLibrary.cartouche(_face.people, shown["double"]), Vector2(rect.position))
		var stats: Array[CardFace.Stat] = shown["stats"]
		for slot: int in stats.size():
			_draw_slot(rect, slot, stats[slot])


## Une stat d'un cartouche : son icône 8×8, puis sa pastille 16×16 et son chiffre.
func _draw_slot(cartouche: Rect2i, slot: int, stat: CardFace.Stat) -> void:
	var stat_name: String = CardFace.STAT_ICONS[stat]
	draw_texture(ImageLibrary.icon(stat_name), Vector2(ScreenLayout.big_slot_icon(cartouche, slot).position))
	var badge_rect: Rect2i = ScreenLayout.big_slot_badge(cartouche, slot)
	draw_texture(ImageLibrary.zoom_badge(stat_name, _face.people), Vector2(badge_rect.position))
	_draw_number(badge_rect, _face.stat_text(stat), _face.colors[stat])


func _draw_number(cell: Rect2i, text: String, color: Color) -> void:
	var card_rect := Rect2i(Vector2i.ZERO, ScreenLayout.BIG_CARD_SIZE)
	var fitted: Rect2i = ScreenLayout.fit_number(cell, int(PixelTheme.text_width(text)), card_rect)
	PixelTheme.draw_centered_text(self, _rect(fitted), text, color)


func _draw_commander() -> void:
	_draw_commander_art()
	# T44 : l'effet de sa ligne coûte des ressources (un héros) : la case du coût, dans le coin de
	# l'illustration (le bandeau du nom d'un commandant va d'un bord à l'autre).
	var cost: int = commander_cost()
	if cost > 0:
		var cell: Rect2i = commander_cost_rect()
		draw_texture(ImageLibrary.cost_cell(true), Vector2(cell.position))
		_draw_number(cell, str(cost), PixelTheme.STAT_NORMAL)


## T44 : les ressources que coûte l'effet du commandant affiché, sur la ligne où il se tient ; 0 sinon.
func commander_cost() -> int:
	if mode != Mode.COMMANDER or commander == null:
		return 0
	return CardText.commander_cost(commander.data, _commander_line)


## T44 : la case du coût d'un commandant, dans le coin haut gauche de son illustration.
func commander_cost_rect() -> Rect2i:
	return Rect2i(art_rect().position + ScreenLayout.BIG_COMMANDER_COST_INSET, ScreenLayout.BIG_COST.size)


func _draw_commander_art() -> void:
	draw_texture(ImageLibrary.card_frame(_people, ScreenLayout.CardKind.COMMANDER, true, _two_lines), Vector2.ZERO)
	var window: Rect2 = _rect(art_rect())
	var tint: Color = illustration_tint()
	var scene: Texture2D = ImageLibrary.commander_illustration(commander.data.id)
	if scene != null:                    # T26 : le commandant dans son décor, rogné comme une illustration
		draw_texture_rect_region(scene, window, _rect(art_source()), tint)
		return
	draw_texture_rect_region(ImageLibrary.portrait_backdrop(_people), window, _rect(art_source()), tint)
	var portrait: Texture2D = ImageLibrary.portrait(commander.data.id, _people)
	var portrait_size := Vector2(ScreenLayout.PORTRAIT_SIZE)
	var portrait_position := Vector2(
		window.position.x + floorf((window.size.x - portrait_size.x) / 2.0), window.end.y - portrait_size.y
	)
	draw_texture_rect(portrait, Rect2(portrait_position, portrait_size), false, tint)


## Les marqueurs de statut, chacun sur l'image du moment de sa planche.
func _draw_status_markers() -> void:
	var markers: Array[String] = status_markers()
	for index: int in markers.size():
		var sheet: Texture2D = ImageLibrary.status_sheet(markers[index])
		draw_texture_rect_region(sheet, _rect(status_rect(index)), _rect(status_source(markers[index])))


static func _rect(rect: Rect2i) -> Rect2:
	return Rect2(Vector2(rect.position), Vector2(rect.size))


# --- Le temps des marqueurs animés --------------------------------------------------------------------------


func _time_scale() -> float:
	return animation_queue.time_scale if animation_queue != null else AnimationSettings.TIME_SCALE


## Vrai si un marqueur affiché s'anime.
func has_animated_status() -> bool:
	for marker: String in status_markers():
		var cycle: Array = AnimationSettings.STATUS_CYCLES.get(marker, [0])
		if cycle.size() > 1:
			return true
	return false


## La carte ne compte le temps que si elle montre un statut animé et que le temps s'écoule ; elle reprend
## où elle en était quand la même carte se remontre (l'écran la remontre à chaque état du match).
func _update_status_clock() -> void:
	var running: bool = has_animated_status() and _time_scale() > 0.0
	if not running:
		_status_tick = 0
		_status_clock = 0.0
	set_process(running)


func _process(delta: float) -> void:
	var scale: float = _time_scale()
	if scale <= 0.0 or not has_animated_status():
		_update_status_clock()
		queue_redraw()
		return
	var tick: float = AnimationSettings.STATUS_TICK_SECONDS * scale
	_status_clock += delta
	if _status_clock < tick:
		return
	var before: Array[int] = _shown_frames()
	var steps: int = floori(_status_clock / tick)
	_status_clock -= steps * tick
	_status_tick += steps
	if _shown_frames() != before:
		queue_redraw()


func _shown_frames() -> Array[int]:
	var frames: Array[int] = []
	for marker: String in status_markers():
		frames.append(status_frame(marker))
	return frames


## Le clic de la souris part à l'appui ; celui du doigt, quand il se lève (T30).
func _on_gui_input(event: InputEvent) -> void:
	if _touch.handle(event) or TouchGesture.is_emulated(event):
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()
