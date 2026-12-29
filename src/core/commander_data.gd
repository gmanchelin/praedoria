class_name CommanderData
extends RefCounted
## Un commandant, hors deck. Son effet dépend de la ligne qu'il commande : front ou arrière.
##
## Il y en a deux sortes (GDD, L'équipement et les maîtrises). Un commandant du POC a deux effets
## fixes, écrits dans data/commanders.csv. Un héros porte des équipements, un par ligne : l'effet d'une
## ligne est celui de l'équipement qui s'y trouve, et un emplacement vide ne donne aucun effet.
##
## L'effet d'une ligne, son texte et son coût se lisent ici, pour le moteur, l'IA et l'écran :
## `effect_on`, `effect_text_on`, `effect_cost_on`. Personne ne les retrouve par l'id du commandant.
## T48 y branchera la maîtrise active (une amélioration change l'effet porté, une technique prend la
## place de l'équipement d'une ligne).

## Ce que dit un emplacement vide, à la place du texte d'un effet.
const NO_EQUIPMENT_TEXT: String = "Aucun équipement, aucun effet."

var id: String = ""
var people: String = ""
var display_name: String = ""
## Les effets fixes d'un commandant du POC ; vides pour un commandant qui porte des équipements.
var front_effect_text: String = ""
var back_effect_text: String = ""
## Ce commandant porte des équipements : ses effets viennent d'eux, pas de data/commanders.csv.
var carries_equipment: bool = false
## La maîtrise active, par son id ; "" sans maîtrise. Et la ligne qu'occupe une technique (sans objet
## pour une amélioration). T47 ne fait que leur garder la place : T48 les pose par
## MatchSetup.set_mastery et en tient compte dans effect_on, effect_text_on et effect_cost_on.
var mastery_id: String = ""
var mastery_line: Board.Line = Board.Line.FRONT

## L'équipement posé sur chaque ligne ; une ligne absente est un emplacement vide.
var _equipment: Dictionary[Board.Line, EquipmentData] = {}


## L'équipement que ce commandant porte sur cette ligne, ou null (un emplacement vide, ou un commandant
## aux effets fixes).
func equipment_on(line: Board.Line) -> EquipmentData:
	return _equipment.get(line)


## Pose cet équipement sur cette ligne, ou la vide (null). Les règles (un objet n'est posé qu'une fois,
## rien ne change en embuscade) tiennent dans MatchSetup : c'est par lui qu'on équipe un commandant.
func set_equipment(line: Board.Line, equipment: EquipmentData) -> void:
	assert(carries_equipment, "%s a des effets fixes : il ne porte pas d'équipement." % id)
	if equipment == null:
		_equipment.erase(line)
	else:
		_equipment[line] = equipment


## Le même commandant, avec ce qu'il porte : la copie ne suit plus les changements de l'original.
func copy() -> CommanderData:
	var result := CommanderData.new()
	result.id = id
	result.people = people
	result.display_name = display_name
	result.front_effect_text = front_effect_text
	result.back_effect_text = back_effect_text
	result.carries_equipment = carries_equipment
	result.mastery_id = mastery_id
	result.mastery_line = mastery_line
	result._equipment = _equipment.duplicate()
	return result


## L'effet de ce commandant quand il se tient sur cette ligne ; null pour un emplacement vide, ou pour
## un effet pas encore programmé.
func effect_on(line: Board.Line) -> CardEffect:
	if not carries_equipment:
		return EffectRegistry.fixed_commander_effect_of(id, line)
	var equipment: EquipmentData = equipment_on(line)
	return equipment.effect() if equipment != null else null


## Le texte de l'effet de cette ligne, à afficher au joueur. Un emplacement vide le dit.
func effect_text_on(line: Board.Line) -> String:
	if not carries_equipment:
		return front_effect_text if line == Board.Line.FRONT else back_effect_text
	var equipment: EquipmentData = equipment_on(line)
	return equipment.effect_text if equipment != null else NO_EQUIPMENT_TEXT


## Les ressources que coûte l'effet de cette ligne, en plus de l'engagement (« Engager, 1 ressource :
## … ») ; 0 pour un effet gratuit, un emplacement vide ou un effet pas encore programmé.
func effect_cost_on(line: Board.Line) -> int:
	var effect: CardEffect = effect_on(line)
	return effect.activation_resource_cost() if effect != null else 0
