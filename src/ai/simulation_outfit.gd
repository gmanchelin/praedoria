class_name SimulationOutfit
extends RefCounted
## T49 : l'équipement et les maîtrises des héros d'une simulation (GDD, L'équipement et les maîtrises),
## tels que les donnent les options --equipement et --maitrises de src/ai/simulate.gd. Sans rien, les
## héros gardent leur équipement de départ et n'ont aucune maîtrise.
##
## --equipement=commandant:ligne:objet,… : chaque entrée pose cet objet sur cette ligne de ce
## commandant, à partir de l'équipement de départ. `ligne` : « front » ou « arriere ». `objet` : un id
## de data/equipment.csv, ou « vide » pour ne rien y laisser. Un objet est unique : s'il était porté
## ailleurs, il quitte cet emplacement, qui reste vide. Un emplacement ou un objet cité deux fois est
## refusé. Exemple, l'Épée de fer à la place de l'Épée de
## bois : --equipement=heros_guerrier:front:epee_de_fer
##
## --maitrises=commandant:maitrise[:ligne],… : la maîtrise active de ce commandant, un id de
## data/masteries.csv. La ligne ne sert qu'à une technique (Feinte), qui prend la place de l'équipement
## de cette ligne ; « front » par défaut. Refusé : une ligne donnée à une amélioration, et une technique
## sur une ligne où --equipement pose un objet. Exemple : --maitrises=heros_guerrier:garde_haute,heros_lettre:feinte:arriere
##
## La tenue passe par MatchSetup.wear puis MatchSetup.learn, comme hors combat : une embuscade
## l'accepte (on s'y bat avec ce qu'on portait), et les règles y tiennent (objet unique, qui peut
## apprendre quoi).

const SEPARATOR: String = ","
const FIELD_SEPARATOR: String = ":"
## À la place d'un objet : l'emplacement reste vide.
const EMPTY: String = "vide"
const LINES: Dictionary[String, Board.Line] = {
	"front": Board.Line.FRONT, "arriere": Board.Line.BACK, "arrière": Board.Line.BACK, "back": Board.Line.BACK,
}
const EQUIPMENT_FORMAT: String = "« %s » : écrire commandant:ligne:objet (ligne : front ou arriere ; objet : un id de data/equipment.csv, ou vide)."
const MASTERY_FORMAT: String = "« %s » : écrire commandant:maitrise ou commandant:maitrise:ligne (ligne : front ou arriere)."

var equipment_text: String
var masteries_text: String
## Les emplacements que cite --equipement (« commandant/ligne ») : true s'il y pose un objet, false s'il
## le vide. Remplis par _wear, lus par _learn : une technique ne prend pas la place d'un objet demandé.
var _equipped_places: Dictionary[String, bool] = {}


func _init(equipment_changes: String = "", mastery_choices: String = "") -> void:
	equipment_text = equipment_changes
	masteries_text = mastery_choices


## Rien n'est demandé : les héros gardent leur équipement de départ, sans maîtrise.
func is_default() -> bool:
	return equipment_text.strip_edges() == "" and masteries_text.strip_edges() == ""


## Habille les commandants de ce match avant qu'il soit créé. Renvoie "" si tout est posé, sinon la
## raison du refus : rien n'est alors à jouer.
func apply(setup: MatchSetup) -> String:
	if is_default():
		return ""
	if setup.equipment_bearers().is_empty():
		return "aucun commandant de ce scénario ne porte d'équipement."
	var why_not: String = _wear(setup)
	if why_not == "":
		why_not = _learn(setup)
	return why_not


func _wear(setup: MatchSetup) -> String:
	var outfit: Array[EquipmentPlacement] = setup.worn_equipment()
	_equipped_places.clear()
	var asked_items: Dictionary[String, bool] = {}
	var entries: PackedStringArray = equipment_text.split(SEPARATOR, false)
	if entries.is_empty() and equipment_text.strip_edges() != "":
		return EQUIPMENT_FORMAT % equipment_text
	for entry: String in entries:
		var fields: PackedStringArray = entry.strip_edges().split(FIELD_SEPARATOR)
		if fields.size() != 3 or not LINES.has(fields[1]):
			return EQUIPMENT_FORMAT % entry
		var why_not: String = _why_unknown_commander(setup, fields[0])
		if why_not == "" and fields[2] != EMPTY and EquipmentLoader.find(setup.equipment, fields[2]) == null:
			why_not = "l'équipement « %s » n'existe pas (%s)." % [fields[2], ", ".join(_equipment_ids(setup))]
		if why_not != "":
			return why_not
		var line: Board.Line = LINES[fields[1]]
		var place: String = _place(fields[0], line)
		if _equipped_places.has(place):
			return "« %s » : cet emplacement est cité deux fois." % entry
		if asked_items.has(fields[2]):
			return "« %s » : cet objet est demandé deux fois, il est unique." % entry
		_equipped_places[place] = fields[2] != EMPTY
		if fields[2] != EMPTY:
			asked_items[fields[2]] = true
		outfit = outfit.filter(func(placement: EquipmentPlacement) -> bool:
			var same_place: bool = placement.commander_id == fields[0] and placement.line == line
			return not same_place and placement.equipment_id != fields[2]
		)
		if fields[2] != EMPTY:
			outfit.append(EquipmentPlacement.new(fields[0], line, fields[2]))
	var result: ActionResult = setup.wear(outfit)
	return "" if result.ok else result.reason


