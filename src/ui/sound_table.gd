class_name SoundTable
extends RefCounted
## Les sons du jeu (T16), et ce qui les déclenche : la seule table qui relie un moment du match à un
## son, et un son à son fichier. Le code demande un son (SoundPlayer.play) ou annonce un moment
## d'animation (SoundPlayer.play_moment), jamais un nom de fichier.
##
## Les moments du combat viennent de la file d'animations (AnimationQueue.moment_reached, T15) : un son
## part à l'instant même de l'image qu'il accompagne (le coup à l'impact, pas au bond de l'attaquant).
## Hors de la file : un bouton sonne à l'appui, une carte au survol, et l'écran choisit la musique
## (avant-combat, puis combat).
##
## Un effet se trouve dans data/audio/sfx/<nom>.wav (bus Effets) ; une musique ou un jingle dans
## data/audio/<nom>.ogg (bus Musique). Les crédits de chaque fichier : data/audio/CREDITS.md. La
## boucle d'une musique de fond est réglée dans l'import de son fichier. Volumes, hauteurs et
## plafonds de chaque son : AudioSettings.
##
## Ajouter un son : déposer le fichier, le créditer, l'ajouter à Sound et à FILE_NAMES, puis le relier
## à son moment dans MOMENT_SOUNDS (ou le jouer depuis l'écran, s'il n'accompagne aucune animation).

enum Sound {
	## Une carte quitte le deck pour la main.
	CARD_DRAWN,
	## Une carte quitte la main pour être jouée.
	CARD_PLAYED,
	## Une créature, un artéfact ou un jeton se pose sur son emplacement.
	SUMMON,
	## Un sort arrive dans la zone de résolution ; un commandant s'active.
	SPELL,
	## Un coup qui blesse, à l'impact.
	HIT_WOUNDS,
	## Un coup sans dégât (la Défense l'arrête), à l'impact.
	HIT_NO_DAMAGE,
	## Une créature meurt.
	CREATURE_KILLED,
	## Le poison ronge une créature.
	POISON,
	## Une créature est soignée.
	HEAL,
	## Le compteur d'objectif d'un joueur monte.
	OBJECTIVE_COUNTER,
	## Un bouton est pressé.
	BUTTON,
	## La souris passe sur une carte.
	HOVER,
	## Le bandeau de phase glisse vers la nouvelle phase.
	PHASE,
	## Un Oiseau est blessé : des plumes volent (en plus du coup).
	FEATHER,
	## Le jingle de la victoire.
	VICTORY,
	## Le jingle de la défaite, quand le joueur perd contre l'IA.
	DEFEAT,
	## La musique de l'écran d'avant-combat, en boucle.
	PRE_COMBAT_MUSIC,
	## La musique du combat, en boucle après son intro.
	BATTLE_MUSIC,
}

## Aucun son (un match nul n'a pas de jingle).
const NO_SOUND: int = -1

## Le son de chaque moment d'animation (AnimationMoment). Deux cas particuliers, dans sounds_for :
## un IMPACT sans dégât sonne comme BLOCKED, et un Oiseau blessé ajoute ses plumes. MATCH_ENDED joue le
## jingle du joueur (end_jingle), sur le bus Musique.
const MOMENT_SOUNDS: Dictionary[StringName, Sound] = {
	AnimationMoment.CARD_DRAWN: Sound.CARD_DRAWN,
	AnimationMoment.CARD_PLAYED: Sound.CARD_PLAYED,
	AnimationMoment.SUMMON: Sound.SUMMON,
	AnimationMoment.TOKEN_CREATED: Sound.SUMMON,
	AnimationMoment.SPELL_CAST: Sound.SPELL,
	AnimationMoment.COMMANDER_ACTIVATED: Sound.SPELL,
	AnimationMoment.IMPACT: Sound.HIT_WOUNDS,
	AnimationMoment.BLOCKED: Sound.HIT_NO_DAMAGE,
	AnimationMoment.DEATH_START: Sound.CREATURE_KILLED,
	AnimationMoment.POISON_TICK: Sound.POISON,
	AnimationMoment.HEAL: Sound.HEAL,
	AnimationMoment.COUNTER_PULSE: Sound.OBJECTIVE_COUNTER,
	AnimationMoment.PHASE_SLIDE: Sound.PHASE,
}

