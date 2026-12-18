class_name MatchSetup
extends RefCounted
## Les paramètres d'un match, fixés avant son début. Le scénario en fournit une partie (terrain,
## premier joueur, objectifs : voir apply_scenario).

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
## Le joueur qui commence, décidé par le scénario.
var first_player_index: int = 0
## La graine de l'aléatoire du match : la même graine donne le même match.
var seed_value: int = 0


## Applique un scénario : son terrain, le joueur qui commence et l'objectif de chaque joueur. Les
## joueurs suivent l'ordre des camps du scénario : `decks` doit suivre le même ordre.
func apply_scenario(scenario: ScenarioData, scenario_terrain: TerrainData) -> void:
	assert(scenario.sides.size() == RulesConfig.PLAYER_COUNT, "un scénario a un camp par joueur.")
	assert(
		(scenario_terrain == null and scenario.terrain_id == "")
		or (scenario_terrain != null and scenario_terrain.id == scenario.terrain_id),
		"le terrain « %s » du scénario manque, ou n'est pas le bon." % scenario.terrain_id
	)
	terrain = scenario_terrain
	first_player_index = scenario.first_player_index()
	objectives.clear()
	for side: ScenarioSide in scenario.sides:
		objectives.append(side.objective)
