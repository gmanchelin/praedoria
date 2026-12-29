class_name MatchFixture
extends RefCounted
## Un match prêt pour les tests de sorts et d'effets : des decks de remplissage sans effet, les jetons
## et les races de data/, et les vraies cartes des decks (les deux du POC, et celui des bandits d'une
## escarmouche), que chaque test pose où il en a besoin (en main ou en jeu). Le premier joueur est le
## second de la liste, comme dans le scénario du POC : sur demande, chacun a les commandants que lui
## donne ce scénario.

const FIRST_PLAYER: int = 1
const SECOND_PLAYER: int = 0
const DECK_PATHS: Array[String] = [
	"res://data/deck_batrachians.csv", "res://data/deck_birds.csv", "res://data/deck_bandits.csv",
]
const TOKENS_PATH: String = "res://data/tokens.csv"
const RACES_PATH: String = "res://data/races.csv"
const TERRAINS_PATH: String = "res://data/terrains.csv"
const COMMANDERS_PATH: String = "res://data/commanders.csv"
const EQUIPMENT_PATH: String = "res://data/equipment.csv"
const SCENARIOS_PATH: String = "res://data/scenarios.csv"
const POC_SCENARIO: String = "invasion_du_grand_etang"
## Garde-fou des boucles qui font avancer le match.
const MAX_STEPS: int = 50
## Les fenêtres que pass_all passe. Pas le replay (NEW_ATTACK_TARGET) : pass_priority permet aussi
## d'y renoncer, mais c'est un choix de l'attaquant, que chaque test fait lui-même.
const PASSABLE_DECISIONS: Array[MatchState.Decision] = [
	MatchState.Decision.RESPOND, MatchState.Decision.PHASE_WINDOW, MatchState.Decision.TERRAIN_TOKEN,
]

var game: Match
var first: PlayerState
var second: PlayerState
var _cards: Dictionary[String, CardData] = {}


## `terrain_id` : le terrain du match (CardIds.SWAMP_TERRAIN…), aucun par défaut. `objectives` : celui
## de chaque joueur, dans l'ordre des joueurs ; aucun par défaut. `with_commanders` : les commandants
## du scénario du POC (Torita, Shogun Kaeru et le Eprex, Seigneur des Serres devant), aucun par défaut.
## `terrain` : un terrain construit par le test, à la place de celui de `terrain_id`. `adjust` : reçoit
## le MatchSetup juste avant la création du match, pour y changer ce que le test veut (ressources de
## départ, commandants d'un seul camp…). `create` : crée le match à partir du MatchSetup, à la place
## de Match.new (un match dont le test remplace une règle).
func _init(
	terrain_id: String = "", objectives: Array[ObjectiveData] = [], with_commanders: bool = false,
	terrain: TerrainData = null, adjust: Callable = Callable(), create: Callable = Callable()
) -> void:
	for path: String in DECK_PATHS:
		for card: CardData in CardLoader.new().load_file(path):
			_cards[card.id] = card
	var setup := MatchSetup.new()
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var filler := creature(0, 0, 1)
		filler.id = "remplissage"
		filler.copies = RulesConfig.DECK_SIZE
		setup.decks.append(DeckBuilder.build([filler]))
	setup.tokens = TokenLoader.new().load_file(TOKENS_PATH)
	setup.races = RaceLoader.new().load_file(RACES_PATH)
	setup.first_player_index = FIRST_PLAYER
	if terrain_id != "":
		setup.terrain = TerrainLoader.find(TerrainLoader.new().load_file(TERRAINS_PATH), terrain_id)
		assert(setup.terrain != null, "terrain « %s » absent de %s." % [terrain_id, TERRAINS_PATH])
	if terrain != null:
		setup.terrain = terrain
	setup.objectives = objectives
	if with_commanders:
		_add_poc_commanders(setup)
	if adjust.is_valid():
		adjust.call(setup)
	game = create.call(setup) if create.is_valid() else Match.new(setup)
	first = game.state.players[FIRST_PLAYER]
	second = game.state.players[SECOND_PLAYER]


## Les commandants du scénario du POC, sans le reste du scénario (terrain, objectifs).
static func _add_poc_commanders(setup: MatchSetup) -> void:
	var commanders := CommanderLoader.new().load_file(COMMANDERS_PATH)
	var scenario := ScenarioLoader.find(ScenarioLoader.new().load_file(SCENARIOS_PATH), POC_SCENARIO)
	for side: ScenarioSide in scenario.sides:
		setup.front_commanders.append(CommanderLoader.find(commanders, side.front_commander_id))
		setup.back_commanders.append(CommanderLoader.find(commanders, side.back_commander_id))


