class_name ScreenLayout
extends RefCounted
## Les rectangles de l'écran du match et des cartes, en pixels natifs (écran de 640×360, agrandi ×3 en
## 1080p) : c'est la seule source des positions de l'interface, et les dessins (le décor, T18) suivent les
## mêmes rectangles. Les tailles des cartes, des emplacements et du panneau de droite viennent du
## gabarit, data/images/gabarits/make_gabarits.py (T14), l'intérieur des cartes de l'anatomie de la bible
## (docs/ART.md section 6, T21) ; la disposition du reste suit la maquette de Gabriel,
## docs/maquettes/ecran_combat_2026-12-20.png (T20) :
##
## - en haut : les ressources et le compteur d'objectif de l'IA à gauche, sa main au milieu, l'en-tête
##   du match (scénario, terrain, graine) et les boutons du journal et du menu à droite ;
## - au milieu : le plateau, recentré ; à sa gauche, la consigne, la zone de résolution (à mi-hauteur
##   entre les deux camps) et l'aide ;
## - en bas : les ressources et le compteur d'objectif du joueur, le bouton principal, sa main ;
## - à droite : le panneau de la carte survolée, de son texte et des actions.

# --- Écran -----------------------------------------------------------------------------------------

const SCREEN_SIZE: Vector2i = Vector2i(640, 360)
## Le décor fait 640×400 pour couvrir aussi les écrans 16:10 : il est posé en haut à gauche, comme
## l'écran, et ses 40 dernières lignes ne se voient que si l'écran s'allonge vers le bas. Son dessin
## (tools/art/interface/decor_marecage.py) suit les rectangles de cette page tels quels : la dalle sous
## le plateau (BOARD), la pierre sous la zone de résolution, l'eau nue sous les textes.
const BACKDROP_SIZE: Vector2i = Vector2i(640, 400)
const BACKDROP_POSITION: Vector2i = Vector2i(0, 0)
## La partie gauche de l'écran, sans le panneau de droite : le voile des fenêtres la couvre, et laisse
## lisible la carte survolée.
const BOARD_AREA: Rect2i = Rect2i(0, 0, 480, 360)
## La bande du haut (la main de l'IA, l'en-tête, les boutons du journal et du menu) : le journal et les
## fenêtres de décision la laissent libre, ses boutons répondent toujours.
const TOP_STRIP_HEIGHT: int = 30
## La partie gauche sous la bande du haut : la zone que bloquent le journal et les fenêtres de décision.
const UNDER_TOP_STRIP: Rect2i = Rect2i(0, TOP_STRIP_HEIGHT, 480, 360 - TOP_STRIP_HEIGHT)

# --- Cartes, emplacements, icônes --------------------------------------------------------------------

## Un emplacement du plateau ; la carte s'y pose avec 2 px de marge, où se dessine sa surbrillance.
const SLOT_SIZE: Vector2i = Vector2i(44, 60)
const CARD_SIZE: Vector2i = Vector2i(40, 56)
const CARD_IN_SLOT: Vector2i = Vector2i(2, 2)
const BIG_CARD_SIZE: Vector2i = Vector2i(120, 168)
const ICON_SIZE: Vector2i = Vector2i(8, 8)
const COUNTER_SIZE: Vector2i = Vector2i(12, 12)
const PORTRAIT_SIZE: Vector2i = Vector2i(64, 64)
## La vignette d'une carte, dans la fenêtre d'illustration de sa mini-carte.
const THUMBNAIL_SIZE: Vector2i = Vector2i(36, 36)
## La grande illustration, dans la fenêtre d'illustration de la carte zoomée.
const ART_SIZE: Vector2i = Vector2i(112, 96)
## Les cadres extensibles : la source carrée et ses coins, jamais étirés.
const WINDOW_FRAME_SIZE: int = 24
const WINDOW_FRAME_CORNER: int = 8
const BUTTON_FRAME_SIZE: int = 16
const BUTTON_FRAME_CORNER: int = 4
## Le panneau des boîtes de texte (consigne, texte de la carte, journal) : source 12×12, coins 4×4.
const TEXT_PANEL_SIZE: int = 12
const TEXT_PANEL_CORNER: int = 4
## Le bandeau de phase : source 32×12 ; ses bouts à queue d'aronde (8 px) ne s'étirent pas, ni ses
## bords du haut et du bas (3 px).
const PHASE_BAND_FRAME_SIZE: Vector2i = Vector2i(32, 12)
const PHASE_BAND_FRAME_END: int = 8
const PHASE_BAND_FRAME_EDGE: int = 3

