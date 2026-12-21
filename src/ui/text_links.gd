class_name TextLinks
extends Control
## Les liens d'un texte (T22) : les noms que son BBCode écrit entre `[url=lien]` et `[/url]` (la race et
## l'allégeance de la ligne du type d'une carte, CardText.kind_line).
##
## Le RichTextLabel reçoit le texte sans ces balises (set_source) : pour Godot, un lien se clique (la main
## du pointeur au survol, pour un clic qui ne mène à rien), se souligne d'un trait à demi transparent,
## 3 px sous la ligne de base, et ne redit pas quel lien est survolé quand le texte défile sous une souris
## immobile. Ce calque, posé sur le texte (un enfant du RichTextLabel, de sa taille), fait tout lui-même :
## - il retrouve chaque lien dans le texte mis en page, ligne par ligne (un nom coupé en fin de ligne a
##   un morceau sur chaque ligne) ;
## - il le souligne d'un pixel net, sur la grille : la dernière rangée de sa ligne de 11 px, un pixel
##   sous le pied des lettres ;
## - il dit quel lien est sous la souris (hovered, left), et réécrit ce nom plus clair par-dessus le
##   texte, au pixel près ;
## - il dit quel lien est cliqué (clicked, T29) : la fenêtre de ce nom reste ouverte jusqu'au prochain clic
##   ailleurs. Celui qu'on lui dit épinglé (set_pinned) reste clair comme sous la souris, et il dit où il
##   se trouve (anchor_of) chaque fois que les liens ont pu bouger (pieces_moved : un autre texte, le
##   défilement).
## Un lien caché par le défilement n'est ni souligné ni survolable. Le calque ne prend ni les clics, ni la
## molette : la souris va au texte, qui la lui passe.
##
## Au doigt (T30), rien ne se survole : un toucher sur un lien, ou un appui long, le clique (TouchGesture),
## et sa fenêtre reste ouverte ; un doigt qui glisse fait défiler le texte sans rien ouvrir. La souris que
## Godot imite avec le doigt est ignorée : son clic partirait dès l'appui, et son passage ouvrirait les
## fenêtres des noms que le texte fait défiler sous le doigt.

## La souris passe sur un lien : `link` (la valeur de `[url=...]`), le nom survolé, `anchor` et la souris,
## dans le repère de l'écran. `anchor` : le morceau survolé, haut de toute sa ligne du type au-dessus de
## lui (de la première ligne de son paragraphe qui se voit jusqu'à la sienne), qu'une fenêtre posée
## au-dessus ne cache pas.
signal hovered(link: String, shown_name: String, anchor: Rect2, mouse: Vector2)
## La souris a quitté le lien survolé.
signal left
## Un lien est cliqué (le bouton gauche), avec les mêmes arguments que hovered (T29).
signal clicked(link: String, shown_name: String, anchor: Rect2, mouse: Vector2)
## Les liens ont pu bouger : le texte a changé, ou sa taille, ou il a défilé.
signal pieces_moved

## Le trait de soulignement, sur la dernière rangée d'une ligne : la ligne de base est en rangée 9.
const UNDERLINE_ROW: int = PixelTheme.LINE_HEIGHT - 1
const UNDERLINE_HEIGHT: int = 1
## m5x7 laisse un pixel vide après chaque lettre : le trait s'arrête au pied de la dernière, comme il
## commence à celui de la première.
const LETTER_SPACING: int = 1
## Pas de souris au-dessus du texte.
const NO_MOUSE: Vector2 = Vector2(-1.0e9, -1.0e9)


## Un morceau de lien : la partie d'un nom sur une ligne du texte. `rect` est dans le repère du contenu
## du texte (sans le défilement) : la largeur des lettres, la hauteur de la ligne. `paragraph_top` : le
## haut de son paragraphe (la ligne du type, coupée ou non), dans le même repère.
class Piece:
	extends RefCounted
	## Le rang du lien dans le texte : les morceaux d'un même nom ont le même.
	var index: int
	var link: String
	var shown_name: String
	var text: String
	var rect: Rect2i
	var paragraph_top: int

	func _init(
		link_index: int, link_value: String, link_name: String, piece_text: String, piece_rect: Rect2i, top: int
	) -> void:
		index = link_index
		link = link_value
		shown_name = link_name
		text = piece_text
		rect = piece_rect
		paragraph_top = top


static var _pattern: RegEx = null
static var _tags: RegEx = null

var _text: RichTextLabel
## Le texte avec ses liens (BBCode) ; le RichTextLabel en a la version sans balises de lien.
var _source: String = ""
var _pieces: Array[Piece] = []
var _hovered_index: int = -1
var _hovered_piece: Piece = null
var _mouse: Vector2 = NO_MOUSE
## Le lien épinglé (T29) : sa fenêtre reste ouverte, son nom reste clair ; "" s'il n'y en a pas.
var _pinned_link: String = ""
## Le doigt sur le texte (T30).
var _touch: TouchGesture


