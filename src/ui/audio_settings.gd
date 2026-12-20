class_name AudioSettings
extends RefCounted
## Les réglages du son (T16), en un seul endroit : les volumes de la musique et des effets que règle le
## joueur, et les constantes du mixage (volume propre de chaque son, variation de hauteur, plafonds,
## intervalles). Aucune autre ligne du code n'en fixe.
##
## Les volumes du joueur vont de 0 (muet) à MAX_LEVEL, réglables séparément, et sont gardés d'une
## partie à l'autre dans un fichier de réglages (user://reglages.cfg ; sous Windows,
## %APPDATA%\Godot\app_userdata\Praedoria\reglages.cfg). Sans chemin, rien n'est lu ni écrit (les
## tests).
##
## Un cran est perçu comme un pas égal : le gain suit le carré du niveau (7/10 ≈ −6 dB, 5/10 ≈ −12 dB).
## Par défaut, la musique est à 7/10, environ 6 dB sous les effets à 10/10 : les effets restent
## audibles par-dessus.

const DEFAULT_PATH: String = "user://reglages.cfg"
const SECTION: String = "audio"
const MUSIC_KEY: String = "musique"
const EFFECTS_KEY: String = "effets"
const MAX_LEVEL: int = 10
const DEFAULT_MUSIC_LEVEL: int = 7
const DEFAULT_EFFECTS_LEVEL: int = 10

# --- Mixage --------------------------------------------------------------------------------------------

## Le volume propre de chaque son, en dB, ajouté à celui de son bus ; 0 pour les autres. Réglé sans
## écouter, sur la mesure des fichiers (RMS, crête) : la musique de combat, fournie par Gabriel, est
## 3,4 dB plus forte que celle d'avant-combat (RMS −17,2 contre −20,6 dBFS) : baissée de 3 dB. Les
## jingles (RMS −21,1 et −22,1 dBFS) étaient 4 à 5 dB sous la musique de combat : remontés de 3 dB, la
## fin du match ne paraît pas plus faible que le combat (crêtes encore sous −5 dBFS). Les effets ont
## été harmonisés à leur fabrication (tools/audio/).
const SOUND_VOLUME_DB: Dictionary[SoundTable.Sound, float] = {
	SoundTable.Sound.BATTLE_MUSIC: -3.0,
	SoundTable.Sound.VICTORY: 3.0,
	SoundTable.Sound.DEFEAT: 3.0,
}
## La hauteur d'un effet varie au hasard de ± cette part à chaque fois : la même carte piochée cinq
## fois de suite (la main de départ, une carte toutes les 0,07 s) ne sonne pas comme une mitraillette.
const PITCH_VARIATION: Dictionary[SoundTable.Sound, float] = {
	SoundTable.Sound.CARD_DRAWN: 0.08,
	SoundTable.Sound.CARD_PLAYED: 0.05,
	SoundTable.Sound.SUMMON: 0.04,
	SoundTable.Sound.HIT_WOUNDS: 0.06,
	SoundTable.Sound.HIT_NO_DAMAGE: 0.06,
	SoundTable.Sound.CREATURE_KILLED: 0.04,
	SoundTable.Sound.FEATHER: 0.08,
	SoundTable.Sound.PHASE: 0.05,
}
## Les effets qui peuvent sonner en même temps (la réserve de lecteurs, créée une fois pour toutes).
## Au-delà, l'effet le plus ancien laisse sa place.
const EFFECT_VOICES: int = 8
## Un même effet sonne au plus tant de fois à la fois ; au-delà, sa voix la plus ancienne repart sur
## le nouveau : une rafale ne couvre pas tout le reste.
const MAX_VOICES_PER_SOUND: int = 2
## Le temps minimal entre deux départs d'un même effet, en millisecondes : balayer la main à la souris
## ne mitraille pas.
const MIN_INTERVALS_MS: Dictionary[SoundTable.Sound, int] = {
	SoundTable.Sound.HOVER: 90,
}

# --- Trace de débogage ----------------------------------------------------------------------------------

## Avec cet argument (`godot --path . -- --trace-sons`), chaque moment d'animation et chaque son lancé
## s'écrivent dans la console, avec l'heure (secondes depuis le lancement) : pour vérifier sans écouter
## qu'un son part au bon instant.
const TRACE_ARGUMENT: String = "--trace-sons"
const TRACE_PREFIX: String = "[sons]"

## Le fichier des réglages ; vide, aucun.
var path: String = ""
var music_level: int = DEFAULT_MUSIC_LEVEL
var effects_level: int = DEFAULT_EFFECTS_LEVEL


func _init(file_path: String = "") -> void:
	path = file_path


static func clamp_level(level: int) -> int:
	return clampi(level, 0, MAX_LEVEL)


## Le gain d'un niveau, en dB. Le niveau 0 est muet (le bus est coupé).
static func level_to_db(level: int) -> float:
	var ratio: float = float(clamp_level(level)) / float(MAX_LEVEL)
	return linear_to_db(ratio * ratio)


## Le volume propre de ce son, en dB.
static func sound_volume_db(sound: SoundTable.Sound) -> float:
	return SOUND_VOLUME_DB.get(sound, 0.0)


## La variation de hauteur de ce son (± cette part), 0 s'il n'en a pas.
static func pitch_variation(sound: SoundTable.Sound) -> float:
	return PITCH_VARIATION.get(sound, 0.0)


## Lit les réglages du fichier, s'il existe ; une valeur absente ou hors bornes garde ou borne le
## réglage.
func load_file() -> void:
	if path == "" or not FileAccess.file_exists(path):
		return
	var config := ConfigFile.new()
	var error: Error = config.load(path)
	if error != OK:
		push_warning("Réglages illisibles (%s) : %s." % [path, error_string(error)])
		return
	music_level = clamp_level(int(config.get_value(SECTION, MUSIC_KEY, music_level)))
	effects_level = clamp_level(int(config.get_value(SECTION, EFFECTS_KEY, effects_level)))


## Écrit les réglages dans le fichier, en gardant ses autres sections.
func save_file() -> void:
	if path == "":
		return
	var config := ConfigFile.new()
	if FileAccess.file_exists(path):
		config.load(path)
	config.set_value(SECTION, MUSIC_KEY, music_level)
	config.set_value(SECTION, EFFECTS_KEY, effects_level)
	var error: Error = config.save(path)
	if error != OK:
		push_warning("Réglages impossibles à écrire (%s) : %s." % [path, error_string(error)])
