class_name WorldSettings
extends RefCounted
## Les réglages de l'exploration, en un seul endroit : tailles, vitesses, rectangles, touches.

const TILE: int = 16
const MAPS_FOLDER: String = "res://data/maps/"
const IMAGES_FOLDER: String = "res://data/images/monde/"
## Où commence l'ébauche : la carte, la case, le sens du regard.
const START_MAP: String = "village"
const START_CELL: Vector2i = Vector2i(24, 17)
const HERO_LOOK: String = "heros_guerrier"

## Cases par seconde.
const HERO_SPEED: float = 5.5
## Quand la touche de course est tenue.
const HERO_RUN_SPEED: float = 10.0
const RUN_KEY: Key = KEY_SHIFT
const VILLAGER_SPEED: float = 2.5
## Un habitant qui flâne attend entre deux pas, en secondes.
const STROLL_PAUSE_MIN: float = 1.2
const STROLL_PAUSE_MAX: float = 4.0

## Une image de personnage, plus haute que sa case : la tête dépasse vers le haut.
const WALKER_SIZE: Vector2i = Vector2i(16, 24)
const WALKER_OFFSET: Vector2 = Vector2(0, -10)

const DIALOGUE_BOX: Rect2i = Rect2i(80, 278, 480, 72)
const DIALOGUE_MARGIN: int = 10
const DIALOGUE_LETTERS_PER_SECOND: float = 70.0
const PLACE_NAME_TOP: int = 14
const PLACE_NAME_SECONDS: float = 2.2
const HELP_TEXT: String = "Flèches ou ZQSD : marcher    Maj : courir    Entrée ou Espace : parler    ou un clic    Échap : écran titre"
const HELP_TOP: int = 344
const TRANSITION_SECONDS: float = 0.4
const FIREFLIES: Dictionary[String, int] = {"village": 44}

## Les touches par leur place sur le clavier : W A S D sont Z Q S D sur un clavier français.
const DIRECTION_KEYS: Dictionary[Key, Vector2i] = {
	KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT,
	KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT,
}
const TALK_KEYS: Array[Key] = [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]
