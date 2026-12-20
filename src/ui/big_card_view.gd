class_name BigCardView
extends Control
## Une carte zoomée 120×168 (gabarit) : dans le panneau de droite, la carte survolée ; dans la fenêtre
## du Grand-Duc, les cartes à remettre sur le deck. Elle suit le contrat des cartes : le cadre, la grande
## illustration (pour un commandant : le fond du portrait, puis son portrait 64×64 centré et posé en
## bas), puis le coût, le nom, le type et les pastilles des stats (Att., Déf., PV, Portée).

signal clicked(view: BigCardView)
signal hovered(view: BigCardView)

enum Mode { EMPTY, CARD, COMMANDER }

## Le nom d'un commandant tient dans le bandeau du nom ; son titre, après la virgule, va dans celui du
## type (« Tritus » / « Général Batracien »).
const COMMANDER_NAME_SEPARATOR: String = ", "
## Le contour d'une carte zoomée absente : la place reste marquée.
const EMPTY_COLOR: Color = PixelTheme.PANEL_LIGHT

var key: String = ""
var card: CardInstance = null
var commander: Commander = null
var mode: Mode = Mode.EMPTY
var _glossary: CardGlossary
var _face: CardFace = null
var _people: String = ImageLibrary.NEUTRAL
var _commander_line: Board.Line = Board.Line.FRONT
var _name_line: ScrollingLine
var _type_line: ScrollingLine
var _highlight: CardView.Highlight = CardView.Highlight.NONE
var _badge: String = ""


func _init(glossary: CardGlossary) -> void:
	_glossary = glossary
	custom_minimum_size = ScreenLayout.BIG_CARD_SIZE
	size = ScreenLayout.BIG_CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS
	_name_line = _band(ScreenLayout.BIG_NAME_TEXT, false)
	_type_line = _band(ScreenLayout.BIG_TYPE.grow_individual(-1, 0, -1, 0), true)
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
	_name_line.show_text(shown.data.display_name, PixelTheme.NAME_TEXT)
	_type_line.show_text(CardText.type_band(shown), PixelTheme.TYPE_TEXT)
	queue_redraw()


func show_commander(shown: Commander, line: Board.Line, owner_index: int) -> void:
	mode = Mode.COMMANDER
	card = null
	commander = shown
	_commander_line = line
	_face = null
	_people = ImageLibrary.people_of_player(owner_index)
	var parts: PackedStringArray = shown.data.display_name.split(COMMANDER_NAME_SEPARATOR, true, 1)
	_name_line.show_text(parts[0], PixelTheme.NAME_TEXT)
	_type_line.show_text(parts[1] if parts.size() > 1 else "Commandant", PixelTheme.TYPE_TEXT)
	queue_redraw()


## Plus de carte : la place reste marquée d'un contour.
func clear() -> void:
	mode = Mode.EMPTY
	card = null
	commander = null
	_face = null
	_name_line.show_text("")
	_type_line.show_text("")
	queue_redraw()


func set_highlight(highlight: CardView.Highlight) -> void:
	_highlight = highlight
	queue_redraw()


func set_badge(text: String) -> void:
	_badge = text
	queue_redraw()


func badge() -> String:
	return _badge


func name_text() -> String:
	return _name_line.text


func type_text() -> String:
	return _type_line.text


func face() -> CardFace:
	return _face


## La teinte de toute la fenêtre de l'illustration : assombrie quand la carte ou le commandant est
## engagé (pour un commandant, le fond du portrait comme le portrait).
func illustration_tint() -> Color:
	var tapped: bool = (_face != null and _face.tapped) or (commander != null and commander.tapped)
	return CardView.TAPPED_ART if tapped else Color.WHITE


## Une ligne qui défile dans ce rectangle. Le nom s'écrit en sombre sur un bandeau clair, sans contour ;
## le type en clair, cerné de sombre (`outlined`).
func _band(rect: Rect2i, outlined: bool) -> ScrollingLine:
	var line := ScrollingLine.new()
	line.outlined = outlined
	line.position = Vector2(rect.position)
	line.size = Vector2(rect.size)
	add_child(line)
	return line