# --- Mini-carte 40×56, dans le repère de la carte ----------------------------------------------------
# L'anatomie de la bible (section 6, T21) : le coût en haut à gauche, les PV en haut à droite (deux cases
# posées sur les coins de la vignette), la vignette au centre, le bandeau Attaque, Défense, Portée en bas.
# Le cadre n'a aucune case : la carte pose celles des stats qu'elle a (un artéfact n'a que sa Défense et
# ses PV ; un sort, que son coût ; un jeton, pas de coût ; un commandant, rien).

const MINI_ART: Rect2i = Rect2i(2, 2, 36, 36)
const MINI_COST: Rect2i = Rect2i(1, 1, 10, 10)
const MINI_HP: Rect2i = Rect2i(29, 1, 10, 10)
const MINI_STATS_BAND: Rect2i = Rect2i(2, 40, 36, 14)
const MINI_ATTACK: Rect2i = Rect2i(3, 42, 10, 10)
const MINI_DEFENSE: Rect2i = Rect2i(15, 42, 10, 10)
const MINI_RANGE: Rect2i = Rect2i(27, 42, 10, 10)
## Les icônes de statut (poison, hémorragie, vol), en bas de la vignette, de gauche à droite. Une carte
## engagée n'en a pas : elle est couchée.
const MINI_STATUS_ORIGIN: Vector2i = Vector2i(2, 29)
const MINI_STATUS_STEP: int = 9
## T44 : la marque du voleur (la bourse du Butin, 12×12), en haut de l'illustration, entre la case du
## coût et celle des PV.
const MINI_THIEF_MARK: Rect2i = Rect2i(14, 3, 12, 12)

## Une carte engagée se couche (T20, bible section 6) : tournée d'un quart de tour dans le sens horaire
## autour du centre de son emplacement. Couchée, elle fait 56×40 et déborde de 6 px de chaque côté de son
## emplacement 44×60, sans toucher le haut ni le bas (10 px de marge) : les colonnes du plateau sont
## espacées de BOARD_COLUMN_STEP pour qu'elle ne touche jamais une voisine couchée.
const LYING_CARD_SIZE: Vector2i = Vector2i(56, 40)
const LYING_CARD_IN_SLOT: Vector2i = Vector2i(-6, 10)
## L'angle d'une carte couchée, en degrés dans le sens horaire (T23 : elle y pivote depuis 0, debout).
const LYING_DEGREES: float = 90.0

# --- Carte zoomée 120×168, dans le repère de la carte --------------------------------------------------
# L'anatomie de la bible (section 6, T21) : le coût en haut à gauche, les PV en haut à droite, le nom entre
# les deux ; la grande illustration ; le type et la race, sur deux lignes s'il le faut ; l'Attaque et la
# Défense dans un cartouche en bas à gauche, la Portée dans un cartouche en bas à droite.
#
# Sur deux lignes, le bandeau du type grandit de 12 px : la fenêtre de l'illustration perd 4 px (l'image
# 112×96 est rognée par le bas, jamais réduite : les visages, en haut, restent) et la plaque du bas en perd
# 8. Les cadres ont une variante pour chaque cas (ImageLibrary.card_frame).

## Les genres de carte, qui ont chacun leur cadre et leur rang du haut : une carte à stats (créature,
## artéfact), un jeton (cadre neutre, sans coût), un sort (ni PV ni stats), un commandant (ni coût, ni PV,
## ni stats).
enum CardKind { CARD, TOKEN, SPELL, COMMANDER }

