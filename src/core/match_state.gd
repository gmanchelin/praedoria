class_name MatchState
extends RefCounted
## L'état d'un match, sans aucune règle : c'est Match qui le fait évoluer.

## Les phases d'un tour (GDD, Déroulement d'un tour), précédées de l'attente du début du match.
enum Phase { NOT_STARTED, DRAW, MAIN, COMBAT, END }
## TIE : match nul, quand la limite de tours est dépassée.
enum Outcome { IN_PROGRESS, VICTORY, TIE }
## Ce que le moteur attend, et de qui (voir Match.awaited_decision) :
## - PLAY : le joueur actif agit librement (invoquer, lancer un sort, attaquer, finir sa phase…) ;
## - RESPOND : l'adversaire du joueur actif peut jouer un sort rapide, ou passer. Soit en réponse au
##   sort ou à l'attaque en cours, avant leur résolution ; soit juste après une autre action du joueur
##   actif (invocation, capacité, changement de ligne) ;
## - PHASE_WINDOW : pendant la pioche ou la fin de tour, un joueur peut jouer un sort rapide, ou passer ;
## - NEW_ATTACK_TARGET : une réponse a amené une créature sur la ligne visée, ou détruit la cible, ou
##   l'a mise hors de portée, ou a changé la portée de l'attaquant : l'attaquant choisit à nouveau sa
##   cible, ou y renonce (replay) ;
## - HAND_DISCARD : le joueur actif défausse jusqu'à 8 cartes en fin de tour ;
## - TERRAIN_TOKEN : au début de sa phase principale, le joueur actif invoque le jeton que propose le
##   terrain (le Têtard du Marécage), ou passe ;
## - EFFECT_DISCARD : l'effet d'un commandant demande au joueur actif de défausser une carte de son
##   choix (Litoria, Prêtresse du Grand-Étang) ;
## - DECK_ORDER : le joueur actif remet les cartes qu'il regarde sur son deck, dans l'ordre de son
##   choix (Bubos, Grand-Duc Stratège).
enum Decision {
	NONE, PLAY, RESPOND, PHASE_WINDOW, NEW_ATTACK_TARGET, HAND_DISCARD, TERRAIN_TOKEN, EFFECT_DISCARD,
	DECK_ORDER,
}

var players: Array[PlayerState] = []
var active_player_index: int = 0
## Tours joués depuis le début du match, ceux des deux joueurs comptent : 1, 2, 3…
var turn_number: int = 0
var phase: Phase = Phase.NOT_STARTED
var outcome: Outcome = Outcome.IN_PROGRESS
## -1 tant qu'il n'y a pas de vainqueur, et en cas de match nul.
var winner_index: int = -1
## Les sorts en cours de résolution : celui qu'on vient de lancer, et la réponse éventuelle.
var resolution_zone: Array[CardInstance] = []


func active_player() -> PlayerState:
	return players[active_player_index]


func opponent_of(player_index: int) -> PlayerState:
	return players[(player_index + 1) % RulesConfig.PLAYER_COUNT]


func is_over() -> bool:
	return outcome != Outcome.IN_PROGRESS