func _init(text: RichTextLabel) -> void:
	_text = text
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch = TouchGesture.new(_text)
	_touch.tapped.connect(click_at)
	_touch.long_pressed.connect(click_at)
	_text.gui_input.connect(_on_text_input)
	_text.mouse_exited.connect(forget_mouse)
	_text.visibility_changed.connect(forget_mouse)
	_text.resized.connect(refresh)
	_text.get_v_scroll_bar().value_changed.connect(_on_scrolled)


## Le texte à montrer (BBCode), avec ses liens : le RichTextLabel le reçoit sans leurs balises. Les liens
## se retrouvent au prochain refresh, une fois le texte placé (le défilement remis en haut).
func set_source(bbcode: String) -> void:
	_source = bbcode
	_text.text = without_links(bbcode)


## Le texte montré, avec ses liens (BBCode).
func source() -> String:
	return _source


## Ce texte (BBCode) sans ses balises de lien, les noms restant dans leurs couleurs.
static func without_links(bbcode: String) -> String:
	if _tags == null:
		_tags = RegEx.new()
		_tags.compile("\\[url=[^\\]]*\\]|\\[/url\\]")
	return _tags.sub(bbcode, "", true)


## Le texte a changé (ou sa largeur) : les liens se retrouvent, et celui sous la souris aussi.
func refresh() -> void:
	_pieces = _find_pieces()
	_update_hover()
	pieces_moved.emit()


## Tous les morceaux de liens du texte, même ceux que le défilement cache.
func pieces() -> Array[Piece]:
	return _pieces


## Ce morceau, à l'endroit où il se voit dans le texte (le défilement compris).
func shown_rect(piece: Piece) -> Rect2i:
	return Rect2i(piece.rect.position - Vector2i(0, _scroll()), piece.rect.size)


## Le morceau se voit en entier : sa ligne n'est pas cachée par le défilement.
func is_shown(piece: Piece) -> bool:
	var rect: Rect2i = shown_rect(piece)
	return rect.position.y >= 0 and rect.end.y <= int(_text.size.y)


## Le lien survolé (la valeur de `[url=...]`), ou "".
func hovered_link() -> String:
	return _hovered_piece.link if _hovered_piece != null else ""


## La souris, à ce point du texte (dans son repère) : le lien dessous devient le lien survolé.
func hover_at(point: Vector2) -> void:
	_mouse = point
	_update_hover()


## La souris a quitté le texte : plus aucun lien survolé.
func forget_mouse() -> void:
	_mouse = NO_MOUSE
	_update_hover()


## Redit le lien sous la souris (hovered), s'il y en a un : sa fenêtre, fermée par autre chose que la
## souris, se rouvre.
func repeat_hover() -> void:
	var piece: Piece = _hovered_piece
	if piece != null:
		hovered.emit(piece.link, piece.shown_name, _anchor(piece), _text.get_global_rect().position + _mouse)


## T29 : ce lien (la valeur de `[url=...]`) est épinglé, sa fenêtre reste ouverte ; "" : aucun.
func set_pinned(link: String) -> void:
	_pinned_link = link
	queue_redraw()


func pinned_link() -> String:
	return _pinned_link


## Où se voit ce lien (la valeur de `[url=...]` et le nom montré) : comme `anchor` de hovered, son premier
## morceau qui se voit, haut de sa ligne du type au-dessus de lui, dans le repère de l'écran. Un rectangle
## vide s'il ne se voit pas (absent du texte, ou caché par le défilement).
func anchor_of(link: String, shown_name: String) -> Rect2:
	for piece: Piece in _pieces:
		if piece.link == link and piece.shown_name == shown_name and is_shown(piece):
			return _anchor(piece)
	return Rect2()


## Le lien de ce morceau est sous la souris, ou épinglé : son nom et son trait sont plus clairs.
func is_lit(piece: Piece) -> bool:
	return piece.index == _hovered_index or (_pinned_link != "" and piece.link == _pinned_link)


## La couleur du trait sous ce morceau : plus clair quand son lien est survolé ou épinglé.
func underline_color(piece: Piece) -> Color:
	return PixelTheme.LINK_UNDERLINE_HOVER if is_lit(piece) else PixelTheme.LINK_UNDERLINE


## La couleur des lettres de ce morceau : celle du texte au repos, plus claire quand son lien est survolé
## ou épinglé.
func text_color(piece: Piece) -> Color:
	return PixelTheme.LINK_HOVER if is_lit(piece) else PixelTheme.LINK


## Le trait sous ce morceau, dans le repère du texte : un pixel de haut, de la première lettre à la
## dernière.
func underline_rect(piece: Piece) -> Rect2i:
	var rect: Rect2i = shown_rect(piece)
	var width: int = maxi(1, rect.size.x - LETTER_SPACING)
	return Rect2i(rect.position.x, rect.position.y + UNDERLINE_ROW, width, UNDERLINE_HEIGHT)


func _draw() -> void:
	var font: Font = PixelTheme.body_font()
	var ascent: float = font.get_ascent(PixelTheme.BODY_FONT_SIZE)
	for piece: Piece in _pieces:
		if not is_shown(piece):
			continue
		# Le nom d'abord, le trait ensuite : sur le trait, la queue du « p » reste couverte, comme au repos.
		if is_lit(piece):
			var baseline := Vector2(shown_rect(piece).position) + Vector2(0, ascent)
			draw_string(font, baseline, piece.text, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelTheme.BODY_FONT_SIZE, text_color(piece))
		draw_rect(Rect2(underline_rect(piece)), underline_color(piece))