const BIG_COST: Rect2i = Rect2i(4, 4, 14, 14)
const BIG_HP: Rect2i = Rect2i(102, 4, 14, 14)
## T44 : la case du coût d'un commandant dont l'effet coûte des ressources, à tant du coin haut gauche de
## son illustration.
const BIG_COMMANDER_COST_INSET: Vector2i = Vector2i(2, 2)
## Le bandeau du nom de chaque genre : entre le coût et les PV, ou jusqu'au bord quand l'un d'eux manque.
const BIG_NAMES: Dictionary[CardKind, Rect2i] = {
	CardKind.CARD: Rect2i(20, 4, 80, 14),
	CardKind.TOKEN: Rect2i(4, 4, 96, 14),
	CardKind.SPELL: Rect2i(20, 4, 96, 14),
	CardKind.COMMANDER: Rect2i(4, 4, 112, 14),
}
## Le texte du nom, dans son bandeau : la partie unie, à 4 px des bords, où les cadres ne mettent ni lien
## de roseau, ni rivet, ni clou. Un nom plus long y défile.
const BIG_NAME_TEXT_INSET: int = 4
const BIG_ART_LEFT: int = 4
const BIG_ART_TOP: int = 20
const BIG_ART_WIDTH: int = 112
## La hauteur de la fenêtre de l'illustration, selon que le type tient sur une ligne ou deux.
const BIG_ART_HEIGHT: int = 96
const BIG_ART_HEIGHT_TWO_LINES: int = 92
## Une ligne du bandeau du type et de la race.
const BIG_TYPE_LINE_HEIGHT: int = 12
## L'écart entre deux éléments encastrés (illustration, type, plaque) : leur pourtour.
const BIG_GAP: int = 2
## Le bas de la plaque du bas (exclu) : le cadre en garde 4 px.
const BIG_INNER_BOTTOM: int = 164
## Les cartouches du bas : le double (Attaque, Défense) à gauche, le simple (Portée, ou la seule Défense
## d'un artéfact) à droite, centrés dans la hauteur de la plaque. Dans un cartouche, chaque stat a son
## icône 8×8 puis sa pastille 16×16 où s'écrit le chiffre ; la seconde stat du double, 28 px plus loin.
const BIG_CARTOUCHE_DOUBLE_SIZE: Vector2i = Vector2i(59, 20)
const BIG_CARTOUCHE_SINGLE_SIZE: Vector2i = Vector2i(31, 20)
const BIG_CARTOUCHE_LEFT: int = 6
const BIG_CARTOUCHE_RIGHT_END: int = 114
const BIG_SLOT_ICON: Vector2i = Vector2i(3, 6)
const BIG_SLOT_BADGE: Vector2i = Vector2i(12, 2)
const BIG_SLOT_STEP: int = 28
const BIG_BADGE_SIZE: Vector2i = Vector2i(16, 16)
## Les marqueurs de statut de la carte zoomée (16×16, animés), en bas à gauche de l'illustration, de
## gauche à droite.
const STATUS_MARKER_SIZE: Vector2i = Vector2i(16, 16)
const BIG_STATUS_LEFT: int = 6
const BIG_STATUS_STEP: int = 18
## Leur écart au bas de la fenêtre de l'illustration.
const BIG_STATUS_BOTTOM_MARGIN: int = 2

# --- Plateau -----------------------------------------------------------------------------------------

