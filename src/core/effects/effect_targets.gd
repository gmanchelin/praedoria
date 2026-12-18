class_name EffectTargets
extends RefCounted
## Les cibles choisies pour un sort ou une capacité : une créature, des emplacements, les deux, ou
## rien. Ce que chaque effet attend est décrit par sa forme de cibles (voir CardEffect).

var creature: CardInstance = null
var places: Array[BoardPlace] = []
## Pour un effet à choix (« … ou … », voir CardEffect.modes) : l'index de l'effet choisi.
var mode: int = 0


static func none() -> EffectTargets:
	return EffectTargets.new()


static func on(target: CardInstance) -> EffectTargets:
	var targets := EffectTargets.new()
	targets.creature = target
	return targets


func copy() -> EffectTargets:
	var result := EffectTargets.new()
	result.creature = creature
	result.places = places.duplicate()
	result.mode = mode
	return result


## Choisit l'effet `index` d'un effet à choix : EffectTargets.at([place]).in_mode(0).
func in_mode(index: int) -> EffectTargets:
	mode = index
	return self


## Une créature et l'emplacement où l'effet l'envoie (Repli dans le Grand-Étang).
static func moving(target: CardInstance, place: BoardPlace) -> EffectTargets:
	var targets := EffectTargets.on(target)
	targets.places = [place]
	return targets


## Des emplacements, pour y créer des jetons (Éclosion).
static func at(target_places: Array[BoardPlace]) -> EffectTargets:
	var targets := EffectTargets.new()
	targets.places = target_places
	return targets
