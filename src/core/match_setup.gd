class_name MatchSetup
extends RefCounted
## Les paramètres d'un match, fixés avant son début. Le scénario en fournit une partie (terrain,
## premier joueur, objectifs, commandants, ressources du premier tour : voir apply_scenario).

const EQUIPMENT_LINES: Array[Board.Line] = [Board.Line.FRONT, Board.Line.BACK]
const EQUIPMENT_LINE_NAMES: Dictionary[Board.Line, String] = {
	Board.Line.FRONT: "ligne de front", Board.Line.BACK: "ligne arrière",
}
const AMBUSH_REFUSAL: String = "C'est une embuscade : vous vous battez avec ce que vous portiez."

## Un deck par joueur (des Array[CardInstance], voir DeckBuilder), dans l'ordre des joueurs.
## Chaque joueur a ses propres exemplaires : un appel à DeckBuilder.build par deck, même si les deux
## joueurs jouent les mêmes cartes.
var decks: Array[Array] = []
## Les jetons que les effets peuvent créer (voir TokenLoader).
var tokens: Array[CardData] = []
## Les races et leurs traits (voir RaceLoader). Chaque race des decks et des jetons doit y être,
## même sans trait : sinon ses créatures perdraient leurs traits sans erreur.
var races: Array[RaceData] = []
## Le terrain du match (voir TerrainLoader), ou null sans terrain.
var terrain: TerrainData = null
## L'objectif de chaque joueur, dans l'ordre des joueurs. Vide pour un match sans objectif (les
## tests) : il ne s'arrête alors qu'à la limite de tours.
var objectives: Array[ObjectiveData] = []
## Les commandants de départ de chaque joueur, dans l'ordre des joueurs : sur la ligne de front, et
## sur la ligne arrière. Vides pour un match sans commandants (les tests). Un joueur sans commandants
## face à un joueur qui en a (les bandits ordinaires d'une escarmouche) a null dans les deux tableaux.
var front_commanders: Array[CommanderData] = []
var back_commanders: Array[CommanderData] = []
## Le joueur qui commence, décidé par le scénario.
var first_player_index: int = 0
## Le maximum de ressources de chaque joueur à son premier tour ; il monte ensuite de 1 par tour.
var starting_resources: int = RulesConfig.DEFAULT_STARTING_RESOURCES
## Le scénario laisse le joueur échanger ses commandants avant le combat. Pas dans une embuscade
## (GDD, Escarmouche : les bandits).
var pre_combat_swap_allowed: bool = true
## Tous les équipements connus (voir EquipmentLoader) : ceux que portent les commandants de ce match,
## et ceux qui restent disponibles.
var equipment: Array[EquipmentData] = []
## L'écran d'avant-combat peut changer l'équipement. Pas dans une embuscade : on s'y bat avec ce qu'on
## portait (GDD, L'équipement et les maîtrises). C'est la règle de l'échange des commandants : le
## scénario donne les deux d'un coup (apply_scenario).
var equipment_change_allowed: bool = true
## Toutes les maîtrises connues (voir MasteryLoader). Aucune n'est active au départ.
var masteries: Array[MasteryData] = []
## La graine de l'aléatoire du match : la même graine donne le même match.
var seed_value: int = 0