## Le haut de chaque ligne du plateau, de haut en bas : ligne arrière adverse, ligne de front adverse,
## ta ligne de front, ta ligne arrière.
const ROW_TOPS: Array[int] = [30, 92, 168, 230]
## Les colonnes du plateau, tous les 60 px : une carte couchée (56 px de large) laisse 4 px à sa voisine
## couchée, et leurs surbrillances (2 px autour de la carte) se touchent sans se chevaucher.
const BOARD_COLUMN_STEP: int = 60
const COMMANDER_X: int = 126
const SLOT_XS: Array[int] = [186, 246, 306]
## Le deck (ligne arrière) ou la défausse (ligne de front).
const PILE_X: int = 366
## Tous les emplacements du plateau : les fenêtres de décision se centrent dessus, le décor y pose sa
## dalle (avec 8 px de marge).
const BOARD: Rect2i = Rect2i(126, 30, 284, 260)
## Le bouton qui échange les commandants : centré sur la colonne des commandants, à mi-hauteur entre
## les deux lignes du joueur (swap_button). Il n'y couvre que le bord des deux cartes debout, et rien
## d'une carte couchée.
const SWAP_BUTTON_SIZE: Vector2i = Vector2i(54, 14)

const PHASE_BAND: Rect2i = Rect2i(126, 154, 284, 12)
## La zone de résolution, à gauche du plateau, à mi-hauteur entre les deux camps ; son titre au-dessus.
const RESOLUTION_SLOT: Rect2i = Rect2i(36, 130, 44, 60)

# --- Colonne de gauche : consigne et aide ------------------------------------------------------------------

## La consigne (ce que le moteur attend), au-dessus de la zone de résolution, et l'aide (que cliquer)
## avec le message d'un clic qui ne mène à rien, au-dessous : sept lignes chacune.
const INSTRUCTION_BOX: Rect2i = Rect2i(4, 30, 110, 86)
const HELP_BOX: Rect2i = Rect2i(4, 206, 110, 88)

# --- Mains, ressources, compteurs, bouton ----------------------------------------------------------------

## Les mini-cartes de la main, de gauche à droite : celle du joueur en bas, 8 tiennent dans
## HAND_BOTTOM_WIDTH ; au-delà, elles se chevauchent. La main de l'IA est en haut, au-dessus du plateau
## et avant l'en-tête, dont seul le bas des dos de cartes dépasse : 4 tiennent côte à côte dans
## HAND_TOP_WIDTH.
const HAND_TOP_ORIGIN: Vector2i = Vector2i(126, -30)
const HAND_TOP_WIDTH: int = 174
const HAND_BOTTOM_ORIGIN: Vector2i = Vector2i(120, 300)
const HAND_BOTTOM_WIDTH: int = 348
const HAND_STEP: int = 44
## Les ressources (10 icônes 8×8) et le compteur d'objectif (jusqu'à 8 icônes 12×12) de chaque joueur.
## Jusqu'à 7 icônes, une tous les OBJECTIVE_STEP pixels ; au-delà, elles se resserrent pour tenir dans la
## largeur des compteurs (objective_step ; T34 : 8 compteurs Conquête).
const RESOURCES_TOP_ORIGIN: Vector2i = Vector2i(8, 4)
const OBJECTIVE_TOP_ORIGIN: Vector2i = Vector2i(8, 16)
const RESOURCES_BOTTOM_ORIGIN: Vector2i = Vector2i(8, 300)
const OBJECTIVE_BOTTOM_ORIGIN: Vector2i = Vector2i(8, 312)
const RESOURCES_STEP: int = 10
const OBJECTIVE_STEP: int = 14
const MAX_RESOURCE_ICONS: int = 10
const MAX_OBJECTIVE_ICONS: int = 8
## La zone de survol des ressources et du compteur d'un joueur.
const COUNTERS_SIZE: Vector2i = Vector2i(100, 24)
const END_PHASE_BUTTON: Rect2i = Rect2i(8, 332, 100, 22)

# --- En-tête, en haut à droite de la partie gauche -----------------------------------------------------------

