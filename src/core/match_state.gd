class_name MatchState
extends RefCounted
## L'état d'un match, sans aucune règle : c'est Match qui le fait évoluer.

## Les phases d'un tour (GDD, Déroulement d'un tour), précédées de l'attente du début du match.
enum Phase { NOT_STARTED, DRAW, MAIN, COMBAT, END }
## TIE : match nul, quand la limite de tours est dépassée.
enum Outcome { IN_PROGRESS, VICTORY, TIE }

var players: Array[PlayerState] = []
var active_player_index: int = 0
## Tours joués depuis le début du match, ceux des deux joueurs comptent : 1, 2, 3…
var turn_number: int = 0
var phase: Phase = Phase.NOT_STARTED
## Cartes que le joueur actif doit encore défausser en fin de tour pour revenir à 8 en main.
## Tant qu'il en reste, le tour attend son choix.
var pending_hand_discards: int = 0
var outcome: Outcome = Outcome.IN_PROGRESS
## -1 tant qu'il n'y a pas de vainqueur, et en cas de match nul.
var winner_index: int = -1


func active_player() -> PlayerState:
	return players[active_player_index]


func is_over() -> bool:
	return outcome != Outcome.IN_PROGRESS
