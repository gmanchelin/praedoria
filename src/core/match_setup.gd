class_name MatchSetup
extends RefCounted
## Les paramètres d'un match, fixés avant son début. Le scénario en fournit une partie (terrain,
## premier joueur, objectifs, commandants : voir apply_scenario).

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
## sur la ligne arrière. Vides pour un match sans commandants (les tests).
var front_commanders: Array[CommanderData] = []
var back_commanders: Array[CommanderData] = []
## Le joueur qui commence, décidé par le scénario.
var first_player_index: int = 0
## La graine de l'aléatoire du match : la même graine donne le même match.
var seed_value: int = 0


## Applique un scénario : son terrain, le joueur qui commence, l'objectif et les commandants de chaque
## joueur. Les joueurs suivent l'ordre des camps du scénario : `decks` doit suivre le même ordre.
## `commanders` : tous les commandants connus (voir CommanderLoader), où trouver ceux du scénario.
func apply_scenario(
	scenario: ScenarioData, scenario_terrain: TerrainData, commanders: Array[CommanderData]
) -> void:
	assert(scenario.sides.size() == RulesConfig.PLAYER_COUNT, "un scénario a un camp par joueur.")
	assert(
		(scenario_terrain == null and scenario.terrain_id == "")
		or (scenario_terrain != null and scenario_terrain.id == scenario.terrain_id),
		"le terrain « %s » du scénario manque, ou n'est pas le bon." % scenario.terrain_id
	)
	terrain = scenario_terrain
	first_player_index = scenario.first_player_index()
	objectives.clear()
	front_commanders.clear()
	back_commanders.clear()
	for side: ScenarioSide in scenario.sides:
		objectives.append(side.objective)
		front_commanders.append(_commander(commanders, side.front_commander_id))
		back_commanders.append(_commander(commanders, side.back_commander_id))


## Écran d'avant-combat : le joueur peut échanger la position de ses deux commandants avant de lancer
## le match (GDD, Début et fin de partie).
func swap_starting_commanders(player_index: int) -> void:
	assert(
		player_index >= 0 and player_index < front_commanders.size(),
		"pas de commandants pour le joueur %d : appliquez d'abord le scénario." % player_index
	)
	var former_front: CommanderData = front_commanders[player_index]
	front_commanders[player_index] = back_commanders[player_index]
	back_commanders[player_index] = former_front


func _commander(commanders: Array[CommanderData], commander_id: String) -> CommanderData:
	var commander: CommanderData = CommanderLoader.find(commanders, commander_id)
	assert(commander != null, "le commandant « %s » du scénario manque." % commander_id)
	return commander