## Le titre du scénario, aligné à droite de sa ligne ; dessous, le terrain et la graine, alignés à droite
## avant les deux boutons carrés (une icône 8×8 sur le bouton 16×16) : le journal, puis le menu.
const HEADER: Rect2i = Rect2i(300, 0, 178, 28)
const HEADER_TITLE: Rect2i = Rect2i(300, 0, 178, 11)
const HEADER_DETAILS: Rect2i = Rect2i(300, 12, 138, 11)
const LOG_BUTTON: Rect2i = Rect2i(442, 12, 16, 16)
const MENU_BUTTON: Rect2i = Rect2i(462, 12, 16, 16)
## Au doigt (T30), ces deux boutons se touchent dans une zone plus large qu'eux (TouchButton), sans que leur
## dessin change : toute la hauteur de la bande du haut, et jusqu'au milieu de l'écart qui les sépare. Rien
## d'autre ne se clique là : le texte de l'en-tête à gauche, le cadre du panneau de droite (le menu y
## déborde de 6 px, avant la carte zoomée).
const LOG_BUTTON_TOUCH: Rect2i = Rect2i(434, 0, 26, TOP_STRIP_HEIGHT)
const MENU_BUTTON_TOUCH: Rect2i = Rect2i(460, 0, 26, TOP_STRIP_HEIGHT)

# --- Panneau de droite ---------------------------------------------------------------------------------

const RIGHT_PANEL: Rect2i = Rect2i(480, 0, 160, 360)
const ZOOM_CARD: Rect2i = Rect2i(500, 8, 120, 168)
## Le cadenas de la carte verrouillée (T29), une icône 8×8 : dans la marge à droite de la carte zoomée,
## à la hauteur de la case de ses PV.
const ZOOM_LOCK_ICON: Rect2i = Rect2i(623, 15, 8, 8)
const CARD_TEXT_BOX: Rect2i = Rect2i(488, 184, 144, 80)
const ACTIONS_BOX: Rect2i = Rect2i(488, 270, 144, 82)
## La boîte du texte de la carte et celle des actions et du journal se partagent cette colonne : le
## texte grandit s'il en a besoin, le journal rétrécit d'autant, jusqu'à ACTIONS_BOX_MIN_HEIGHT.
const BOXES_COLUMN: Rect2i = Rect2i(488, 184, 144, 168)
const BOXES_GAP: int = 6
const ACTIONS_BOX_MIN_HEIGHT: int = 48
## La petite fenêtre d'un nom survolé dans le texte (la race, l'allégeance : GlossaryPopup, T22) : son
## texte fait au plus cette largeur ; elle se pose juste au-dessus de la ligne du type survolée (à cet
## écart : 0, elle cache toute la ligne d'au-dessus, rien n'en dépasse), son texte aligné sur le nom,
## sans jamais sortir de l'écran ni passer à moins de cette marge de ses bords. Sans place au-dessus,
## elle passe dessous, assez bas pour que le pointeur de la souris ne la cache pas.
const GLOSSARY_POPUP_TEXT_WIDTH: int = 150
const GLOSSARY_POPUP_GAP: int = 0
const GLOSSARY_POPUP_SCREEN_MARGIN: int = 2
const GLOSSARY_POPUP_CURSOR_ROOM: int = 12

# --- Fenêtres ----------------------------------------------------------------------------------------------

## Dans les fenêtres du gabarit, le titre et le contenu commencent à 12 px du bord du cadre.
const WINDOW_MARGIN: int = 12

## Les fenêtres qui demandent une décision s'ouvrent au centre du plateau (BOARD), par-dessus : la
## question de la réponse (répondre ou passer), et le Têtard que propose le Marécage (accepter ou
## refuser). Compactes, elles ne couvrent que le milieu des deux lignes de front : le haut des cartes
## adverses (coût, portée) et le bas des cartes du joueur (leurs stats) restent visibles. La question
## la plus longue (deux noms de cartes et leurs places) tient en quatre lignes dans cette largeur ; un
## texte plus long agrandirait la fenêtre, toujours centrée (decision_window).
const RESPONSE_WINDOW: Rect2i = Rect2i(148, 114, 240, 92)
const TOKEN_WINDOW: Rect2i = Rect2i(148, 119, 240, 82)

## Le journal du combat, sous la bande du haut : son bouton le referme.
const LOG_WINDOW: Rect2i = Rect2i(40, 38, 400, 312)

