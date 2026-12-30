class_name MatchFactory
extends RefCounted
## Monte un match depuis data/ : le scénario (terrain, premier joueur, objectifs, commandants), le deck
## du peuple de chaque camp, les jetons et les races. Il charge aussi les textes que l'UI affiche en
## infobulle : les traits, les races et les allégeances. Les joueurs suivent l'ordre des camps du
## scénario : dans celui du POC, le Peuple du Grand-Étang est le joueur 0, les Prédateurs Aériens le
## joueur 1, et ce sont eux qui commencent.
##
## Les erreurs de chargement s'accumulent dans errors : un match qui ne peut pas être monté vaut null.

const POC_SCENARIO: String = "invasion_du_grand_etang"
## Les deux escarmouches contre les bandits (GDD, Escarmouche : les bandits) : l'embuscade, où les
## bandits jouent en premier et où le joueur n'échange pas ses commandants avant le combat ; et
## l'attaque du joueur, qui joue en premier et peut les échanger.
const AMBUSH_SCENARIO: String = "embuscade_des_bandits"
const ATTACK_SCENARIO: String = "attaque_des_bandits"
const SCENARIOS_PATH: String = "res://data/scenarios.csv"
const TERRAINS_PATH: String = "res://data/terrains.csv"
const COMMANDERS_PATH: String = "res://data/commanders.csv"
const EQUIPMENT_PATH: String = "res://data/equipment.csv"
const MASTERIES_PATH: String = "res://data/masteries.csv"
const TOKENS_PATH: String = "res://data/tokens.csv"
const RACES_PATH: String = "res://data/races.csv"
const TRAITS_PATH: String = "res://data/traits.csv"
const ALLEGIANCES_PATH: String = "res://data/allegiances.csv"
## Le deck de chaque peuple, par son nom dans data/scenarios.csv.
const DECK_PATHS: Dictionary[String, String] = {
	"Peuple du Grand-Étang": "res://data/deck_batrachians.csv",
	"Peuple des Prédateurs Aériens": "res://data/deck_birds.csv",
	"Bandits": "res://data/deck_bandits.csv",
}

var errors: Array[String] = []
## Le scénario et le terrain du dernier match monté, pour les afficher (peuples, allégeances, noms).
var scenario: ScenarioData = null
var terrain: TerrainData = null
## Les traits, races et allégeances du dernier match monté, pour les infobulles des cartes. Les textes
## des infobulles sont des données comme les autres : une erreur dans leurs fichiers empêche le match,
## avec un message qui désigne la ligne fautive.
var traits: Array[TraitData] = []
var races: Array[RaceData] = []
var allegiances: Array[AllegianceData] = []


## Le match de ce scénario, avant son début : l'UI s'abonne à ses événements, puis appelle start().
## `seed_value` : la même graine donne le même match.
func create(scenario_id: String, seed_value: int) -> Match:
	var setup: MatchSetup = create_setup(scenario_id, seed_value)
	return Match.new(setup) if setup != null else null


