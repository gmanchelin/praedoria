class_name MasteryData
extends RefCounted
## Une maîtrise (GDD, L'équipement et les maîtrises) : un commandant n'en a qu'une active à la fois,
## elle ne se prête pas, et elle dit qui peut l'apprendre.

## Une amélioration renforce un effet que le commandant porte, sans en augmenter le coût. Une technique
## est un effet appris : elle prend la place de l'équipement sur la ligne de son choix.
enum Kind { IMPROVEMENT, TECHNIQUE }

var id: String = ""
var display_name: String = ""
var kind: Kind = Kind.IMPROVEMENT
var effect_text: String = ""
## Les commandants (ids) qui peuvent l'apprendre.
var learner_ids: Array[String] = []
## Amélioration : les équipements (ids) dont elle renforce l'effet. Vide pour une technique.
var improved_equipment_ids: Array[String] = []
## Le commandant (id) qui l'enseigne.
var mentor_id: String = ""


func is_technique() -> bool:
	return kind == Kind.TECHNIQUE


func can_be_learned_by(commander_id: String) -> bool:
	return learner_ids.has(commander_id)


func improves(equipment_id: String) -> bool:
	return improved_equipment_ids.has(equipment_id)