func _draw() -> void:
	match mode:
		Mode.EMPTY:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1), EMPTY_COLOR, false, 1.0)
		Mode.CARD:
			_draw_card()
		Mode.COMMANDER:
			_draw_commander()
	var width: int = CardView.HIGHLIGHT_WIDTHS[_highlight]
	for step: int in width:
		draw_rect(Rect2(Vector2.ZERO, size).grow(step + 1), CardView.HIGHLIGHT_COLORS[_highlight], false, 1.0)
	if _badge != "":
		var rect := Rect2(Vector2(ScreenLayout.BIG_COST.position), Vector2(ScreenLayout.BIG_COST.size))
		draw_rect(rect, PixelTheme.SELECTED)
		draw_rect(rect, PixelTheme.OUTLINE, false, 1.0)
		PixelTheme.draw_centered_text(self, rect, _badge, PixelTheme.TEXT)


func _draw_card() -> void:
	draw_texture(ImageLibrary.card_frame(_face.people, _face.is_spell, true), Vector2.ZERO)
	var art: Texture2D = ImageLibrary.card_art(card.data.id, _face.people, card.data.card_type)
	draw_texture_rect(art, _rect(ScreenLayout.BIG_ART), false, illustration_tint())
	if _face.cost_text != "":
		PixelTheme.draw_centered_text(self, _rect(ScreenLayout.BIG_COST), _face.cost_text, PixelTheme.STAT_NORMAL)
	var order: Array[CardFace.Stat] = [CardFace.Stat.ATTACK, CardFace.Stat.DEFENSE, CardFace.Stat.HP, CardFace.Stat.RANGE]
	for index: int in order.size():
		var stat: CardFace.Stat = order[index]
		if _face.stats.has(stat):
			_draw_badge(ScreenLayout.big_badge(index), stat)
		elif _face.missing_stats().has(stat):
			draw_texture(ImageLibrary.empty_badge(_face.people), Vector2(ScreenLayout.big_badge(index).position))
	for index: int in _face.status_icons.size():
		var position := Vector2(ScreenLayout.BIG_STATUS_ORIGIN + Vector2i(index * ScreenLayout.BIG_STATUS_STEP, 0))
		draw_texture(ImageLibrary.icon(_face.status_icons[index]), position)


## Une pastille 16×16 : son chiffre au milieu ; l'icône de la stat au-dessus, centrée, dans la bande
## unie du haut du bandeau des stats.
func _draw_badge(badge_rect: Rect2i, stat: CardFace.Stat) -> void:
	var rect: Rect2 = _rect(badge_rect)
	var icon_left: float = rect.position.x + floorf((rect.size.x - ScreenLayout.ICON_SIZE.x) / 2.0)
	draw_texture(ImageLibrary.icon(CardFace.STAT_ICONS[stat]), Vector2(icon_left, ScreenLayout.BIG_BADGE_ICON_TOP))
	PixelTheme.draw_centered_text(self, rect, _face.stat_text(stat), _face.colors[stat])


func _draw_commander() -> void:
	draw_texture(ImageLibrary.card_frame(_people, true, true), Vector2.ZERO)
	var art_rect: Rect2 = _rect(ScreenLayout.BIG_ART)
	var tint: Color = illustration_tint()
	draw_texture_rect(ImageLibrary.portrait_backdrop(_people), art_rect, false, tint)
	var portrait: Texture2D = ImageLibrary.portrait(commander.data.id, _people)
	var portrait_size := Vector2(ScreenLayout.PORTRAIT_SIZE)
	var portrait_position := Vector2(
		art_rect.position.x + floorf((art_rect.size.x - portrait_size.x) / 2.0), art_rect.end.y - portrait_size.y
	)
	draw_texture_rect(portrait, Rect2(portrait_position, portrait_size), false, tint)
	if commander.tapped:
		draw_texture(ImageLibrary.icon(CardFace.TAPPED_ICON), Vector2(ScreenLayout.BIG_STATUS_ORIGIN))


static func _rect(rect: Rect2i) -> Rect2:
	return Rect2(Vector2(rect.position), Vector2(rect.size))


func _on_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()
