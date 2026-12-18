class_name CardEffect
extends RefCounted
## L'effet d'une carte, retrouvé par son id (voir EffectRegistry). Chaque sous-classe ne redéfinit que
## ce que fait sa carte ; par défaut, un effet ne cible rien et ne fait rien.
##
## Un effet ne garde aucun état : il est partagé par tous les exemplaires de la carte, et ce qui
## change en jeu vit dans CardInstance. Pendant sa résolution, il agit sur le match à travers un
## EffectContext.

## La créature que l'effet cible : aucune, l'une des siennes, une adverse, ou n'importe laquelle.
enum CreatureTarget { NONE, OWN, ENEMY, ANY }
## Les emplacements que l'effet demande : aucun, des emplacements libres de son plateau pour y créer
## des jetons, ou un emplacement libre de l'autre ligne de la créature ciblée, pour l'y déplacer.
enum PlaceTarget { NONE, FREE_SLOTS_FOR_TOKENS, OTHER_LINE_OF_TARGET }


func creature_target() -> CreatureTarget:
	return CreatureTarget.NONE


func place_target() -> PlaceTarget:
	return PlaceTarget.NONE


## Nombre d'emplacements demandés, quand place_target() en demande.
func place_count() -> int:
	return 1 if place_target() != PlaceTarget.NONE else 0


## Une condition de ciblage propre à la carte, vérifiée après les règles communes (TargetRules).
## Renvoie la raison du refus, ou "" si les cibles conviennent.
@warning_ignore("unused_parameter")
func why_targets_rejected(context: EffectContext) -> String:
	return ""


## Ce que fait le sort, une fois ses cibles vérifiées.
@warning_ignore("unused_parameter")
func resolve(context: EffectContext) -> void:
	pass
