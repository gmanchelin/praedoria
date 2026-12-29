class_name ParticleSettings
extends RefCounted
## Les réglages des effets de T19 : les particules du combat, l'ambiance du terrain et les transitions
## entre les écrans. Nombres, vitesses (pixels natifs par seconde), durées (secondes), couleurs, zones :
## aucune autre ligne du code n'en fixe.
##
## Les durées des particules et des transitions suivent l'échelle de temps de la file d'animations
## (AnimationQueue.time_scale) : à 0 (les tests de l'écran), rien ne naît, rien ne s'anime, les
## transitions sont instantanées.
##
## Couleurs : toutes viennent de la palette (docs/art/praedoria.gpl ; tests/test_particles.gd le vérifie),
## sans transparence partielle. Une particule qui s'éteint clignote : jamais de fondu. Les images des
## particules (data/images/particules/, dessinées par tools/art/particules.py) portent leurs couleurs.

# --- Grille et zones protégées --------------------------------------------------------------------------

## Les zones d'information (ProtectedArea) grandissent de cette marge : une particule ne touche jamais
## le liseré d'une case. Les copies des cartes qui tremblent ou sursautent sont dans le calque des
## animations, au-dessus des particules ; la secousse de l'écran déplace aussi les particules.
const PROTECTED_MARGIN: int = 1
## Une réponse se pose sur le sort dans la zone de résolution, décalée vers la droite
## (ResolutionZone.STACK_STEP) : la zone protégée couvre ce nombre de cartes posées par-dessus.
const RESOLUTION_STACKED_CARDS: int = 2

# --- Planches d'images -------------------------------------------------------------------------------------

## Les planches, dans data/images/ : une rangée d'images de même taille par planche ; les plumes ont
## une rangée par plumage.
const SHEETS_FOLDER: String = "particules/"
const FEATHER_SHEET: String = "plumes.png"
const FEATHER_FRAME_SIZE: Vector2i = Vector2i(7, 7)
## Les images d'une plume : penchée à gauche, à plat, penchée à droite. Les plumages : roux, acier.
const FEATHER_TILT_LEFT: int = 0
const FEATHER_FLAT: int = 1
const FEATHER_TILT_RIGHT: int = 2
const FEATHER_FRAMES: int = 3
const RUSSET_PLUMAGE: int = 0
const STEEL_PLUMAGE: int = 1
const FEATHER_PLUMAGES: int = 2
const BUBBLE_SHEET: String = "bulles.png"
const BUBBLE_FRAME_SIZE: Vector2i = Vector2i(5, 5)
## Les images d'une bulle : petite, grosse, qui éclate.
const BUBBLE_SMALL: int = 0
const BUBBLE_BIG: int = 1
const BUBBLE_POP: int = 2
const BUBBLE_FRAMES: int = 3
const FIREFLY_SHEET: String = "luciole.png"
const FIREFLY_FRAME_SIZE: Vector2i = Vector2i(3, 3)
## Les images d'une luciole : faible, moyenne, à son plus fort (avec sa lueur).
const FIREFLY_FRAMES: int = 3
## Une planche qui manque : chaque image devient un pixel de cette couleur (Gris 8), sans erreur.
const PLACEHOLDER_COLOR: Color = Color8(222, 224, 230)

# --- Calque des particules du combat -------------------------------------------------------------------

## Au plus ce nombre de particules à la fois : au-delà, les nouvelles ne naissent pas.
const MAX_PARTICLES: int = 80
## Une particule qui finit clignote : visible une moitié de période sur deux, à cette fréquence, la
## dernière part de sa vie.
const BLINK_HERTZ: float = 12.0
const BLINK_PART: float = 0.3
## La graine de l'aléatoire des particules et de l'ambiance : les mêmes effets à chaque partie, dans
## les tests et les captures.
const SEED: int = 1909

# --- Plumes : un Oiseau touché perd quelques plumes ------------------------------------------------------

