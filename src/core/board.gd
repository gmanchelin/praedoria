class_name Board
extends RefCounted
## Le plateau d'un joueur : une ligne de front et une ligne arrière de 3 emplacements chacune
## (GDD, Plateau). Un emplacement libre vaut null.

enum Line { FRONT, BACK }

var front: Array[CardInstance] = []
var back: Array[CardInstance] = []


func _init() -> void:
	front.resize(RulesConfig.SLOTS_PER_LINE)
	back.resize(RulesConfig.SLOTS_PER_LINE)


func slots_of(line: Line) -> Array[CardInstance]:
	return front if line == Line.FRONT else back


static func is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot < RulesConfig.SLOTS_PER_LINE


func entity_at(line: Line, slot: int) -> CardInstance:
	return slots_of(line)[slot]


func is_free(line: Line, slot: int) -> bool:
	return entity_at(line, slot) == null


func place(entity: CardInstance, line: Line, slot: int) -> void:
	assert(is_free(line, slot), "l'emplacement doit être libre.")
	slots_of(line)[slot] = entity


func remove(entity: CardInstance) -> void:
	for line: Line in Line.values():
		var slot: int = slots_of(line).find(entity)
		if slot != -1:
			slots_of(line)[slot] = null


func contains(entity: CardInstance) -> bool:
	return front.has(entity) or back.has(entity)


## Les entités d'une ligne, sans les emplacements libres.
func entities_in(line: Line) -> Array[CardInstance]:
	return slots_of(line).filter(func(entity: CardInstance) -> bool: return entity != null)


## Toutes les entités du joueur, ligne de front d'abord.
func entities() -> Array[CardInstance]:
	return entities_in(Line.FRONT) + entities_in(Line.BACK)


## Emplacements libres sur les deux lignes : un effet qui crée des jetons en demande un par jeton.
func free_slot_count() -> int:
	return (front + back).count(null)


## `ignored` permet de vérifier le plateau tel qu'il sera après le départ d'une entité : le Têtard
## détruit par Croissance, par exemple.
func has_creature_in(line: Line, ignored: CardInstance = null) -> bool:
	return entities_in(line).any(
		func(entity: CardInstance) -> bool: return entity != ignored and entity.data.is_creature()
	)