## Applique un scénario : son terrain, le joueur qui commence, les ressources du premier tour, l'objectif
## et les commandants de chaque joueur, et s'il peut les échanger avant le combat. Les joueurs suivent
## l'ordre des camps du scénario : `decks` doit suivre le même ordre.
## `commanders` : tous les commandants connus (voir CommanderLoader), où trouver ceux du scénario.
## `all_equipment` : tous les équipements connus (voir EquipmentLoader). Les commandants qui en portent
## reçoivent leur équipement de départ ; l'avant-combat peut en changer, sauf en embuscade.
## `all_masteries` : toutes les maîtrises connues (voir MasteryLoader), qu'un commandant peut activer.
func apply_scenario(
	scenario: ScenarioData, scenario_terrain: TerrainData, commanders: Array[CommanderData],
	all_equipment: Array[EquipmentData], all_masteries: Array[MasteryData] = []
) -> void:
	assert(scenario.sides.size() == RulesConfig.PLAYER_COUNT, "un scénario a un camp par joueur.")
	assert(
		(scenario_terrain == null and scenario.terrain_id == "")
		or (scenario_terrain != null and scenario_terrain.id == scenario.terrain_id),
		"le terrain « %s » du scénario manque, ou n'est pas le bon." % scenario.terrain_id
	)
	terrain = scenario_terrain
	first_player_index = scenario.first_player_index()
	starting_resources = scenario.starting_resources
	pre_combat_swap_allowed = scenario.pre_combat_swap_allowed
	equipment_change_allowed = scenario.pre_combat_swap_allowed
	equipment = all_equipment
	masteries = all_masteries
	objectives.clear()
	front_commanders.clear()
	back_commanders.clear()
	for side: ScenarioSide in scenario.sides:
		objectives.append(side.objective)
		front_commanders.append(_commander(commanders, side.front_commander_id))
		back_commanders.append(_commander(commanders, side.back_commander_id))
	for commander: CommanderData in equipment_bearers():
		commander.set_mastery(null)
	wear_starting_equipment()


## Ce joueur a ses deux commandants.
func has_commanders(player_index: int) -> bool:
	if player_index < 0 or player_index >= front_commanders.size() or player_index >= back_commanders.size():
		return false
	return front_commanders[player_index] != null and back_commanders[player_index] != null


## Ce joueur peut échanger la position de ses deux commandants avant le combat : il en a, et le
## scénario le permet.
func can_swap_starting_commanders(player_index: int) -> bool:
	return pre_combat_swap_allowed and has_commanders(player_index)


## Écran d'avant-combat : le joueur peut échanger la position de ses deux commandants avant de lancer
## le match (GDD, Début et fin de partie), si le scénario le permet. Sinon rien ne change, et la
## fonction renvoie false : la règle tient ici, pas seulement dans l'écran.
func swap_starting_commanders(player_index: int) -> bool:
	if not can_swap_starting_commanders(player_index):
		return false
	var former_front: CommanderData = front_commanders[player_index]
	front_commanders[player_index] = back_commanders[player_index]
	back_commanders[player_index] = former_front
	return true


# --- Équipement (GDD, L'équipement et les maîtrises) -----------------------------------------------
#
# Un commandant qui porte des équipements (CommanderData.carries_equipment) en a deux, un par ligne.
# Chaque objet est unique : posé quelque part, il n'est plus disponible ailleurs. Un commandant est
# désigné par son id, un emplacement par cet id et sa ligne ; la ligne est celle de l'emplacement, pas
# celle où le commandant commence.
#
# Deux moments. Sur l'écran d'avant-combat, on pose, on retire et on échange (equip, unequip,
# swap_equipment) : une embuscade le refuse, avec sa raison. Hors combat, on change librement, même
# avant une embuscade (GDD, Quand changer) : l'écran titre et la simulation passent `out_of_combat` à
# ces mêmes fonctions, ou remettent d'un coup une tenue gardée d'un combat à l'autre (worn_equipment,
# puis wear). Le match copie ses commandants à sa création (Match._create_commanders) : changer la
# tenue ensuite ne change rien au match en cours.


## Les commandants de ce match qui portent des équipements : par joueur, celui de la ligne de front
## d'abord.
func equipment_bearers() -> Array[CommanderData]:
	var bearers: Array[CommanderData] = []
	for commander: CommanderData in _all_commanders():
		if commander.carries_equipment:
			bearers.append(commander)
	return bearers


## Les équipements que personne ne porte dans ce match, dans l'ordre de `equipment`.
func available_equipment() -> Array[EquipmentData]:
	var available: Array[EquipmentData] = []
	for item: EquipmentData in equipment:
		if equipment_holder(item.id) == null:
			available.append(item)
	return available


## Où cet équipement est posé (quel commandant, quelle ligne), ou null s'il est disponible.
func equipment_holder(equipment_id: String) -> EquipmentPlacement:
	for placement: EquipmentPlacement in worn_equipment():
		if placement.equipment_id == equipment_id:
			return placement
	return null