## Tous les commandants de data/ ; ceux qui portent des équipements (les deux héros d'une escarmouche)
## ont leur équipement de départ, comme dans un scénario (MatchSetup.apply_scenario).
static func commanders() -> Array[CommanderData]:
	var all := CommanderLoader.new().load_file(COMMANDERS_PATH)
	for item: EquipmentData in EquipmentLoader.new().load_file(EQUIPMENT_PATH):
		if item.has_starting_place():
			CommanderLoader.find(all, item.starting_commander_id).set_equipment(item.starting_line, item)
	return all


## Une carte des decks de data/, par son id.
func card(id: String) -> CardData:
	assert(_cards.has(id), "carte « %s » absente des decks." % id)
	return _cards[id]


## Un sort des decks du POC qu'un test peut modifier (le rendre rapide, lui donner une allégeance) :
## son effet reste celui de la carte, retrouvé par son id.
func spell_copy(id: String) -> CardData:
	var source: CardData = card(id)
	assert(source.is_spell(), "« %s » n'est pas un sort." % id)
	var data := CardData.new()
	data.id = source.id
	data.display_name = source.display_name
	data.card_type = source.card_type
	data.spell_speed = source.spell_speed
	data.cost = source.cost
	data.race = source.race
	data.allegiance = source.allegiance
	data.effect_text = source.effect_text
	return data


func to_hand(player: PlayerState, id: String) -> CardInstance:
	var instance := CardInstance.new(card(id))
	player.hand.append(instance)
	return instance


## Met en main un sort des decks du POC rendu rapide pour le test. Brume du Marais rendue rapide sert
## de sort rapide qui vise une créature adverse, ce qu'aucun sort rapide du POC ne fait.
func fast_spell_to_hand(player: PlayerState, id: String) -> CardInstance:
	var data := spell_copy(id)
	data.spell_speed = CardData.SpellSpeed.FAST
	var instance := CardInstance.new(data)
	player.hand.append(instance)
	return instance


func put(player: PlayerState, data: CardData, line: Board.Line, slot: int) -> CardInstance:
	var entity := CardInstance.new(data)
	player.board.place(entity, line, slot)
	return entity


## Pose en jeu une carte des decks du POC.
func put_card(player: PlayerState, id: String, line: Board.Line, slot: int) -> CardInstance:
	return put(player, card(id), line, slot)


func tadpole(player: PlayerState, line: Board.Line, slot: int) -> CardInstance:
	var result: ActionResult = game.create_token(player.index, CardIds.TADPOLE_TOKEN, line, slot)
	assert(result.ok, result.reason)
	return player.board.entity_at(line, slot)


static func creature(
	attack: int, defense: int, hp: int, attack_range: int = 1, race: String = "", traits: Array[String] = []
) -> CardData:
	var data := CardData.new()
	data.id = "creature_testee"
	data.display_name = "Créature testée"
	data.card_type = CardData.CardType.CREATURE
	data.copies = 1
	data.attack = attack
	data.defense = defense
	data.hp = hp
	data.attack_range = attack_range
	data.race = race
	data.traits = traits
	return data


static func artifact(defense: int, hp: int) -> CardData:
	var data := CardData.new()
	data.id = "artefact_teste"
	data.card_type = CardData.CardType.ARTIFACT
	data.copies = 1
	data.defense = defense
	data.hp = hp
	return data


## Passe tant qu'un joueur peut répondre, jouer dans une fenêtre de phase, ou invoquer le jeton du
## terrain.
func pass_all() -> void:
	for _step: int in MAX_STEPS:
		if not PASSABLE_DECISIONS.has(game.awaited_decision()):
			return
		game.pass_priority(game.awaited_player())


## Termine le tour du joueur actif, depuis sa phase principale ou sa phase de combat, en passant
## toutes les fenêtres jusqu'à la phase principale du joueur suivant.
func end_turn() -> void:
	var player_index: int = game.state.active_player_index
	for _step: int in MAX_STEPS:
		if game.state.active_player_index != player_index and game.state.phase == MatchState.Phase.MAIN:
			if game.awaited_decision() == MatchState.Decision.PLAY:
				return
		match game.awaited_decision():
			MatchState.Decision.PLAY:
				game.end_phase(player_index)
			MatchState.Decision.RESPOND, MatchState.Decision.PHASE_WINDOW, MatchState.Decision.TERRAIN_TOKEN:
				game.pass_priority(game.awaited_player())
			MatchState.Decision.HAND_DISCARD:
				game.discard_for_hand_limit(player_index, game.state.active_player().hand[0])
			_:
				return
