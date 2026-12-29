class_name Objective
extends RefCounted
## Une condition de victoire (GDD, Système de combat : les objectifs de bataille). Chaque type est une
## petite classe qui écoute les événements du match et fait monter son compteur ; le match se termine
## dès qu'un compteur atteint son seuil. Ajouter une condition de victoire, c'est ajouter une classe
## (voir ObjectiveFactory), sans toucher au moteur de combat.
##
## Un objectif ne fouille pas l'état du match : tout ce dont il a besoin lui vient des événements.

## Le compteur a changé. Match relaie ce signal dans MatchEvents.objective_progressed.
signal progressed(owner_index: int, counter: int, threshold: int)

## Le joueur qui poursuit cet objectif.
var owner_index: int
var threshold: int
var counter: int = 0


func _init(objective_owner: int, data: ObjectiveData) -> void:
	owner_index = objective_owner
	threshold = data.threshold


## S'abonne aux événements du match dont l'objectif a besoin. Appelé une fois, avant le début du match.
func listen_to(_events: MatchEvents) -> void:
	pass


func is_met() -> bool:
	return counter >= threshold


## Le nom de l'objectif, affiché au joueur.
func display_name() -> String:
	return ""


## Le nom de ses compteurs, affiché au joueur (Paix, Conquête, Déroute, Butin).
func counter_name() -> String:
	return ""


## Cet objectif compte-t-il les voleurs de son joueur (Détrousser) ? Le match dit alors lesquelles de
## ses créatures voleront à son prochain combat (Match.will_steal).
func counts_thieves() -> bool:
	return false


func opponent_index() -> int:
	return (owner_index + 1) % RulesConfig.PLAYER_COUNT


func _add_point() -> void:
	counter += 1
	progressed.emit(owner_index, counter, threshold)
