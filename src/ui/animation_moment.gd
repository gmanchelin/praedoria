class_name AnimationMoment
extends RefCounted
## Un moment d'une animation du match (T15), que la file d'animations annonce par son signal
## AnimationQueue.moment_reached, au bon instant de l'animation : les bruitages (T16) et les
## particules (T19) s'y branchent, sans connaître les animations.
##
## Exemple : le coup d'une attaque annonce IMPACT quand l'attaquant touche sa cible, pas quand il
## bondit (ATTACK_LUNGE).
##
## Une carte cachée (la pioche de l'adversaire, une carte de sa main) n'est jamais donnée : `card`
## vaut alors null.

## Une carte quitte le deck pour la main (rect : le deck).
const CARD_DRAWN: StringName = &"card_drawn"
## Une carte quitte la main pour le plateau ou la zone de résolution (rect : sa place dans la main).
const CARD_PLAYED: StringName = &"card_played"
## Une carte qui volait arrive à destination : main, emplacement, zone de résolution, défausse (rect :
## sa destination ; `event` dit d'où elle vient).
const CARD_LANDED: StringName = &"card_landed"
## Une créature ou un artéfact se pose sur son emplacement, depuis la main ou la défausse (rect :
## l'emplacement). Un jeton : TOKEN_CREATED.
const SUMMON: StringName = &"summon"
const TOKEN_CREATED: StringName = &"token_created"
## Un sort arrive dans la zone de résolution (rect : la zone).
const SPELL_CAST: StringName = &"spell_cast"
## Le sort résolu, ou sans effet (`event` : spell_fizzled), part en défausse (rect : la zone).
const SPELL_RESOLVED: StringName = &"spell_resolved"
## L'attaquant (ou le défenseur qui riposte) bondit vers sa cible (rect : l'attaquant).
const ATTACK_LUNGE: StringName = &"attack_lunge"
## Le coup touche : la cible perd `amount` PV (rect : la cible ; `kind` : MatchEvents.DamageKind).
## Un coup d'attaque qui ne fait aucun dégât (Défense trop haute) : BLOCKED.
const IMPACT: StringName = &"impact"
const BLOCKED: StringName = &"blocked"
## L'attaque est ratée (rect : la cible visée).
const ATTACK_MISSED: StringName = &"attack_missed"
## La créature tuée commence à disparaître en fondu (rect : son emplacement).
const DEATH_START: StringName = &"death_start"
## L'écran tremble (une mort).
const SCREEN_SHAKE: StringName = &"screen_shake"
## Le poison frappe en fin de tour (rect : la créature ; amount : ses dégâts).
const POISON_TICK: StringName = &"poison_tick"
## Une créature devient empoisonnée, ou subit Hémorragie (`event` le dit ; rect : la créature).
const STATUS_APPLIED: StringName = &"status_applied"
## Une créature récupère `amount` PV (rect : la créature).
const HEAL: StringName = &"heal"
## Le compteur d'objectif d'un joueur monte (rect : l'icône qui s'allume ; amount : le compteur).
const COUNTER_PULSE: StringName = &"counter_pulse"
## Le bandeau de phase glisse vers la nouvelle phase (rect : le bandeau).
const PHASE_SLIDE: StringName = &"phase_slide"
## Un commandant s'active (rect : sa carte).
const COMMANDER_ACTIVATED: StringName = &"commander_activated"
## T23 : une carte ou un commandant s'engage, et commence à pivoter jusqu'à être couché ; ou se dégage, et
## commence à pivoter jusqu'à être debout (rect : la carte une fois couchée, ou debout ; card : null pour un
## commandant). Au début du tour, toutes les cartes du joueur se dégagent au même instant.
const CARD_TAPPED: StringName = &"card_tapped"
const CARD_UNTAPPED: StringName = &"card_untapped"
## Une carte de la main part en défausse (rect : la défausse).
const CARD_DISCARDED: StringName = &"card_discarded"
## Le match est fini : victoire ou match nul (player_index : le vainqueur, -1 pour un nul).
const MATCH_ENDED: StringName = &"match_ended"

## Le nom du moment, l'une des constantes ci-dessus.
var name: StringName = &""
## Le rectangle de l'écran concerné, en pixels natifs (640×360).
var rect: Rect2i = Rect2i()
## La carte concernée, ou null (aucune, ou cachée).
var card: CardInstance = null
## Le joueur concerné : celui de la carte, ou celui qui agit ; -1 s'il n'y en a pas.
var player_index: int = -1
## Les dégâts, les soins, ou la valeur du compteur ; 0 sinon.
var amount: int = 0
## Le type des dégâts (MatchEvents.DamageKind) pour IMPACT et BLOCKED ; -1 sinon.
var kind: int = -1
## L'événement du moteur que ce moment anime, et ses arguments.
var event: StringName = &""
var args: Array = []


func _init(moment_name: StringName, moment_rect: Rect2i, moment_card: CardInstance = null, moment_player: int = -1) -> void:
	name = moment_name
	rect = moment_rect
	card = moment_card
	player_index = moment_player


## Le centre du rectangle : là où partent un son stéréo ou des particules.
func center() -> Vector2i:
	return rect.position + rect.size / 2