const DISCARD_WINDOW: Rect2i = Rect2i(48, 55, 384, 250)
const DISCARD_TITLE: Rect2i = Rect2i(60, 67, 360, 16)
## La première mini-carte de la défausse ; 8 par rangée, 3 rangées visibles, un ascenseur au-delà.
const DISCARD_FIRST_CARD: Vector2i = Vector2i(60, 89)
const DISCARD_COLUMNS: int = 8
const DISCARD_VISIBLE_ROWS: int = 3
const DISCARD_SCROLLBAR: Rect2i = Rect2i(412, 89, 6, 176)
const DISCARD_BUTTON: Rect2i = Rect2i(190, 273, 100, 20)

const DECK_ORDER_WINDOW: Rect2i = Rect2i(40, 59, 400, 242)
const DECK_ORDER_TITLE: Rect2i = Rect2i(52, 71, 376, 16)
const DECK_ORDER_FIRST_CARD: Vector2i = Vector2i(52, 93)
const DECK_ORDER_STEP: int = 128
const DECK_ORDER_BUTTON: Rect2i = Rect2i(190, 269, 100, 20)

## Les autres fenêtres (« Que voulez-vous faire ? », fin du match, menu) se centrent dans leur zone,
## avec cette largeur de texte.
const DIALOG_TEXT_WIDTH: int = 260
const DIALOG_BUTTON_SIZE: Vector2i = Vector2i(100, 20)

# --- Écran titre (T31) -----------------------------------------------------------------------------

## La fenêtre de l'écran titre (le titre, puis ses quatre boutons), centrée sur la dalle du plateau
## (BOARD), où l'ambiance du terrain ne dessine jamais. Ses boutons ont la taille de ceux du menu Échap
## (le plus long : « Plein écran ou fenêtre (F11) », dans ses réglages), à cet écart.
const TITLE_WINDOW: Rect2i = Rect2i(176, 76, 184, 168)
const TITLE_BUTTON_SIZE: Vector2i = Vector2i(150, 18)
const TITLE_BUTTON_GAP: int = 6


## Le pas des icônes d'un compteur d'objectif de `icon_count` icônes : OBJECTIVE_STEP tant que la rangée
## tient dans la largeur des compteurs (COUNTERS_SIZE), resserré au-delà, jamais sous la largeur d'une
## icône : MAX_OBJECTIVE_ICONS icônes y tiennent encore.
static func objective_step(icon_count: int) -> int:
	if icon_count <= 1:
		return OBJECTIVE_STEP
	@warning_ignore("integer_division")
	var room: int = (COUNTERS_SIZE.x - COUNTER_SIZE.x) / (icon_count - 1)
	return clampi(room, COUNTER_SIZE.x, OBJECTIVE_STEP)


## Le rectangle de l'emplacement (44×60) d'une ligne du plateau, `row` de 0 (en haut) à 3, `column`
## de 0 (le commandant) à 4 (la pile).
static func board_slot(row: int, column: int) -> Rect2i:
	var xs: Array[int] = [COMMANDER_X]
	xs.append_array(SLOT_XS)
	xs.append(PILE_X)
	return Rect2i(Vector2i(xs[column], ROW_TOPS[row]), SLOT_SIZE)


## Le bouton d'échange des commandants de la moitié dont la ligne du haut est la rangée `upper_row` (0 ou
## 2) : centré sur la colonne des commandants, à mi-hauteur entre ses deux rangées.
static func swap_button(upper_row: int) -> Rect2i:
	var commander: Rect2i = board_slot(upper_row, 0)
	var middle: int = (commander.end.y + ROW_TOPS[upper_row + 1]) / 2
	var left: int = commander.position.x + (commander.size.x - SWAP_BUTTON_SIZE.x) / 2
	return Rect2i(Vector2i(left, middle - SWAP_BUTTON_SIZE.y / 2), SWAP_BUTTON_SIZE)