## Les moments muets, choisis : le bond de l'attaquant (le coup sonne à l'impact), la carte qui se pose
## (son invocation ou son sort sonnent déjà), le sort qui part en défausse, l'attaque ratée, la
## secousse de l'écran (la mort sonne déjà), le statut qui arrive (le poison sonne quand il frappe), la
## carte défaussée de la main ; la carte qui pivote en s'engageant ou en se dégageant (T23 : pas encore de
## son, l'attaque ou le début du tour sonnent déjà).
const SILENT_MOMENTS: Array[StringName] = [
	AnimationMoment.ATTACK_LUNGE,
	AnimationMoment.CARD_LANDED,
	AnimationMoment.SPELL_RESOLVED,
	AnimationMoment.ATTACK_MISSED,
	AnimationMoment.SCREEN_SHAKE,
	AnimationMoment.STATUS_APPLIED,
	AnimationMoment.CARD_DISCARDED,
	AnimationMoment.CARD_TAPPED,
	AnimationMoment.CARD_UNTAPPED,
]

## Le fichier de chaque son, sans son extension.
const FILE_NAMES: Dictionary[Sound, String] = {
	Sound.CARD_DRAWN: "carte_piochee",
	Sound.CARD_PLAYED: "carte_jouee",
	Sound.SUMMON: "invocation",
	Sound.SPELL: "sort",
	Sound.HIT_WOUNDS: "coup_blesse",
	Sound.HIT_NO_DAMAGE: "coup_sans_degat",
	Sound.CREATURE_KILLED: "creature_tuee",
	Sound.POISON: "poison",
	Sound.HEAL: "soin",
	Sound.OBJECTIVE_COUNTER: "compteur_objectif",
	Sound.BUTTON: "bouton",
	Sound.HOVER: "survol",
	Sound.PHASE: "phase",
	Sound.FEATHER: "plume",
	Sound.VICTORY: "victoire",
	Sound.DEFEAT: "defaite",
	Sound.PRE_COMBAT_MUSIC: "avant_combat",
	Sound.BATTLE_MUSIC: "battle_music",
}

## Les sons du bus Musique : un seul à la fois, le suivant remplace le précédent. Les autres sont des
## effets, qui se superposent.
const MUSIC_SOUNDS: Array[Sound] = [
	Sound.VICTORY, Sound.DEFEAT, Sound.PRE_COMBAT_MUSIC, Sound.BATTLE_MUSIC,
]


static func file_name(sound: Sound) -> String:
	return FILE_NAMES[sound]


static func is_music(sound: Sound) -> bool:
	return MUSIC_SOUNDS.has(sound)


## Les effets de ce moment d'animation, dans l'ordre ; vide pour un moment muet. MATCH_ENDED n'en a
## aucun : son jingle est une musique (end_jingle).
static func sounds_for(moment: AnimationMoment) -> Array[Sound]:
	var sounds: Array[Sound] = []
	if not MOMENT_SOUNDS.has(moment.name):
		return sounds
	var sound: Sound = MOMENT_SOUNDS[moment.name]
	if moment.name == AnimationMoment.IMPACT and moment.amount <= 0:
		sound = Sound.HIT_NO_DAMAGE
	sounds.append(sound)
	if sound == Sound.HIT_WOUNDS and _is_a_bird(moment):
		sounds.append(Sound.FEATHER)
	return sounds


## Le jingle de la fin du match, ou NO_SOUND. Contre l'IA (ai_player_index ≥ 0), le joueur entend sa
## victoire ou sa défaite ; à deux sur le même écran, le gagnant est devant l'écran : victoire. Un
## match nul (winner_index < 0 ; un bug, d'après l'écran de fin) n'a pas de jingle.
static func end_jingle(winner_index: int, ai_player_index: int) -> int:
	if winner_index < 0:
		return NO_SOUND
	if ai_player_index >= 0 and winner_index == ai_player_index:
		return Sound.DEFEAT
	return Sound.VICTORY


## La carte touchée est un Oiseau : une créature (pas un jeton) du camp des Oiseaux.
static func _is_a_bird(moment: AnimationMoment) -> bool:
	if moment.card == null or moment.card.is_token:
		return false
	return ImageLibrary.people_of_player(moment.player_index) == ImageLibrary.BIRDS
