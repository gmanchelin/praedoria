class_name MatchSetup
extends RefCounted
## Les paramètres d'un match, fixés avant son début. Le scénario en fournit une partie (terrain,
## premier joueur, objectifs, commandants, ressources du premier tour : voir apply_scenario).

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
## La graine de l'aléatoire du match : la même graine donne le même match.
var seed_value: int = 0


## Applique un scénario : son terrain, le joueur qui commence, les ressources du premier tour, l'objectif
## et les commandants de chaque joueur, et s'il peut les échanger avant le combat. Les joueurs suivent
## l'ordre des camps du scénario : `decks` doit suivre le même ordre.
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
	starting_resources = scenario.starting_resources
	pre_combat_swap_allowed = scenario.pre_combat_swap_allowed
	objectives.clear()
	front_commanders.clear()
	back_commanders.clear()
	for side: ScenarioSide in scenario.sides:
		objectives.append(side.objective)
		front_commanders.append(_commander(commanders, side.front_commander_id))
		back_commanders.append(_commander(commanders, side.back_commander_id))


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


## Le commandant de cet id ; null pour un id vide (un camp sans commandants).
func _commander(commanders: Array[CommanderData], commander_id: String) -> CommanderData:
	if commander_id == "":
		return null
	var commander: CommanderData = CommanderLoader.find(commanders, commander_id)
	assert(commander != null, "le commandant « %s » du scénario manque." % commander_id)
	return commander