## La tenue : tout ce qui est posé, par commandant (equipment_bearers), la ligne de front d'abord. À
## garder pour la remettre au combat suivant (wear).
func worn_equipment() -> Array[EquipmentPlacement]:
	var worn: Array[EquipmentPlacement] = []
	for commander: CommanderData in equipment_bearers():
		for line: Board.Line in EQUIPMENT_LINES:
			var item: EquipmentData = commander.equipment_on(line)
			if item != null:
				worn.append(EquipmentPlacement.new(commander.id, line, item.id))
	return worn


## L'écran d'avant-combat peut changer l'équipement : partout, sauf en embuscade (GDD, Quand changer).
func can_change_equipment() -> bool:
	return equipment_change_allowed


## Pourquoi cet équipement ne peut pas être posé là maintenant ; "" s'il peut l'être (voir equip).
func why_cannot_equip(
	commander_id: String, line: Board.Line, equipment_id: String, out_of_combat: bool = false
) -> String:
	var why_not: String = _why_equipment_cannot_change(out_of_combat)
	if why_not == "":
		why_not = _why_not_an_equipment_place(commander_id)
	if why_not == "":
		why_not = _why_place_is_taken_by_a_technique(commander_id, line)
	if why_not == "":
		why_not = _why_equipment_cannot_be_put(equipment_id)
	return why_not


## Avant-combat : pose cet équipement sur cette ligne de ce commandant. Refusé si l'objet est déjà porté
## (par lui ou par un autre : il faut le retirer ou l'échanger), si le commandant a des effets fixes ou
## ne prend pas part au combat, et en embuscade. L'objet qui occupait l'emplacement redevient
## disponible.
func equip(
	commander_id: String, line: Board.Line, equipment_id: String, out_of_combat: bool = false
) -> ActionResult:
	var why_not: String = why_cannot_equip(commander_id, line, equipment_id, out_of_combat)
	if why_not != "":
		return ActionResult.refused(why_not)
	_commander_by_id(commander_id).set_equipment(line, EquipmentLoader.find(equipment, equipment_id))
	return ActionResult.accepted()


## Avant-combat : vide cet emplacement ; son objet redevient disponible. Refusé s'il est déjà vide, et
## en embuscade.
func unequip(commander_id: String, line: Board.Line, out_of_combat: bool = false) -> ActionResult:
	var why_not: String = _why_equipment_cannot_change(out_of_combat)
	if why_not == "":
		why_not = _why_not_an_equipment_place(commander_id)
	if why_not == "" and _commander_by_id(commander_id).equipment_on(line) == null:
		why_not = "Cet emplacement est déjà vide."
	if why_not != "":
		return ActionResult.refused(why_not)
	_commander_by_id(commander_id).set_equipment(line, null)
	return ActionResult.accepted()


## Avant-combat : échange le contenu de deux emplacements, d'un même commandant ou de deux. Si l'un des
## deux est vide, l'objet change simplement d'emplacement. Refusé pour deux emplacements vides ou pour
## deux fois le même, et en embuscade.
func swap_equipment(
	first_commander_id: String, first_line: Board.Line, second_commander_id: String, second_line: Board.Line,
	out_of_combat: bool = false
) -> ActionResult:
	var why_not: String = _why_equipment_cannot_change(out_of_combat)
	if why_not == "":
		why_not = _why_not_an_equipment_place(first_commander_id)
	if why_not == "":
		why_not = _why_not_an_equipment_place(second_commander_id)
	if why_not != "":
		return ActionResult.refused(why_not)
	for why_taken: String in [
		_why_place_is_taken_by_a_technique(first_commander_id, first_line),
		_why_place_is_taken_by_a_technique(second_commander_id, second_line),
	]:
		if why_taken != "":
			return ActionResult.refused(why_taken)
	if first_commander_id == second_commander_id and first_line == second_line:
		return ActionResult.refused("Choisissez deux emplacements différents.")
	var first: CommanderData = _commander_by_id(first_commander_id)
	var second: CommanderData = _commander_by_id(second_commander_id)
	var first_item: EquipmentData = first.equipment_on(first_line)
	var second_item: EquipmentData = second.equipment_on(second_line)
	if first_item == null and second_item == null:
		return ActionResult.refused("Ces deux emplacements sont vides : il n'y a rien à échanger.")
	first.set_equipment(first_line, second_item)
	second.set_equipment(second_line, first_item)
	return ActionResult.accepted()


