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
## écouter, sur la mesure des fichiers (intensité intégrée, crête) : les deux musiques sont fabriquées
## à la même intensité (−18 LUFS, tools/audio/), sans correction. Les jingles (−17,4 et −19,1 LUFS)
## sont remontés de 3 dB : la fin du match ne paraît pas plus faible que le combat (crêtes encore sous
## −5 dBFS). Les effets ont été harmonisés à leur fabrication. T28 : la pioche, un clic de 0,08 s presque
## aussi intense qu'un coup (−19,9 dBFS RMS), était bien trop forte pour un geste de chaque tour : 9 dB
## de moins la placent entre le survol et le bouton.
const SOUND_VOLUME_DB: Dictionary[SoundTable.Sound, float] = {
	SoundTable.Sound.VICTORY: 3.0,
	SoundTable.Sound.DEFEAT: 3.0,
	SoundTable.Sound.CARD_DRAWN: -9.0,
}
## La hauteur d'un effet varie au hasard de ± cette part à chaque fois : la même carte piochée deux
## fois de suite ne sonne pas deux fois pareil.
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
## ne mitraille pas ; la main de départ non plus (T28 : dix cartes distribuées en 0,7 s, une toutes les
## 0,07 s, faisaient dix clics, une rafale de mitraillette). Entre-temps, la carte vole sans son. La
## pioche d'un tour (une carte toutes les 0,2 s, AnimationSettings.DRAW_SECONDS) sonne à chaque carte.
const MIN_INTERVALS_MS: Dictionary[SoundTable.Sound, int] = {
	SoundTable.Sound.HOVER: 90,
	SoundTable.Sound.CARD_DRAWN: 180,
}
## Une rafale d'un même effet (T28) : ses demandes se suivent à BURST_GAP_MS au plus les unes des autres.
## Chaque son qui part dans la rafale est plus doux que le précédent de BURST_SOFTENING_DB, au plus de
## BURST_MAX_SOFTENING_DB : la main de départ fait quatre sons espacés qui s'éteignent (−9, −12, −15,
## −18 dB), comme une donne, au lieu de dix clics à pleine force. Deux cartes piochées par un effet (à
## 0,2 s d'intervalle) font une rafale : la seconde un peu plus douce. Un silence plus long (le bandeau de
## phase qui glisse entre la donne et la pioche du premier tour), et la rafale suivante repart au volume
## propre du son.
const BURST_GAP_MS: Dictionary[SoundTable.Sound, int] = {
	SoundTable.Sound.CARD_DRAWN: 250,
}
const BURST_SOFTENING_DB: Dictionary[SoundTable.Sound, float] = {
	SoundTable.Sound.CARD_DRAWN: 3.0,
}
const BURST_MAX_SOFTENING_DB: float = 9.0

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


## Le volume de ce son quand il part le `rank`-ième (à partir de 0) dans une rafale : son volume propre,
## adouci de BURST_SOFTENING_DB par son déjà parti dans la rafale, au plus de BURST_MAX_SOFTENING_DB.
static func burst_volume_db(sound: SoundTable.Sound, rank: int) -> float:
	var step: float = BURST_SOFTENING_DB.get(sound, 0.0)
	return sound_volume_db(sound) - minf(rank * step, BURST_MAX_SOFTENING_DB)


## Ce son s'adoucit quand il part en rafale.
static func softens_in_bursts(sound: SoundTable.Sound) -> bool:
	return BURST_SOFTENING_DB.has(sound) and BURST_GAP_MS.has(sound)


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