## La configuration du match de ce scénario, que l'écran d'avant-combat montre et ajuste (position des
## commandants du joueur) avant de lancer le match ; null si elle ne peut pas être montée.
func create_setup(scenario_id: String, seed_value: int) -> MatchSetup:
	errors.clear()
	terrain = null
	traits = []
	races = []
	allegiances = []
	scenario = _load_scenario(scenario_id)
	if scenario == null:
		return null
	var setup := MatchSetup.new()
	setup.seed_value = seed_value
	for side: ScenarioSide in scenario.sides:
		var cards: Array[CardData] = _load_deck(side.people)
		if cards.is_empty():
			return null
		setup.decks.append(DeckBuilder.build(cards))
	var token_loader := TokenLoader.new()
	setup.tokens = token_loader.load_file(TOKENS_PATH)
	_collect_errors(token_loader)
	var race_loader := RaceLoader.new()
	races = race_loader.load_file(RACES_PATH)
	_collect_errors(race_loader)
	setup.races = races
	var trait_loader := TraitLoader.new()
	traits = trait_loader.load_file(TRAITS_PATH)
	_collect_errors(trait_loader)
	var allegiance_loader := AllegianceLoader.new()
	allegiances = allegiance_loader.load_file(ALLEGIANCES_PATH)
	_collect_errors(allegiance_loader)
	terrain = _load_terrain(scenario.terrain_id)
	var commander_loader := CommanderLoader.new()
	var commanders: Array[CommanderData] = commander_loader.load_file(COMMANDERS_PATH)
	_collect_errors(commander_loader)
	var equipment_loader := EquipmentLoader.new()
	var equipment: Array[EquipmentData] = equipment_loader.load_file(EQUIPMENT_PATH)
	_collect_errors(equipment_loader)
	_check_starting_equipment(equipment, commanders)
	var mastery_loader := MasteryLoader.new()
	var masteries: Array[MasteryData] = mastery_loader.load_file(MASTERIES_PATH)
	_collect_errors(mastery_loader)
	if not errors.is_empty():
		return null
	setup.apply_scenario(scenario, terrain, commanders, equipment, masteries)
	return setup


## Le match du POC : L'invasion du Grand-Étang.
func create_poc(seed_value: int) -> Match:
	return create(POC_SCENARIO, seed_value)


func create_poc_setup(seed_value: int) -> MatchSetup:
	return create_setup(POC_SCENARIO, seed_value)


func _load_scenario(scenario_id: String) -> ScenarioData:
	var loader := ScenarioLoader.new()
	var scenarios: Array[ScenarioData] = loader.load_file(SCENARIOS_PATH)
	_collect_errors(loader)
	var found: ScenarioData = ScenarioLoader.find(scenarios, scenario_id)
	if found == null and errors.is_empty():
		errors.append("%s : pas de scénario « %s »." % [SCENARIOS_PATH, scenario_id])
	return found


func _load_deck(people: String) -> Array[CardData]:
	var cards: Array[CardData] = []
	if not DECK_PATHS.has(people):
		errors.append("Pas de deck pour le peuple « %s »." % people)
		return cards
	var loader := CardLoader.new()
	cards = loader.load_file(DECK_PATHS[people])
	_collect_errors(loader)
	if cards.is_empty() and not loader.has_errors():
		errors.append("%s : deck vide." % DECK_PATHS[people])
	return cards


func _load_terrain(terrain_id: String) -> TerrainData:
	if terrain_id == "":
		return null
	var loader := TerrainLoader.new()
	var terrains: Array[TerrainData] = loader.load_file(TERRAINS_PATH)
	_collect_errors(loader)
	var found: TerrainData = TerrainLoader.find(terrains, terrain_id)
	if found == null and errors.is_empty():
		errors.append("%s : pas de terrain « %s »." % [TERRAINS_PATH, terrain_id])
	return found


## Un équipement de départ va sur un commandant qui existe et qui porte des équipements : sinon son
## héros commencerait sans lui, sans erreur.
func _check_starting_equipment(equipment: Array[EquipmentData], commanders: Array[CommanderData]) -> void:
	for item: EquipmentData in equipment:
		if not item.has_starting_place():
			continue
		var commander: CommanderData = CommanderLoader.find(commanders, item.starting_commander_id)
		if commander == null:
			errors.append(
				"%s (%s) : pas de commandant « %s » dans %s."
				% [EQUIPMENT_PATH, item.id, item.starting_commander_id, COMMANDERS_PATH]
			)
		elif not commander.carries_equipment:
			errors.append(
				"%s (%s) : %s a des effets fixes, il ne porte pas d'équipement."
				% [EQUIPMENT_PATH, item.id, commander.display_name]
			)


## Les erreurs de chargement d'un fichier de data/ rejoignent celles du match.
func _collect_errors(loader: CsvDataLoader) -> void:
	errors.append_array(loader.errors)