## Hors combat : la tenue avec laquelle les commandants arrivent au combat, en entier. Tout emplacement
## que `placements` ne cite pas est vide. Hors combat on change librement (GDD, Quand changer) : une
## embuscade ne refuse donc pas cette tenue, c'est celle « qu'on portait ». Refusée en bloc, sans rien
## changer, si un objet y figure deux fois, si un emplacement en reçoit deux, ou si un commandant ou un
## objet n'est pas de ce match.
## Une technique dont la tenue garnit la ligne est retirée : la tenue donnée est entière, les maîtrises
## se remettent après elle (learn).
func wear(placements: Array[EquipmentPlacement]) -> ActionResult:
	var why_not: String = _why_outfit_is_invalid(placements)
	if why_not != "":
		return ActionResult.refused(why_not)
	for placement: EquipmentPlacement in placements:
		var commander: CommanderData = _commander_by_id(placement.commander_id)
		if commander.has_technique_on(placement.line):
			commander.set_mastery(null)
	for commander: CommanderData in equipment_bearers():
		for line: Board.Line in EQUIPMENT_LINES:
			commander.set_equipment(line, null)
	for placement: EquipmentPlacement in placements:
		_commander_by_id(placement.commander_id).set_equipment(
			placement.line, EquipmentLoader.find(equipment, placement.equipment_id)
		)
	return ActionResult.accepted()


## La tenue de départ (data/equipment.csv), pour ceux de ses commandants qui prennent part au combat.
func starting_equipment() -> Array[EquipmentPlacement]:
	var placements: Array[EquipmentPlacement] = []
	for item: EquipmentData in equipment:
		if item.has_starting_place() and _commander_by_id(item.starting_commander_id) != null:
			placements.append(EquipmentPlacement.new(item.starting_commander_id, item.starting_line, item.id))
	return placements


## Remet à chacun son équipement de départ (apply_scenario le fait).
func wear_starting_equipment() -> void:
	var result: ActionResult = wear(starting_equipment())
	assert(result.ok, "équipement de départ refusé : %s" % result.reason)


# --- Maîtrises (GDD, L'équipement et les maîtrises) ------------------------------------------------
#
# Une seule maîtrise active par commandant ; elle ne se prête pas, et chacune dit qui peut l'apprendre
# (MasteryData). Une amélioration renforce l'effet d'un équipement que le commandant porte, sur la
# ligne où il le porte ; sans cet équipement, elle ne fait rien. Une technique occupe la ligne de son
# choix : l'équipement qui s'y trouvait redevient disponible, et la ligne n'en reçoit plus tant que la
# technique y est. L'effet qui en résulte se lit sur le commandant (CommanderData.effect_on).
#
# Les deux mêmes moments que pour l'équipement. Sur l'écran d'avant-combat, on active et on retire
# (set_mastery, clear_mastery) : une embuscade le refuse. Hors combat, on change librement, même avant
# une embuscade : l'écran titre et la simulation passent `out_of_combat` à ces mêmes fonctions, ou
# remettent d'un coup les maîtrises gardées d'un combat à l'autre (active_masteries, puis learn, après
# la tenue : wear). La tenue ne porte que l'équipement.


## L'id de la maîtrise active de ce commandant ; "" s'il n'en a pas, ou s'il n'est pas de ce match.
func mastery_of(commander_id: String) -> String:
	var commander: CommanderData = _commander_by_id(commander_id)
	return commander.mastery_id if commander != null else ""


## La ligne qu'occupe la technique active de ce commandant ; sans objet sans technique.
func mastery_line_of(commander_id: String) -> Board.Line:
	var commander: CommanderData = _commander_by_id(commander_id)
	return commander.mastery_line if commander != null else Board.Line.FRONT


