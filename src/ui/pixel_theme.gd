class_name PixelTheme
extends RefCounted
## Les polices, les couleurs et le thème de l'interface en pixel art (T14, docs/ART.md section 9).
##
## Polices (data/fonts/, crédits dans data/fonts/CREDITS.md) :
## - le texte : m5x7, en 16 px (capitales de 7 px) ; monogram extended la complète pour les signes que
##   m5x7 n'a pas (’ … – — −) ;
## - les titres : Jacquard 12, en 21 px ou un multiple entier, pour les titres d'écran, la victoire et
##   la défaite seulement, jamais pour une petite étiquette.
## Elles sont importées sans anticrénelage, sans hinting et sans positionnement sous-pixel, et ne
## servent qu'à leur taille native ou à un multiple entier : chaque lettre tombe sur la grille.
##
## Les couleurs viennent de la palette, docs/art/praedoria.gpl.

const BODY_FONT_PATH: String = "res://data/fonts/m5x7.ttf"
const FALLBACK_FONT_PATH: String = "res://data/fonts/monogram-extended.ttf"
const TITLE_FONT_PATH: String = "res://data/fonts/Jacquard12-Regular.ttf"
const BODY_FONT_SIZE: int = 16
const TITLE_FONT_SIZE: int = 21
## Le grand titre de la fin du match : le double de la taille native.
const BIG_TITLE_FONT_SIZE: int = 42
## Les lignes de texte se suivent tous les 11 px : la police fait 13 px de haut, dont 2 px de marge
## au-dessus des accents. Un accent ne touche jamais le jambage de la ligne du dessus.
const BODY_SPACING_TOP: int = -2
const LINE_HEIGHT: int = 11
## La hauteur des capitales de m5x7 : elles commencent 2 px sous le haut d'une ligne.
const CAPITAL_HEIGHT: int = 7
const CAPITAL_TOP: int = 2

# --- Couleurs de la palette ------------------------------------------------------------------------

const OUTLINE: Color = Color8(14, 12, 22)
const OUTLINE_2: Color = Color8(20, 20, 26)
const OUTLINE_3: Color = Color8(30, 31, 42)
const TEXT: Color = Color8(240, 244, 248)
const TEXT_MUTED: Color = Color8(150, 154, 166)
const TEXT_DIM: Color = Color8(112, 124, 144)
const GOLD: Color = Color8(244, 206, 100)
const GOLD_LIGHT: Color = Color8(250, 220, 118)
const GOLD_DARK: Color = Color8(122, 80, 24)
const RED: Color = Color8(212, 82, 70)
const RED_DARK: Color = Color8(102, 24, 30)
const WATER: Color = Color8(128, 198, 236)
const WATER_DARK: Color = Color8(38, 72, 136)
const HP_GREEN: Color = Color8(116, 192, 94)
const PANEL: Color = Color8(20, 20, 26)
const PANEL_BORDER: Color = Color8(78, 82, 104)
const PANEL_LIGHT: Color = Color8(48, 50, 66)

## Un chiffre de stat : blanc à la valeur de la carte, doré au-dessus, rouge en dessous (une créature
## blessée, ou affaiblie).
const STAT_NORMAL: Color = Color8(250, 250, 244)
## Le nom d'une carte, sombre sur le bandeau clair du nom ; son type, clair sur le bandeau sombre du
## type (T18a).
const NAME_TEXT: Color = OUTLINE
const TYPE_TEXT: Color = Color8(198, 212, 200)
const STAT_RAISED: Color = GOLD_LIGHT
const STAT_LOWERED: Color = Color8(232, 168, 90)
const STAT_DAMAGED: Color = RED
## La surbrillance d'un élément cliquable, et d'un élément choisi.
const CLICKABLE: Color = GOLD
## T44 : le liseré de la marque du voleur, sur une créature qui volera un Butin.
const THIEF: Color = RED
const SELECTED: Color = WATER
## Le liseré de la carte verrouillée dans le panneau de droite (T29) : le blanc du texte, plus clair que
## le gris du survol.
const LOCKED: Color = TEXT
## Le message d'un clic qui ne mène à rien.
const NOTICE: Color = RED
## Un nom à survoler dans un texte (la race, l'allégeance : T22) : bleu, la seule couleur que les textes
## n'emploient pas encore (le blanc, le gris, l'or des titres, le rouge des statuts), souligné d'un pixel
## plus sombre ; plus clairs, le nom et son trait, quand la souris est dessus. Eau 4, Eau 3, Eau 5.
const LINK: Color = WATER
const LINK_UNDERLINE: Color = Color8(66, 126, 196)
const LINK_HOVER: Color = Color8(226, 250, 255)
const LINK_UNDERLINE_HOVER: Color = WATER
## Le voile des fenêtres.
const DIM: Color = Color(0.03, 0.03, 0.06, 0.72)