## La position de l'emplacement (44×60) qui pose une mini-carte à ce coin : 2 px plus haut et à gauche.
static func slot_for_card(card_position: Vector2i) -> Vector2i:
	return card_position - CARD_IN_SLOT


## Le bandeau du nom d'un genre de carte zoomée, et la partie de ce bandeau où s'écrit le nom.
static func big_name(kind: CardKind) -> Rect2i:
	return BIG_NAMES[kind]


static func big_name_text(kind: CardKind) -> Rect2i:
	return BIG_NAMES[kind].grow_individual(-BIG_NAME_TEXT_INSET, 0, -BIG_NAME_TEXT_INSET, 0)


## La fenêtre de l'illustration de la carte zoomée, son type sur une ligne ou deux.
static func big_art(two_lines: bool) -> Rect2i:
	var height: int = BIG_ART_HEIGHT_TWO_LINES if two_lines else BIG_ART_HEIGHT
	return Rect2i(BIG_ART_LEFT, BIG_ART_TOP, BIG_ART_WIDTH, height)


## Le bandeau du type et de la race : sous l'illustration, une ligne ou deux de BIG_TYPE_LINE_HEIGHT.
static func big_type(two_lines: bool) -> Rect2i:
	var top: int = big_art(two_lines).end.y + BIG_GAP
	return Rect2i(BIG_ART_LEFT, top, BIG_ART_WIDTH, BIG_TYPE_LINE_HEIGHT * (2 if two_lines else 1))


## Une ligne du bandeau du type, `index` 0 ou 1 (un pixel de marge de chaque côté, pour le contour).
static func big_type_line(index: int, two_lines: bool) -> Rect2i:
	var band: Rect2i = big_type(two_lines)
	return Rect2i(band.position.x + 1, band.position.y + index * BIG_TYPE_LINE_HEIGHT, band.size.x - 2, BIG_TYPE_LINE_HEIGHT)


## La plaque du bas, jusqu'au bord intérieur du cadre : les cartouches (carte, jeton), l'emblème (sort,
## commandant).
static func big_stats_band(two_lines: bool) -> Rect2i:
	var top: int = big_type(two_lines).end.y + BIG_GAP
	return Rect2i(BIG_ART_LEFT, top, BIG_ART_WIDTH, BIG_INNER_BOTTOM - top)


## Le cartouche double (à gauche) ou simple, à gauche (`right` faux : la Défense d'un artéfact) ou à
## droite (la Portée).
static func big_cartouche(double: bool, right: bool, two_lines: bool) -> Rect2i:
	var band: Rect2i = big_stats_band(two_lines)
	var size: Vector2i = BIG_CARTOUCHE_DOUBLE_SIZE if double else BIG_CARTOUCHE_SINGLE_SIZE
	var left: int = BIG_CARTOUCHE_RIGHT_END - size.x if right else BIG_CARTOUCHE_LEFT
	return Rect2i(left, band.position.y + (band.size.y - size.y) / 2, size.x, size.y)


## La pastille (16×16) de la stat `slot` (0 ou 1) d'un cartouche, et la place de son icône 8×8.
static func big_slot_badge(cartouche: Rect2i, slot: int) -> Rect2i:
	return Rect2i(cartouche.position + BIG_SLOT_BADGE + Vector2i(slot * BIG_SLOT_STEP, 0), BIG_BADGE_SIZE)


static func big_slot_icon(cartouche: Rect2i, slot: int) -> Rect2i:
	return Rect2i(cartouche.position + BIG_SLOT_ICON + Vector2i(slot * BIG_SLOT_STEP, 0), ICON_SIZE)


## Le marqueur de statut `index` de la carte zoomée, en bas à gauche de l'illustration.
static func big_status(index: int, two_lines: bool) -> Rect2i:
	var art: Rect2i = big_art(two_lines)
	var top: int = art.end.y - BIG_STATUS_BOTTOM_MARGIN - STATUS_MARKER_SIZE.y
	return Rect2i(BIG_STATUS_LEFT + index * BIG_STATUS_STEP, top, STATUS_MARKER_SIZE.x, STATUS_MARKER_SIZE.y)


