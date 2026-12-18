class_name MatchEvents
extends RefCounted
## Les événements émis par le moteur (CLAUDE.md, règle 3). Objectifs, effets et UI s'y abonnent
## au lieu de fouiller l'état du match. C'est Match qui les émet.
##
## Un abonné ne doit pas appeler l'API du match pendant qu'il reçoit un événement : l'action
## s'intercalerait au milieu de celle en cours. L'IA, par exemple, joue dans sa propre boucle.
##
## Ordre au début du match : match_started, puis les card_drawn des mains de départ (phase encore
## NOT_STARTED), puis le premier tour. Ordre d'un tour : turn_started, entity_untapped,
## resources_changed (la recharge précède la pioche), phase_changed(DRAW), card_drawn,
## phase_changed(MAIN)… jusqu'à turn_ended.

## Pourquoi une entité a été détruite. Les objectifs en ont besoin : seules les morts au combat
## rapportent un compteur Conquête. Le combat (T04) et les effets (T05) ajouteront leurs causes.
enum DestructionCause {
	## Détruite pour payer un coût : le Têtard de Croissance.
	COST,
}

@warning_ignore_start("unused_signal")

signal match_started
signal turn_started(player_index: int, turn_number: int)
signal phase_changed(player_index: int, phase: MatchState.Phase)
signal card_drawn(player_index: int, card: CardInstance)
## Le deck était vide au moment de piocher : la défausse a été mélangée pour former un nouveau deck.
signal deck_reshuffled(player_index: int)
signal resources_changed(player_index: int, resources: int, max_resources: int)
## Le joueur a trop de cartes en main en fin de tour : il doit en défausser `count` de son choix.
signal hand_limit_discard_required(player_index: int, count: int)
signal card_discarded(player_index: int, card: CardInstance)
## Une créature ou un artéfact arrive en jeu, depuis la main.
signal entity_summoned(player_index: int, entity: CardInstance, line: Board.Line, slot: int)
## Un jeton créé par un effet arrive en jeu.
signal token_created(player_index: int, token: CardInstance, line: Board.Line, slot: int)
## L'entité a quitté le plateau : en défausse, ou disparue si c'est un jeton.
signal entity_destroyed(player_index: int, entity: CardInstance, cause: DestructionCause)
## Au début du tour de son propriétaire.
signal entity_untapped(player_index: int, entity: CardInstance)
signal turn_ended(player_index: int, turn_number: int)
## winner_index vaut -1 en cas de match nul.
signal match_ended(outcome: MatchState.Outcome, winner_index: int)

@warning_ignore_restore("unused_signal")