## Les huit voisins d'un pixel : le contour d'un texte se dessine à ces décalages.
const OUTLINE_OFFSETS: Array[Vector2] = [
	Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0),
	Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1),
]

## La pente de l'italique.
const ITALIC_SLANT: float = 0.2

static var _body: FontVariation = null
static var _italic: FontVariation = null
static var _title: Font = null
static var _theme: Theme = null


## La police du texte : m5x7, complétée par monogram extended, les lignes serrées à 11 px. Le secours
## est serré comme elle : une ligne qui contient un de ses signes (’ – …) fait aussi 11 px, et les lignes
## d'une boîte de texte restent sur leur grille.
static func body_font() -> Font:
	if _body == null:
		var fallback := FontVariation.new()
		fallback.base_font = load(FALLBACK_FONT_PATH) as Font
		fallback.spacing_top = BODY_SPACING_TOP
		_body = FontVariation.new()
		_body.base_font = load(BODY_FONT_PATH) as Font
		_body.fallbacks = [fallback]
		_body.spacing_top = BODY_SPACING_TOP
	return _body


static func title_font() -> Font:
	if _title == null:
		_title = load(TITLE_FONT_PATH) as Font
	return _title


## Le thème de tout l'écran : la police du texte, les boutons en cadre extensible 16×16, les
## ascenseurs fins, les textes sur fond sombre.
static func theme() -> Theme:
	if _theme == null:
		_theme = _build_theme()
	return _theme


