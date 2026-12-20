class_name SoundMoments
extends RefCounted
## Les moments sonores du jeu (T16), et le son de chacun : la seule table qui relie un moment à un
## fichier. Le code demande un moment (SoundPlayer.play), jamais un nom de fichier.
##
## Un effet se trouve dans data/audio/sfx/<nom>.wav (bus Effets) ; une musique ou un jingle dans
## data/audio/<nom>.ogg (bus Musique). Les crédits de chaque fichier : data/audio/CREDITS.md. La
## boucle d'une musique de fond est réglée dans l'import de son fichier.

enum Moment {
	## Une carte arrive dans la main.
	CARD_DRAWN,
	## Une carte quitte la main pour être jouée.
	CARD_PLAYED,
	## Une créature ou un artéfact se pose sur son emplacement.
	SUMMON,
	## Un sort se lance.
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
	## Le bandeau de phase change.
	PHASE,
	## Un Oiseau est touché : des plumes volent (en plus du coup).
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

## Aucun moment (un match nul n'a pas de jingle).
const NO_MOMENT: int = -1

const SOUND_NAMES: Dictionary[Moment, String] = {
	Moment.CARD_DRAWN: "carte_piochee",
	Moment.CARD_PLAYED: "carte_jouee",
	Moment.SUMMON: "invocation",
	Moment.SPELL: "sort",
	Moment.HIT_WOUNDS: "coup_blesse",
	Moment.HIT_NO_DAMAGE: "coup_sans_degat",
	Moment.CREATURE_KILLED: "creature_tuee",
	Moment.POISON: "poison",
	Moment.HEAL: "soin",
	Moment.OBJECTIVE_COUNTER: "compteur_objectif",
	Moment.BUTTON: "bouton",
	Moment.HOVER: "survol",
	Moment.PHASE: "phase",
	Moment.FEATHER: "plume",
	Moment.VICTORY: "victoire",
	Moment.DEFEAT: "defaite",
	Moment.PRE_COMBAT_MUSIC: "avant_combat",
	Moment.BATTLE_MUSIC: "battle_music",
}

## Les moments du bus Musique : une seule à la fois, la suivante remplace la précédente. Les autres
## sont des effets, qui se superposent.
const MUSIC_MOMENTS: Array[Moment] = [
	Moment.VICTORY, Moment.DEFEAT, Moment.PRE_COMBAT_MUSIC, Moment.BATTLE_MUSIC,
]

## Le temps minimal entre deux départs d'un même effet, en millisecondes : balayer la main à la souris
## ne mitraille pas.
const MIN_INTERVALS_MS: Dictionary[Moment, int] = {
	Moment.HOVER: 90,
}


static func sound_name(moment: Moment) -> String:
	return SOUND_NAMES[moment]


static func is_music(moment: Moment) -> bool:
	return MUSIC_MOMENTS.has(moment)


## Le jingle de la fin du match, ou NO_MOMENT. Contre l'IA (ai_player_index ≥ 0), le joueur entend sa
## victoire ou sa défaite ; à deux sur le même écran, le gagnant est devant l'écran : victoire. Un
## match nul (un bug, d'après l'écran de fin) n'a pas de jingle.
static func end_jingle(outcome: MatchState.Outcome, winner_index: int, ai_player_index: int) -> int:
	if outcome != MatchState.Outcome.VICTORY:
		return NO_MOMENT
	if ai_player_index >= 0 and winner_index == ai_player_index:
		return Moment.DEFEAT
	return Moment.VICTORY