## La case où écrire un nombre de cette largeur (PixelTheme.text_width) pour qu'il reste centré dans
## `cell` mais que son contour d'un pixel ne sorte pas de `bounds` (la carte) : un nombre à deux chiffres
## (12 px, encre comprise) déborde d'une case de 10 px, et une case posée sur le bord se décale vers
## l'intérieur. La police avance de 6 px par chiffre, dont 1 d'espace à droite.
static func fit_number(cell: Rect2i, text_width: int, bounds: Rect2i) -> Rect2i:
	var left: int = cell.position.x + floori((cell.size.x - text_width) / 2.0)
	var lowest: int = bounds.position.x + 1
	var highest: int = bounds.end.x - text_width
	var shift: int = clampi(left, lowest, maxi(lowest, highest)) - left
	return Rect2i(cell.position + Vector2i(shift, 0), cell.size)


## Le dessin d'une carte couchée, dans le repère de son emplacement : un quart de tour dans le sens
## horaire (l'axe des x part vers le bas) autour du centre de l'emplacement. Un quart de tour exact garde
## chaque pixel sur la grille.
static func lying_transform() -> Transform2D:
	var center: Vector2i = SLOT_SIZE / 2
	return Transform2D(Vector2(0, 1), Vector2(-1, 0), Vector2(center.x + center.y, center.y - center.x))


## Le dessin d'une carte qui pivote (T23), à cet angle en degrés dans le sens horaire (0 : debout ;
## LYING_DEGREES : couchée, lying_transform), autour du centre de l'emplacement, qui tombe à l'angle de
## quatre pixels. Debout et couchée, chaque pixel reste sur la grille ; entre les deux, Godot dessine la
## carte tournée dans l'écran de 640×360, au plus proche pixel, sans lissage.
static func turn_transform(degrees: float) -> Transform2D:
	if is_zero_approx(degrees):
		return Transform2D.IDENTITY
	if is_equal_approx(degrees, LYING_DEGREES):
		return lying_transform()
	var center: Vector2 = Vector2(SLOT_SIZE) / 2.0
	var turn := Transform2D(deg_to_rad(degrees), Vector2.ZERO)
	return Transform2D(deg_to_rad(degrees), center - turn.basis_xform(center))


## Ce rectangle d'une mini-carte (repère de la carte 40×56 : une case, le bandeau des stats…), une fois
## la carte couchée, dans le repère de son emplacement.
static func lying_cell(cell_in_card: Rect2i) -> Rect2i:
	var transform: Transform2D = lying_transform()
	var first: Vector2 = transform * Vector2(CARD_IN_SLOT + cell_in_card.position)
	var second: Vector2 = transform * Vector2(CARD_IN_SLOT + cell_in_card.end)
	var top_left := Vector2i(roundi(minf(first.x, second.x)), roundi(minf(first.y, second.y)))
	return Rect2i(top_left, Vector2i(cell_in_card.size.y, cell_in_card.size.x))


## Une fenêtre de décision de cette taille, centrée sur le plateau (une hauteur paire garde son centre
## sur un pixel entier).
static func decision_window(size: Vector2i) -> Rect2i:
	return Rect2i(BOARD.get_center() - size / 2, size)


## Ce rectangle d'une mini-carte, une fois la carte couchée, dans le repère de la carte couchée (56×40) :
## l'illustration d'où montent les bulles du poison, par exemple.
static func in_lying_card(cell_in_card: Rect2i) -> Rect2i:
	var cell: Rect2i = lying_cell(cell_in_card)
	return Rect2i(cell.position - LYING_CARD_IN_SLOT, cell.size)


## Un rectangle couché (56×40) est celui d'une carte couchée : les moments des animations le portent.
static func is_lying_card(card_rect: Rect2i) -> bool:
	return card_rect.size == LYING_CARD_SIZE