## Les races qui perdent des plumes (data/ : colonne race).
const FEATHER_RACES: Array[String] = ["Oiseau"]
## Un coup qui blesse (IMPACT, des dégâts) ; la mort (DEATH_START). Un coup arrêté par la Défense
## (BLOCKED) n'en fait tomber aucune : il n'a pas blessé.
const FEATHERS_ON_HIT: int = 3
const FEATHERS_ON_DEATH: int = 6
## Elles naissent juste à côté de la carte, à gauche et à droite, au-delà de son tremblement : la copie
## de la carte touchée passe au-dessus des particules (le calque des animations).
const FEATHER_EDGE_GAP: int = AnimationSettings.HIT_SHAKE_PIXELS + 1
## Entre ces hauteurs de la carte (repère de la carte 40×56) : la hauteur de l'illustration.
const FEATHER_SPAWN_TOP: int = 6
const FEATHER_SPAWN_BOTTOM: int = 30
## Elles partent vers l'extérieur et vers le haut, freinées par l'air, puis tombent en se balançant.
const FEATHER_OUT_SPEED_MIN: float = 18.0
const FEATHER_OUT_SPEED_MAX: float = 40.0
const FEATHER_UP_SPEED_MIN: float = 10.0
const FEATHER_UP_SPEED_MAX: float = 28.0
## Le freinage de l'air : la vitesse de départ perd 1 - 1/e de sa valeur en 1/FEATHER_DRAG seconde.
const FEATHER_DRAG: float = 3.5
const FEATHER_FALL_SPEED: float = 9.0
const FEATHER_SWAY_PIXELS: float = 2.5
const FEATHER_SWAY_HERTZ_MIN: float = 0.9
const FEATHER_SWAY_HERTZ_MAX: float = 1.4
## Au-delà de cette part de son balancement (le cosinus de sa phase), la plume penche.
const FEATHER_TILT_THRESHOLD: float = 0.4
const FEATHER_LIFE_MIN: float = 1.1
const FEATHER_LIFE_MAX: float = 1.6
## La part des plumes gris acier ; les autres sont rousses.
const STEEL_FEATHER_PART: float = 0.35

# --- Bulles : le poison ---------------------------------------------------------------------------------------

## Le poison frappe (POISON_TICK), ou la créature devient empoisonnée (STATUS_APPLIED).
const POISON_TICK_BUBBLES: int = 6
const POISON_APPLIED_BUBBLES: int = 3
## Elles montent de l'illustration quand l'éclair vert est passé : la copie qui sursaute est au-dessus
## des particules, et le chiffre des dégâts monte seul.
const POISON_TICK_DELAY: float = AnimationSettings.POISON_SECONDS
const POISON_APPLIED_DELAY: float = AnimationSettings.STATUS_FLASH_SECONDS
## Elles naissent un peu chacune à leur tour, sur ce temps.
const BUBBLE_SPREAD_SECONDS: float = 0.3
## Elles naissent dans cette part de l'illustration (repère de la carte 40×56), sous les cases du coût
## et de la portée, au-dessus des icônes de statut.
const BUBBLE_SPAWN_IN_CARD: Rect2i = Rect2i(9, 16, 22, 10)
const BUBBLE_RISE_MIN: float = 12.0
const BUBBLE_RISE_MAX: float = 20.0
## Elles ondulent de gauche à droite, de cette amplitude, à ces fréquences.
const BUBBLE_WOBBLE_PIXELS: float = 1.0
const BUBBLE_WOBBLE_HERTZ_MIN: float = 1.2
const BUBBLE_WOBBLE_HERTZ_MAX: float = 2.0
const BUBBLE_LIFE_MIN: float = 0.7
const BUBBLE_LIFE_MAX: float = 1.1
## La part des grosses bulles ; les autres sont petites.
const BIG_BUBBLE_PART: float = 0.5
## Une bulle éclate, ce temps, à la fin de sa vie.
const BUBBLE_POP_SECONDS: float = 0.1
## Au repos, une créature empoisonnée laisse monter de loin en loin une petite bulle, plus lente : son
## statut se voit sans distraire. Tous les tant de secondes, chaque créature empoisonnée affichée a
## cette chance d'en lâcher une.
const REST_BUBBLE_SECONDS: float = 1.5
const REST_BUBBLE_CHANCE: float = 0.4
const REST_BUBBLE_RISE: float = 7.0
const REST_BUBBLE_LIFE: float = 1.4

# --- Ambiance du terrain ------------------------------------------------------------------------------------

## Le nombre de lucioles de chaque terrain (id de data/terrains.csv) ; un terrain absent n'en a pas.
## Peu, et calmes : le joueur lit ses cartes longtemps.
const AMBIENCE_FIREFLIES: Dictionary[String, int] = {"marecage": 14}
## L'ambiance vit sur l'eau, à gauche du panneau de droite, hors des zones protégées (ProtectedArea) et
## de ces zones du décor : la dalle du plateau et la pierre de la zone de résolution
## (tools/art/interface/decor_marecage.py : BOARD, RESOLUTION), où elle brouillerait le plateau.
const AMBIENCE_AREA: Rect2i = ScreenLayout.BOARD_AREA
## (T20 : le plateau recentré, la pierre à sa gauche.)
const AMBIENCE_EXCLUDED: Array[Rect2i] = [Rect2i(116, 20, 306, 288), Rect2i(23, 120, 70, 86)]
## Une luciole dérive lentement autour de sa place, de cette amplitude au plus, à ces fréquences ; sa
## place est choisie pour que toute sa dérive reste dans l'ambiance (au plus FIREFLY_PLACE_TRIES essais).
const FIREFLY_WANDER_PIXELS: float = 5.0
const FIREFLY_WANDER_HERTZ_MIN: float = 0.04
const FIREFLY_WANDER_HERTZ_MAX: float = 0.12
const FIREFLY_PLACE_TRIES: int = 400
## Elle clignote : une période de ce temps, allumée cette part, par paliers (faible, moyenne, forte,
## moyenne, faible : les images de luciole.png).
const FIREFLY_PERIOD_MIN: float = 3.0
const FIREFLY_PERIOD_MAX: float = 6.0
const FIREFLY_LIT_PART: float = 0.6
const FIREFLY_STEPS: Array[int] = [0, 1, 2, 2, 1, 0]