## Les maîtrises que ce commandant peut apprendre, dans l'ordre de `masteries`.
func masteries_for(commander_id: String) -> Array[MasteryData]:
	var learnable: Array[MasteryData] = []
	for mastery: MasteryData in masteries:
		if mastery.can_be_learned_by(commander_id):
			learnable.append(mastery)
	return learnable


## Les maîtrises actives, par commandant (equipment_bearers). À garder pour les remettre au combat
## suivant (learn).
func active_masteries() -> Array[MasteryChoice]:
	var active: Array[MasteryChoice] = []
	for commander: CommanderData in equipment_bearers():
		if commander.mastery() != null:
			active.append(MasteryChoice.new(commander.id, commander.mastery_id, commander.mastery_line))
	return active


## Pourquoi ce commandant ne peut pas activer cette maîtrise maintenant ; "" s'il le peut (voir
## set_mastery).
func why_cannot_set_mastery(commander_id: String, mastery_id: String, out_of_combat: bool = false) -> String:
	var why_not: String = _why_equipment_cannot_change(out_of_combat)
	if why_not == "":
		why_not = _why_mastery_cannot_be_learned(commander_id, mastery_id)
	return why_not


## Avant-combat : active cette maîtrise pour ce commandant, à la place de celle qu'il avait.
## `technique_line` : la ligne qu'occupe une technique, dont l'équipement redevient disponible ; sans
## objet pour une amélioration. Refusé si le commandant ne peut pas l'apprendre, et en embuscade (sauf
## `out_of_combat`).
func set_mastery(
	commander_id: String, mastery_id: String, technique_line: Board.Line = Board.Line.FRONT,
	out_of_combat: bool = false
) -> ActionResult:
	var why_not: String = why_cannot_set_mastery(commander_id, mastery_id, out_of_combat)
	if why_not != "":
		return ActionResult.refused(why_not)
	_activate_mastery(MasteryChoice.new(commander_id, mastery_id, technique_line))
	return ActionResult.accepted()


## Avant-combat : retire la maîtrise active de ce commandant. La ligne qu'occupait une technique reste
## vide. Refusé s'il n'en a pas, et en embuscade (sauf `out_of_combat`).
func clear_mastery(commander_id: String, out_of_combat: bool = false) -> ActionResult:
	var why_not: String = _why_equipment_cannot_change(out_of_combat)
	var commander: CommanderData = _commander_by_id(commander_id)
	if why_not == "" and commander == null:
		why_not = "Ce commandant ne prend pas part à ce combat."
	if why_not == "" and commander.mastery() == null:
		why_not = "%s n'a aucune maîtrise active." % commander.display_name
	if why_not != "":
		return ActionResult.refused(why_not)
	commander.set_mastery(null)
	return ActionResult.accepted()


## Hors combat : les maîtrises actives avec lesquelles les commandants arrivent au combat, en entier.
## Un commandant que `choices` ne cite pas n'en a aucune. Hors combat on change librement : une
## embuscade ne les refuse donc pas. À appeler après wear : une technique vide sa ligne. Refusées en
## bloc, sans rien changer, si un commandant est cité deux fois ou ne peut pas apprendre la sienne.
func learn(choices: Array[MasteryChoice]) -> ActionResult:
	var seen_commanders: Dictionary[String, bool] = {}
	for choice: MasteryChoice in choices:
		var why_not: String = _why_mastery_cannot_be_learned(choice.commander_id, choice.mastery_id)
		if why_not == "" and seen_commanders.has(choice.commander_id):
			why_not = "Un commandant n'a qu'une maîtrise active à la fois."
		if why_not != "":
			return ActionResult.refused(why_not)
		seen_commanders[choice.commander_id] = true
	for commander: CommanderData in equipment_bearers():
		commander.set_mastery(null)
	for choice: MasteryChoice in choices:
		_activate_mastery(choice)
	return ActionResult.accepted()


## Ce commandant prend part au combat et peut apprendre cette maîtrise, sinon la raison.
func _why_mastery_cannot_be_learned(commander_id: String, mastery_id: String) -> String:
	var commander: CommanderData = _commander_by_id(commander_id)
	if commander == null:
		return "Ce commandant ne prend pas part à ce combat."
	var mastery: MasteryData = MasteryLoader.find(masteries, mastery_id)
	if mastery == null:
		return "Cette maîtrise n'existe pas."
	if not mastery.can_be_learned_by(commander_id) or not commander.carries_equipment:
		return "%s ne peut pas apprendre %s." % [commander.display_name, mastery.display_name]
	return ""


