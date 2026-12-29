class_name EquipmentData
extends RefCounted
## Un équipement (GDD, L'équipement et les maîtrises) : un objet unique, qu'un commandant porte sur
## l'une de ses deux lignes. Il donne l'effet du commandant quand celui-ci se tient sur cette ligne.
## Tout équipement va sur n'importe quelle ligne et sur n'importe quel commandant qui en porte.

var id: String = ""
var display_name: String = ""
var effect_text: String = ""
## L'équipement de départ : le commandant qui le porte au début, et sur quelle ligne. Sans commandant
## de départ (un id vide), l'objet est à trouver, et `starting_line` ne veut rien dire.
var starting_commander_id: String = ""
var starting_line: Board.Line = Board.Line.FRONT


func has_starting_place() -> bool:
	return starting_commander_id != ""


## L'effet que donne cet équipement, retrouvé par son id (CLAUDE.md, règle 6) ; null s'il n'est pas
## encore programmé.
func effect() -> CardEffect:
	return EffectRegistry.equipment_effect_of(id)