func _learn(setup: MatchSetup) -> String:
	var choices: Array[MasteryChoice] = []
	var entries: PackedStringArray = masteries_text.split(SEPARATOR, false)
	if entries.is_empty() and masteries_text.strip_edges() != "":
		return MASTERY_FORMAT % masteries_text
	for entry: String in entries:
		var fields: PackedStringArray = entry.strip_edges().split(FIELD_SEPARATOR)
		if fields.size() < 2 or fields.size() > 3 or (fields.size() == 3 and not LINES.has(fields[2])):
			return MASTERY_FORMAT % entry
		var why_not: String = _why_unknown_commander(setup, fields[0])
		if why_not != "":
			return why_not
		var mastery: MasteryData = MasteryLoader.find(setup.masteries, fields[1])
		if mastery == null:
			return "la maîtrise « %s » n'existe pas (%s)." % [fields[1], ", ".join(_mastery_ids(setup))]
		if not mastery.is_technique() and fields.size() == 3:
			return "« %s » : %s est une amélioration, elle n'occupe aucune ligne." % [entry, mastery.display_name]
		var line: Board.Line = LINES[fields[2]] if fields.size() == 3 else Board.Line.FRONT
		if mastery.is_technique() and _equipped_places.get(_place(fields[0], line), false):
			return "« %s » : %s prend la place de l'équipement demandé sur cette ligne (%s) ; donner une autre ligne à l'un des deux." % [
				entry, mastery.display_name, MatchSetup.EQUIPMENT_LINE_NAMES[line]
			]
		choices.append(MasteryChoice.new(fields[0], fields[1], line))
	if choices.is_empty():
		return ""
	var result: ActionResult = setup.learn(choices)
	return "" if result.ok else result.reason


static func _why_unknown_commander(setup: MatchSetup, commander_id: String) -> String:
	var ids: Array[String] = []
	for commander: CommanderData in setup.equipment_bearers():
		if commander.id == commander_id:
			return ""
		ids.append(commander.id)
	return "le commandant « %s » ne porte pas d'équipement dans ce scénario (%s)." % [commander_id, ", ".join(ids)]


static func _place(commander_id: String, line: Board.Line) -> String:
	return "%s/%d" % [commander_id, line]


static func _mastery_ids(setup: MatchSetup) -> Array[String]:
	var ids: Array[String] = []
	for mastery: MasteryData in setup.masteries:
		ids.append(mastery.id)
	return ids


static func _equipment_ids(setup: MatchSetup) -> Array[String]:
	var ids: Array[String] = []
	for item: EquipmentData in setup.equipment:
		ids.append(item.id)
	return ids


## Ce que portent les commandants de ce match, une ligne par commandant qui porte des équipements :
## « Le guerrier : Épée de bois (ligne de front), Bouclier de bois (ligne arrière), maîtrise Garde haute ».
static func describe(setup: MatchSetup) -> Array[String]:
	var lines: Array[String] = []
	for commander: CommanderData in setup.equipment_bearers():
		var parts: Array[String] = []
		for line: Board.Line in MatchSetup.EQUIPMENT_LINES:
			parts.append("%s (%s)" % [effect_name(commander, line, false), MatchSetup.EQUIPMENT_LINE_NAMES[line]])
		if commander.mastery() != null and not commander.mastery().is_technique():
			parts.append("maîtrise %s" % commander.mastery().display_name)
		lines.append("%s : %s" % [commander.display_name, ", ".join(parts)])
	return lines


## Le nom de ce qui donne son effet à ce commandant sur cette ligne : son équipement (avec
## l'amélioration qui le renforce, si `with_improvement`), sa technique, ou « rien ».
static func effect_name(commander: CommanderData, line: Board.Line, with_improvement: bool = true) -> String:
	if commander.has_technique_on(line):
		return commander.mastery().display_name
	var item: EquipmentData = commander.equipment_on(line)
	if item == null:
		return "rien"
	if with_improvement and commander.is_improved_on(line):
		return "%s + %s" % [item.display_name, commander.mastery().display_name]
	return item.display_name