## Un texte sur une ligne, à cette couleur, cerné d'un contour sombre d'un pixel : lisible sur
## n'importe quel fond (un chiffre de stat sur sa case, un nom sur le décor). `top_left` est le haut
## gauche de la ligne (11 px).
static func draw_outlined_text(
	canvas: CanvasItem, top_left: Vector2, text: String, color: Color, outline: Color = OUTLINE,
	font: Font = null, font_size: int = BODY_FONT_SIZE
) -> void:
	var used: Font = font if font != null else body_font()
	var baseline: Vector2 = top_left.floor() + Vector2(0, used.get_ascent(font_size))
	for offset: Vector2 in OUTLINE_OFFSETS:
		canvas.draw_string(used, baseline + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline)
	canvas.draw_string(used, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Un texte centré dans ce rectangle, capitales au milieu, cerné d'un contour sombre.
static func draw_centered_text(canvas: CanvasItem, rect: Rect2, text: String, color: Color) -> void:
	var width: float = text_width(text)
	var left: float = rect.position.x + floorf((rect.size.x - width) / 2.0)
	var top: float = rect.position.y + floorf((rect.size.y - CAPITAL_HEIGHT) / 2.0) - CAPITAL_TOP
	draw_outlined_text(canvas, Vector2(left, top), text, color)


static func text_width(text: String, font: Font = null, font_size: int = BODY_FONT_SIZE) -> float:
	var used: Font = font if font != null else body_font()
	return used.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## La hauteur d'un texte de la police du texte, coupé entre les mots à cette largeur (comme un Label).
static func wrapped_height(text: String, width: float) -> int:
	var paragraph := TextParagraph.new()
	paragraph.add_string(text, body_font(), BODY_FONT_SIZE)
	paragraph.width = width
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	return int(paragraph.get_size().y)


## La police du texte, penchée : la prédiction de l'Oracle. Les lettres restent sur la grille (sans
## anticrénelage), décalées d'un pixel toutes les quelques lignes.
static func italic_font() -> Font:
	if _italic == null:
		_italic = FontVariation.new()
		_italic.base_font = load(BODY_FONT_PATH) as Font
		_italic.fallbacks = [load(FALLBACK_FONT_PATH) as Font]
		_italic.spacing_top = BODY_SPACING_TOP
		_italic.variation_transform = Transform2D(Vector2(1.0, ITALIC_SLANT), Vector2(0.0, 1.0), Vector2.ZERO)
	return _italic


## Pose un contrôle à ce rectangle (dans le repère de son parent) : un bouton, une fenêtre du gabarit.
## Hors de l'arbre, un contrôle ne connaît pas encore le thème du jeu : sa taille se bornerait à celle
## de son texte dans la police par défaut, bien plus grande, et ne reviendrait plus. Il se repose donc
## à chaque changement de thème (son entrée dans l'arbre), une fois le thème du jeu appliqué.
static func place(control: Control, rect: Rect2i) -> void:
	control.position = Vector2(rect.position)
	control.size = Vector2(rect.size)
	# Des méthodes du contrôle, pas une fonction anonyme : s'il est libéré avant, rien n'est appelé.
	control.theme_changed.connect(control.set_position.bind(Vector2(rect.position), false), CONNECT_DEFERRED)
	control.theme_changed.connect(control.set_size.bind(Vector2(rect.size), false), CONNECT_DEFERRED)


## Un cadre plat d'un pixel, sur un fond uni : les boîtes de texte, les encadrés.
static func flat_box(background: Color = PANEL, border: Color = PANEL_BORDER, margin: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_content_margin_all(margin)
	style.anti_aliasing = false
	return style


## Le cadre extensible d'une fenêtre (source 24×24, coins 8×8 jamais étirés), avec cette marge
## intérieure.
static func window_box(margin: int = ScreenLayout.WINDOW_FRAME_CORNER) -> StyleBoxTexture:
	return _nine_slice(ImageLibrary.window_frame(), ScreenLayout.WINDOW_FRAME_CORNER, margin)


## Le panneau extensible des boîtes de texte (source 12×12, coins 4×4), avec cette marge intérieure.
static func text_panel_box(margin: int = 3) -> StyleBoxTexture:
	return _nine_slice(ImageLibrary.text_panel(), ScreenLayout.TEXT_PANEL_CORNER, margin)


## Le bandeau de phase extensible (source 32×12) : ses bouts à queue d'aronde ne s'étirent pas.
static func phase_band_box() -> StyleBoxTexture:
	var style: StyleBoxTexture = _nine_slice(ImageLibrary.phase_band(), ScreenLayout.PHASE_BAND_FRAME_EDGE, 0)
	style.texture_margin_left = ScreenLayout.PHASE_BAND_FRAME_END
	style.texture_margin_right = ScreenLayout.PHASE_BAND_FRAME_END
	return style


## Le cadre extensible d'un bouton (source 16×16, coins 4×4) dans cet état : normal, survol, appuye,
## desactive.
static func button_box(state: String) -> StyleBoxTexture:
	var style: StyleBoxTexture = _nine_slice(ImageLibrary.button(state), ScreenLayout.BUTTON_FRAME_CORNER, 4)
	style.content_margin_top = 1
	style.content_margin_bottom = 2
	return style


static func _nine_slice(texture: Texture2D, corner: int, margin: int) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.set_texture_margin_all(corner)
	style.set_content_margin_all(margin)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return style


static func _build_theme() -> Theme:
	var built := Theme.new()
	built.default_font = body_font()
	built.default_font_size = BODY_FONT_SIZE
	built.set_color("font_color", "Label", TEXT)
	built.set_constant("line_spacing", "Label", 0)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var image_state: String = {
			"normal": "normal", "hover": "survol", "pressed": "appuye", "disabled": "desactive", "focus": "survol",
		}[state]
		built.set_stylebox(state, "Button", button_box(image_state))
	built.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	built.set_color("font_color", "Button", TEXT)
	built.set_color("font_hover_color", "Button", GOLD_LIGHT)
	built.set_color("font_pressed_color", "Button", GOLD)
	built.set_color("font_focus_color", "Button", TEXT)
	built.set_color("font_hover_pressed_color", "Button", GOLD)
	built.set_color("font_disabled_color", "Button", TEXT_DIM)
	built.set_constant("outline_size", "Button", 0)
	built.set_color("default_color", "RichTextLabel", TEXT)
	built.set_constant("line_separation", "RichTextLabel", 0)
	built.set_stylebox("normal", "RichTextLabel", StyleBoxEmpty.new())
	built.set_stylebox("focus", "RichTextLabel", StyleBoxEmpty.new())
	built.set_stylebox("panel", "PanelContainer", text_panel_box())
	_add_scrollbar(built)
	built.set_stylebox("panel", "TooltipPanel", flat_box(PANEL, GOLD_DARK, 3))
	built.set_color("font_color", "TooltipLabel", TEXT)
	return built


## Un ascenseur de 3 px : un rail sombre, un curseur clair ; doré au survol.
static func _add_scrollbar(built: Theme) -> void:
	var rail := StyleBoxFlat.new()
	rail.bg_color = OUTLINE_3
	rail.content_margin_left = 3
	rail.anti_aliasing = false
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = TEXT_MUTED
	grabber.anti_aliasing = false
	var grabber_hover := StyleBoxFlat.new()
	grabber_hover.bg_color = GOLD
	grabber_hover.anti_aliasing = false
	built.set_stylebox("scroll", "VScrollBar", rail)
	built.set_stylebox("grabber", "VScrollBar", grabber)
	built.set_stylebox("grabber_highlight", "VScrollBar", grabber_hover)
	built.set_stylebox("grabber_pressed", "VScrollBar", grabber_hover)
	built.set_stylebox("scroll_focus", "VScrollBar", rail)
	var empty := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	for icon: String in ["increment", "decrement", "increment_highlight", "decrement_highlight",
			"increment_pressed", "decrement_pressed"]:
		built.set_icon(icon, "VScrollBar", empty)