## La maîtrise devient celle du commandant ; une technique vide la ligne qu'elle occupe.
func _activate_mastery(choice: MasteryChoice) -> void:
	var commander: CommanderData = _commander_by_id(choice.commander_id)
	var mastery: MasteryData = MasteryLoader.find(masteries, choice.mastery_id)
	commander.set_mastery(mastery, choice.line)
	if mastery.is_technique():
		commander.set_equipment(choice.line, null)


## La technique d'un commandant occupe cet emplacement, qui ne reçoit donc pas d'équipement : la raison,
## ou "".
func _why_place_is_taken_by_a_technique(commander_id: String, line: Board.Line) -> String:
	var commander: CommanderData = _commander_by_id(commander_id)
	if commander == null or not commander.has_technique_on(line):
		return ""
	return "%s occupe cet emplacement : retirez d'abord cette maîtrise." % commander.mastery().display_name


func _why_equipment_cannot_change(out_of_combat: bool) -> String:
	return "" if equipment_change_allowed or out_of_combat else AMBUSH_REFUSAL


## Ce commandant prend part au combat et porte des équipements, sinon la raison.
func _why_not_an_equipment_place(commander_id: String) -> String:
	var commander: CommanderData = _commander_by_id(commander_id)
	if commander == null:
		return "Ce commandant ne prend pas part à ce combat."
	if not commander.carries_equipment:
		return "%s ne porte pas d'équipement : ses effets sont fixes." % commander.display_name
	return ""


## Cet objet existe et personne ne le porte, sinon la raison.
func _why_equipment_cannot_be_put(equipment_id: String) -> String:
	if EquipmentLoader.find(equipment, equipment_id) == null:
		return "Cet équipement n'existe pas."
	var holder: EquipmentPlacement = equipment_holder(equipment_id)
	if holder != null:
		return "%s porte déjà cet équipement (%s)." % [
			_commander_by_id(holder.commander_id).display_name, EQUIPMENT_LINE_NAMES[holder.line]
		]
	return ""


func _why_outfit_is_invalid(placements: Array[EquipmentPlacement]) -> String:
	var seen_items: Dictionary[String, bool] = {}
	var seen_places: Dictionary[String, bool] = {}
	for placement: EquipmentPlacement in placements:
		var why_not: String = _why_not_an_equipment_place(placement.commander_id)
		if why_not != "":
			return why_not
		var item: EquipmentData = EquipmentLoader.find(equipment, placement.equipment_id)
		if item == null:
			return "Cet équipement n'existe pas."
		if seen_items.has(item.id):
			return "%s ne peut pas être posé deux fois : c'est un objet unique." % item.display_name
		seen_items[item.id] = true
		var place: String = "%s/%d" % [placement.commander_id, placement.line]
		if seen_places.has(place):
			return "Un emplacement ne reçoit qu'un équipement."
		seen_places[place] = true
	return ""


## Tous les commandants de ce match : par joueur, celui de la ligne de front d'abord.
func _all_commanders() -> Array[CommanderData]:
	var all: Array[CommanderData] = []
	for player_index: int in front_commanders.size():
		if has_commanders(player_index):
			all.append(front_commanders[player_index])
			all.append(back_commanders[player_index])
	return all


## Le commandant de ce match qui a cet id, ou null.
func _commander_by_id(commander_id: String) -> CommanderData:
	for commander: CommanderData in _all_commanders():
		if commander.id == commander_id:
			return commander
	return null


## Le commandant de cet id ; null pour un id vide (un camp sans commandants).
func _commander(commanders: Array[CommanderData], commander_id: String) -> CommanderData:
	if commander_id == "":
		return null
	var commander: CommanderData = CommanderLoader.find(commanders, commander_id)
	assert(commander != null, "le commandant « %s » du scénario manque." % commander_id)
	return commander