## La brume : des nappes posées sur l'eau libre, chacune dans sa zone du décor, dont les volutes
## glissent lentement vers la droite. Sous la brume, l'eau du décor s'éclaircit d'un ton (MIST_LIGHTER,
## comme la brume dessinée dans le décor) ; hors de l'eau (berges, roseaux), rien. La trame
## (MIST_BAYER) est fixe à l'écran : quand les volutes avancent, la brume s'épaissit ou s'éclaircit sur
## place, sans pixels qui rampent.
const MARECAGE_MIST: Array[Rect2i] = [
	Rect2i(420, 24, 58, 130),  # le chenal de droite, entre la dalle et la berge, en haut
	Rect2i(420, 150, 58, 150),  # le chenal de droite, en bas
	Rect2i(0, 28, 116, 272),  # l'eau de gauche, autour de la pierre de résolution
	Rect2i(0, 300, 119, 60),  # la mare en bas à gauche
]
## Les nappes de chaque terrain : des Rect2i (un Dictionary ne peut pas typer des tableaux typés).
const AMBIENCE_MIST: Dictionary[String, Array] = {"marecage": MARECAGE_MIST}
## Une nappe est épaisse en son centre, nulle sur les bords de sa zone ; elle s'amincit aussi sur ce
## nombre de pixels près d'une zone interdite à l'ambiance (le plateau, une zone protégée) : jamais de
## bord net.
const MIST_EDGE_FADE: int = 6
## Au plus épais, cette part des pixels de l'eau.
const MIST_MAX_DENSITY: float = 1.0
## Les volutes : des traînées horizontales, une toutes les MIST_STREAK_ROWS rangées, qui ondulent (de
## MIST_STREAK_BEND radians) et se coupent MIST_STREAK_BREAKS fois sur MIST_WAVE_PERIOD pixels ; le
## motif se répète tous les MIST_WAVE_PERIOD pixels, et glisse vers la droite. Sous MIST_WAVE_FLOOR
## d'épaisseur, rien : de l'eau nue entre les traînées.
const MIST_WAVE_PERIOD: int = 96
const MIST_STREAK_ROWS: int = 16
const MIST_STREAK_BEND: float = 1.5
const MIST_STREAK_BREAKS: int = 1
const MIST_WAVE_FLOOR: float = 0.1
const MIST_SPEED_MIN: float = 1.5
const MIST_SPEED_MAX: float = 3.0
## Une matrice de Bayer 4×4 (seuils de 0 à 15).
const MIST_BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const MIST_BAYER_SIZE: int = 4
## Le ton d'eau du décor -> le ton plus clair qui le remplace sous la brume (les rampes Vase, Eau, Gris,
## Brume de la palette, comme UP dans decor_marecage.py).
const MIST_LIGHTER: Dictionary[Color, Color] = {
	Color8(14, 12, 22): Color8(12, 26, 24),  # Contour 1 -> Vase 1
	Color8(12, 26, 24): Color8(22, 48, 42),  # Vase 1 -> Vase 2
	Color8(22, 48, 42): Color8(34, 70, 58),  # Vase 2 -> Vase 3
	Color8(34, 70, 58): Color8(86, 124, 134),  # Vase 3 -> Gris 3
	Color8(22, 34, 76): Color8(22, 48, 42),  # Eau 1 -> Vase 2
	Color8(86, 124, 134): Color8(154, 176, 164),  # Gris 3 -> Brume 1
}

# --- Transitions entre les écrans --------------------------------------------------------------------------

## L'image d'avant le changement (une capture de l'écran) se défait par blocs carrés de ce côté, alignés
## sur la grille, en ce nombre de paliers : une diagonale tramée, du haut à gauche vers le bas à droite.
const TRANSITION_BLOCK: int = 8
const TRANSITION_STEPS: int = 8
## L'ordre des blocs : cette part vient de la diagonale, le reste de la trame de Bayer (MIST_BAYER).
const TRANSITION_SWEEP_PART: float = 0.6
## Avant-combat -> match ; match -> fenêtre de fin ; nouvelle partie ; l'écran titre (T31) vers une
## partie, et le menu vers l'écran titre.
const LAUNCH_TRANSITION_SECONDS: float = 0.45
const END_TRANSITION_SECONDS: float = 0.35
const NEW_MATCH_TRANSITION_SECONDS: float = 0.45
const TITLE_TRANSITION_SECONDS: float = 0.45
