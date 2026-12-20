class_name AnimationSettings
extends RefCounted
## Les réglages des animations du match (T15) : toutes les durées, en secondes, et toutes les
## amplitudes, en pixels natifs de l'écran (640×360). Aucune autre ligne du code n'en fixe.
##
## Chaque durée est multipliée par l'échelle de temps de la file d'animations (AnimationQueue.time_scale,
## TIME_SCALE par défaut) : 0,5 joue tout deux fois plus vite ; 0 joue tout instantanément, ce que font
## les tests de l'écran.
##
## Rythme visé : un tour de l'IA se suit à l'œil sans traîner. Une action courante (invocation, sort)
## dure un tiers de seconde ; une attaque, bond, impact, chiffres et retour, un peu moins d'une seconde.

## L'échelle de temps du jeu.
const TIME_SCALE: float = 1.0

# --- Survol ---------------------------------------------------------------------------------------

## Une carte de la main survolée se soulève de cette hauteur, en ce temps (hors de la file : le survol
## ne fait pas attendre).
const HOVER_LIFT_PIXELS: int = 4
const HOVER_LIFT_SECONDS: float = 0.08

# --- Cartes qui volent -----------------------------------------------------------------------------

## Une carte piochée, du deck à la main.
const DRAW_SECONDS: float = 0.2
## Les mains de départ, distribuées carte à carte avant le premier tour : plus vite.
const DEAL_SECONDS: float = 0.07
## Une carte invoquée, de la main à son emplacement.
const SUMMON_SECONDS: float = 0.3
## Une carte de l'adversaire vole de dos, et se retourne à cette part de son vol.
const REVEAL_AT_PART: float = 0.5
## Un jeton paraît sur son emplacement : il tombe de cette hauteur.
const TOKEN_SECONDS: float = 0.2
const TOKEN_DROP_PIXELS: int = 10
## Un sort, de la main à la zone de résolution, puis de la zone à la défausse.
const SPELL_CAST_SECONDS: float = 0.3
const SPELL_RESOLVE_SECONDS: float = 0.25
## Le temps qu'un sort lancé reste visible dans la zone de résolution avant son effet.
const SPELL_PAUSE_SECONDS: float = 0.2
## Une carte défaussée, de la main à la défausse.
const DISCARD_SECONDS: float = 0.25
## Une créature qui change d'emplacement (changement de ligne, avancée, effet).
const MOVE_SECONDS: float = 0.25

# --- Attaque ---------------------------------------------------------------------------------------

## La flèche de l'attaque s'allonge (AttackArrow) avant le bond.
const ARROW_SECONDS: float = 0.2
## Dès que l'attaquant bondit (ou que l'attaque finit sans bond), la flèche s'efface en ce temps : elle
## ne traîne pas sur les animations qui suivent.
const ARROW_FADE_SECONDS: float = 0.1
## L'attaquant bondit vers sa cible, puis revient à sa place.
const LUNGE_OUT_SECONDS: float = 0.15
const LUNGE_BACK_SECONDS: float = 0.2
## Il parcourt cette part du chemin vers sa cible, sans dépasser LUNGE_MAX_PIXELS.
const LUNGE_FRACTION: float = 0.6
const LUNGE_MAX_PIXELS: int = 40
## La cible touchée clignote en blanc, et tremble de quelques pixels, de gauche à droite.
const HIT_FLASH_SECONDS: float = 0.15
const HIT_SHAKE_PIXELS: int = 2
const HIT_SHAKE_STEPS: int = 4
## Les PV défilent jusqu'à leur nouvelle valeur, un point à la fois, en ce temps au plus.
const HP_ROLL_SECONDS: float = 0.25
const HP_ROLL_STEP_SECONDS: float = 0.06

# --- Chiffres qui montent ----------------------------------------------------------------------------

## Les dégâts (« -3 »), les soins (« +2 ») et « Raté » montent au-dessus de la carte, puis s'effacent.
## Ils durent au-delà de leur étape : l'animation suivante commence pendant qu'ils montent.
const FLOATING_TEXT_SECONDS: float = 0.6
const FLOATING_TEXT_RISE_PIXELS: int = 14
## Ils partent de cette part de la hauteur de la carte, depuis son haut.
const FLOATING_TEXT_START_PART: float = 1.0 / 3.0
## Ils restent opaques cette part de leur durée, puis s'effacent.
const FLOATING_TEXT_HOLD: float = 0.6

# --- Mort, poison, statuts -----------------------------------------------------------------------------