func _on_text_input(event: InputEvent) -> void:
	if _touch.handle(event) or TouchGesture.is_emulated(event):
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		hover_at(motion.position)
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		click_at(click.position)


## Un clic à ce point du texte (dans son repère) : le lien dessous, s'il se voit, est cliqué (clicked).
func click_at(point: Vector2) -> void:
	var piece: Piece = _shown_piece_at(point)
	if piece != null:
		clicked.emit(piece.link, piece.shown_name, _anchor(piece), _text.get_global_rect().position + point)


func _on_scrolled(_value: float) -> void:
	_update_hover()
	pieces_moved.emit()


## Le morceau qui se voit à ce point du texte (dans son repère), ou null.
func _shown_piece_at(point: Vector2) -> Piece:
	if point == NO_MOUSE:
		return null
	for piece: Piece in _pieces:
		if is_shown(piece) and Rect2(shown_rect(piece)).has_point(point):
			return piece
	return null


## Le morceau sous la souris, parmi ceux qui se voient, devient le survolé ; le dit s'il a changé.
func _update_hover() -> void:
	var found: Piece = _shown_piece_at(_mouse)
	var before: Piece = _hovered_piece
	_hovered_piece = found
	_hovered_index = found.index if found != null else -1
	queue_redraw()
	if found == null:
		if before != null:
			left.emit()
		return
	if before != null and before.index == found.index and before.rect == found.rect and before.text == found.text:
		return
	hovered.emit(found.link, found.shown_name, _anchor(found), _text.get_global_rect().position + _mouse)


## Le morceau, haut de toute sa ligne du type au-dessus de lui (de la première ligne de son paragraphe
## qui se voit jusqu'à la sienne), dans le repère de l'écran : une fenêtre posée au-dessus ne la cache pas.
func _anchor(piece: Piece) -> Rect2:
	var origin: Vector2 = _text.get_global_rect().position
	var line: Rect2i = shown_rect(piece)
	var top: int = clampi(piece.paragraph_top - _scroll(), 0, line.position.y)
	return Rect2(origin + Vector2(line.position.x, top), Vector2(line.size.x, line.end.y - top))


## Les morceaux de chaque lien du texte : ses lettres, ligne par ligne, telles que le texte les a mises
## en page (TextServer, la police du texte : ses largeurs sont des pixels entiers).
func _find_pieces() -> Array[Piece]:
	var found: Array[Piece] = []
	var bbcode: String = _source
	if not bbcode.contains("[url="):
		return found
	var parsed: String = _text.get_parsed_text()
	var matches: Array[RegExMatch] = _link_pattern().search_all(bbcode)
	for index: int in matches.size():
		var start: int = CardText.plain(bbcode.substr(0, matches[index].get_start())).length()
		var shown_name: String = CardText.plain(matches[index].get_string(2))
		if shown_name == "" or parsed.substr(start, shown_name.length()) != shown_name:
			continue
		var piece_start: int = start
		var line: int = _text.get_character_line(start)
		for position: int in range(start + 1, start + shown_name.length() + 1):
			var next_line: int = _text.get_character_line(position) if position < start + shown_name.length() else -1
			if next_line == line:
				continue
			var piece: Piece = _piece(index, matches[index].get_string(1), shown_name, parsed, piece_start, position, line)
			if piece != null:
				found.append(piece)
			piece_start = position
			line = next_line
	return found


## Le morceau d'un lien entre ces deux caractères, sur cette ligne, sans les espaces de ses bords (une
## espace en fin de ligne ne se dessine pas).
func _piece(index: int, link: String, shown_name: String, parsed: String, from: int, to: int, line: int) -> Piece:
	var piece_text: String = parsed.substr(from, to - from)
	var leading: int = piece_text.length() - piece_text.lstrip(" ").length()
	piece_text = piece_text.strip_edges()
	if piece_text == "":
		return null
	var line_start: int = _text.get_line_range(line).x
	var left_text: String = parsed.substr(line_start, from + leading - line_start)
	var x: int = roundi(PixelTheme.text_width(left_text)) if left_text != "" else 0
	var top: int = roundi(_text.get_line_offset(line))
	var width: int = roundi(PixelTheme.text_width(piece_text))
	var paragraph_top: int = roundi(_text.get_paragraph_offset(_text.get_character_paragraph(from)))
	var rect := Rect2i(x, top, width, PixelTheme.LINE_HEIGHT)
	return Piece.new(index, link, shown_name, piece_text, rect, paragraph_top)


func _scroll() -> int:
	return roundi(_text.get_v_scroll_bar().value)


static func _link_pattern() -> RegEx:
	if _pattern == null:
		_pattern = RegEx.new()
		_pattern.compile("\\[url=([^\\]]*)\\](.*?)\\[/url\\]")
	return _pattern
