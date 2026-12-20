class_name ScreenLayout
extends RefCounted
## Les rectangles de l'écran du match et des cartes, en pixels natifs (écran de 640×360, agrandi ×3 en
## 1080p). Ils viennent du gabarit, data/images/gabarits/make_gabarits.py : c'est la seule source des
## positions de l'interface, et les dessins de T18 suivent les mêmes rectangles.
##
## Les rectangles marqués « hors gabarit » n'y figurent pas : le gabarit laisse ces places libres, et
## l'écran y met ce qu'il n'avait pas prévu (la consigne, l'en-tête du match, les noms des lignes).

# --- Écran -----------------------------------------------------------------------------------------

const SCREEN_SIZE: Vector2i = Vector2i(640, 360)
## Le décor fait 640×400 pour couvrir aussi les écrans 16:10 : il est posé en haut à gauche, comme
## l'écran, et ses 40 dernières lignes ne se voient que si l'écran s'allonge vers le bas. Son dessin
## (T18a) suit donc les rectangles de cette page tels quels : la dalle sous le plateau, la pierre sous
## la zone de résolution, l'eau nue sous les noms des lignes et l'en-tête.
const BACKDROP_SIZE: Vector2i = Vector2i(640, 400)
const BACKDROP_POSITION: Vector2i = Vector2i(0, 0)
## La partie gauche de l'écran, sans le panneau de droite : le voile des fenêtres la couvre, et laisse
## lisible la carte survolée.
const BOARD_AREA: Rect2i = Rect2i(0, 0, 480, 360)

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

const MINI_ART: Rect2i = Rect2i(2, 2, 36, 36)
const MINI_COST: Rect2i = Rect2i(1, 1, 10, 10)
const MINI_RANGE: Rect2i = Rect2i(29, 1, 10, 10)
const MINI_STATS_BAND: Rect2i = Rect2i(2, 40, 36, 14)
const MINI_ATTACK: Rect2i = Rect2i(3, 42, 10, 10)
const MINI_DEFENSE: Rect2i = Rect2i(15, 42, 10, 10)
const MINI_HP: Rect2i = Rect2i(27, 42, 10, 10)
## Les icônes de statut (poison, hémorragie, engagée, vol), en bas de l'illustration, de gauche à
## droite (hors gabarit).
const MINI_STATUS_ORIGIN: Vector2i = Vector2i(2, 29)
const MINI_STATUS_STEP: int = 9

# --- Carte zoomée 120×168, dans le repère de la carte --------------------------------------------------

const BIG_COST: Rect2i = Rect2i(4, 4, 14, 14)
const BIG_NAME: Rect2i = Rect2i(20, 4, 96, 14)
## Le texte du nom, dans son bandeau (hors gabarit) : la partie unie du bandeau des cadres de T18a, à
## l'écart des liens de roseau (Batraciens), des rivets (Oiseaux) et du coin de métal. Un nom plus long
## y défile.
const BIG_NAME_TEXT: Rect2i = Rect2i(24, 4, 88, 14)
const BIG_ART: Rect2i = Rect2i(4, 20, 112, 96)
const BIG_TYPE: Rect2i = Rect2i(4, 118, 112, 12)
const BIG_STATS_BAND: Rect2i = Rect2i(4, 132, 112, 32)
## Les pastilles Att., Déf., PV et Portée : 16×16, à x = 10 + 28·i, y = 140. Le chiffre s'écrit dans la
## pastille, l'icône de la stat au-dessus, centrée, dans la bande unie du haut du bandeau (y 132 à 139).
const BIG_BADGE_ORIGIN: Vector2i = Vector2i(10, 140)
const BIG_BADGE_STEP: int = 28
const BIG_BADGE_SIZE: Vector2i = Vector2i(16, 16)
const BIG_BADGE_ICON_TOP: int = 132
## Les icônes de statut de la carte zoomée, en bas de l'illustration (hors gabarit).
const BIG_STATUS_ORIGIN: Vector2i = Vector2i(6, 106)
const BIG_STATUS_STEP: int = 10

# --- Plateau -----------------------------------------------------------------------------------------

## Le haut de chaque ligne du plateau, de haut en bas : ligne arrière adverse, ligne de front adverse,
## ta ligne de front, ta ligne arrière.
const ROW_TOPS: Array[int] = [30, 92, 168, 230]
const COMMANDER_X: int = 60
const SLOT_XS: Array[int] = [112, 160, 208]
## Le deck (ligne arrière) ou la défausse (ligne de front).
const PILE_X: int = 260
## Le nom de chaque ligne, à gauche du plateau (hors gabarit).
const ROW_LABEL_X: int = 2
const ROW_LABEL_WIDTH: int = 56
## Le bouton qui échange les commandants, à gauche, entre les deux lignes du joueur (hors gabarit).
const SWAP_BUTTON_SIZE: Vector2i = Vector2i(54, 14)
const SWAP_BUTTON_X: int = 3