## La créature tuée disparaît en fondu ; l'écran tremble légèrement, de haut en bas.
const DEATH_SECONDS: float = 0.35
const SCREEN_SHAKE_PIXELS: int = 2
const SCREEN_SHAKE_STEPS: int = 4
const SCREEN_SHAKE_SECONDS: float = 0.16
## Le poison, en fin de tour : la créature sursaute, teintée de vert.
const POISON_SECONDS: float = 0.3
const POISON_JOLT_PIXELS: int = 3
## Le sursaut monte pendant cette part du temps, puis la carte retombe en rebondissant.
const POISON_JOLT_RISE_PART: float = 1.0 / 3.0
## Un statut qui arrive (poison, hémorragie), un soin : un éclair de sa couleur sur la carte.
const STATUS_FLASH_SECONDS: float = 0.2

# --- Marqueurs de statut de la carte zoomée (T21) ----------------------------------------------------

## Les marqueurs du poison et de l'hémorragie s'animent légèrement sur la carte zoomée (bible, sections 6
## et 8) : des images dessinées d'avance (interface/statuts/<nom>.png, 4 images de 16×16), posées à un
## pixel entier, sans rotation ni agrandissement. L'horloge avance par pas de STATUS_TICK_SECONDS (8 pas
## par seconde, la cadence des animations du décor) ; chaque statut dit quelle image montrer à chaque pas
## de son cycle. L'image 0 est celle du repos : à l'échelle de temps 0, la carte ne montre qu'elle.
const STATUS_TICK_SECONDS: float = 0.125
## Le poison : une image tous les deux pas, en boucle (la bulle sous le crâne, dans son nez, dans ses
## yeux, au-dessus de son front) : un cycle d'une seconde.
## L'hémorragie : la goutte au repos 0,75 s, puis la perle gonfle, se détache et s'écrase (1,25 s).
const STATUS_CYCLES: Dictionary[String, Array] = {
	"poison": [0, 0, 1, 1, 2, 2, 3, 3],
	"hemorragie": [0, 0, 0, 0, 0, 0, 1, 1, 2, 3],
}

# --- Compteurs, bandeau de phase ---------------------------------------------------------------------

## Le compteur d'objectif qui monte pulse : un cadre doré grandit autour de l'icône allumée.
const COUNTER_PULSE_SECONDS: float = 0.45
const COUNTER_PULSE_GROW_PIXELS: int = 4
## Le bandeau de phase : son texte glisse depuis la droite jusqu'à sa place.
const PHASE_SLIDE_SECONDS: float = 0.2
const PHASE_SLIDE_PIXELS: int = 24
## Un commandant activé clignote.
const COMMANDER_FLASH_SECONDS: float = 0.2

# --- Engagement (T23) ----------------------------------------------------------------------------------

## Une carte (ou un commandant) qui s'engage pivote d'un quart de tour dans le sens horaire jusqu'à être
## couchée ; qui se dégage, dans l'autre sens jusqu'à être debout. Autour du centre de son emplacement, en
## PIVOT_STEPS images intermédiaires à angles égaux (3 : 22,5°, 45°, 67,5°), chacune tenue
## PIVOT_SECONDS / PIVOT_STEPS, puis la carte se pose à l'angle droit. C'est la seule rotation que permet la
## bible (section 8). L'attaquant se couche pendant que la flèche de son attaque s'allonge (ARROW_SECONDS,
## pas moins) : l'attaque ne dure pas plus longtemps qu'avant.
const PIVOT_SECONDS: float = 0.15
const PIVOT_STEPS: int = 3

# --- Tour de l'IA --------------------------------------------------------------------------------------

## Si son délai s'écoule pendant une animation, l'IA attend sa fin, puis encore ce court instant avant
## sa prochaine action : le joueur a le temps de voir ce qui vient de se passer.
const AI_PAUSE_AFTER_ANIMATION_SECONDS: float = 0.25

# --- Couleurs ------------------------------------------------------------------------------------------

## L'éclair d'un coup, d'un soin, du poison et de l'hémorragie : la teinte posée sur la carte. Couleurs
## de la palette (docs/art/praedoria.gpl) : le poison prend le vert jaune des roseaux.
const HIT_FLASH_COLOR: Color = PixelTheme.TEXT
const HEAL_COLOR: Color = PixelTheme.HP_GREEN
const POISON_COLOR: Color = Color8(132, 144, 58)
const HEMORRHAGE_COLOR: Color = PixelTheme.RED
## La couleur des chiffres de dégâts et de soins.
const DAMAGE_TEXT_COLOR: Color = PixelTheme.RED
const HEAL_TEXT_COLOR: Color = PixelTheme.HP_GREEN
const POISON_TEXT_COLOR: Color = Color8(176, 178, 90)
const MISS_TEXT_COLOR: Color = PixelTheme.TEXT_MUTED
const MISS_TEXT: String = "Raté"
## Le cadre qui pulse autour du compteur d'objectif.
const COUNTER_PULSE_COLOR: Color = PixelTheme.GOLD