const PHASE_BAND: Rect2i = Rect2i(60, 154, 244, 12)
const RESOLUTION_SLOT: Rect2i = Rect2i(336, 130, 44, 60)

# --- Mains, ressources, compteurs, bouton ----------------------------------------------------------------

## Les mini-cartes de la main, de gauche à droite : 8 tiennent dans HAND_WIDTH ; au-delà, elles se
## chevauchent. La main de l'IA est en haut, dont seul le bas des dos de cartes dépasse.
const HAND_TOP_ORIGIN: Vector2i = Vector2i(120, -30)
const HAND_BOTTOM_ORIGIN: Vector2i = Vector2i(120, 300)
const HAND_STEP: int = 44
const HAND_WIDTH: int = 348
## Les ressources (10 icônes 8×8) et le compteur d'objectif (jusqu'à 7 icônes 12×12) de chaque joueur.
const RESOURCES_TOP_ORIGIN: Vector2i = Vector2i(8, 4)
const OBJECTIVE_TOP_ORIGIN: Vector2i = Vector2i(8, 16)
const RESOURCES_BOTTOM_ORIGIN: Vector2i = Vector2i(8, 300)
const OBJECTIVE_BOTTOM_ORIGIN: Vector2i = Vector2i(8, 312)
const RESOURCES_STEP: int = 10
const OBJECTIVE_STEP: int = 14
const MAX_RESOURCE_ICONS: int = 10
const MAX_OBJECTIVE_ICONS: int = 7
## La zone de survol des ressources et du compteur d'un joueur.
const COUNTERS_SIZE: Vector2i = Vector2i(100, 24)
const END_PHASE_BUTTON: Rect2i = Rect2i(8, 332, 100, 22)

# --- Panneau de droite ---------------------------------------------------------------------------------

const RIGHT_PANEL: Rect2i = Rect2i(480, 0, 160, 360)
const ZOOM_CARD: Rect2i = Rect2i(500, 8, 120, 168)
const CARD_TEXT_BOX: Rect2i = Rect2i(488, 184, 144, 80)
const ACTIONS_BOX: Rect2i = Rect2i(488, 270, 144, 82)
## La boîte du texte de la carte et celle des actions et du journal se partagent cette colonne : le
## texte grandit s'il en a besoin, le journal rétrécit d'autant, jusqu'à ACTIONS_BOX_MIN_HEIGHT.
const BOXES_COLUMN: Rect2i = Rect2i(488, 184, 144, 168)
const BOXES_GAP: int = 6
const ACTIONS_BOX_MIN_HEIGHT: int = 48

# --- Zone libre à droite du plateau (hors gabarit) ----------------------------------------------------------

## Le titre du scénario, la graine et le bouton du menu, au-dessus de la zone de résolution.
const HEADER: Rect2i = Rect2i(306, 30, 172, 40)
const MENU_BUTTON: Rect2i = Rect2i(426, 72, 52, 14)
## La consigne (ce que le moteur attend), l'aide et le message d'erreur, sous la zone de résolution.
const INSTRUCTION_BOX: Rect2i = Rect2i(306, 194, 172, 102)
## La question de la réponse s'ouvre à la place de la consigne : elle ne cache aucune carte du plateau.
const RESPONSE_WINDOW: Rect2i = Rect2i(306, 192, 172, 106)

# --- Fenêtres ----------------------------------------------------------------------------------------------

## Dans les fenêtres du gabarit, le titre et le contenu commencent à 12 px du bord du cadre.
const WINDOW_MARGIN: int = 12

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


## Le rectangle de l'emplacement (44×60) d'une ligne du plateau, `row` de 0 (en haut) à 3, `column`
## de 0 (le commandant) à 4 (la pile).
static func board_slot(row: int, column: int) -> Rect2i:
	var xs: Array[int] = [COMMANDER_X]
	xs.append_array(SLOT_XS)
	xs.append(PILE_X)
	return Rect2i(Vector2i(xs[column], ROW_TOPS[row]), SLOT_SIZE)


## La position de l'emplacement (44×60) qui pose une mini-carte à ce coin : 2 px plus haut et à gauche.
static func slot_for_card(card_position: Vector2i) -> Vector2i:
	return card_position - CARD_IN_SLOT


## Les rectangles d'une pastille de stat de la carte zoomée, `index` de 0 (Att.) à 3 (Portée).
static func big_badge(index: int) -> Rect2i:
	return Rect2i(BIG_BADGE_ORIGIN + Vector2i(index * BIG_BADGE_STEP, 0), BIG_BADGE_SIZE)
