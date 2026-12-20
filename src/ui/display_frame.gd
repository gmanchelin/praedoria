class_name DisplayFrame
extends RefCounted
## Ce que l'écran montre du match à l'instant d'un événement du moteur (T15) : une copie légère de
## l'état, prise au moment où le moteur émet l'événement. Le moteur résout tout d'un coup ; pendant que
## la file d'animations rattrape, l'écran affiche, à chaque étape, l'image de son événement, et jamais
## l'état final avant son heure (une créature tuée reste là jusqu'à sa mort à l'écran, ses PV sont ceux
## du moment).
##
## La copie garde les mêmes cartes (CardInstance) que le moteur : ce sont les listes et les places qui
## sont copiées (main, deck, défausse, plateau, zone de résolution), avec la face de chaque entité en jeu
## (stats du moment, statuts) et le compteur d'objectif de chaque joueur. Les vues l'affichent par
## leurs méthodes habituelles (BoardHalf, HandRow, PlayerCounters, ResolutionZone, PhaseBar).

## La copie de l'état : joueurs (main, deck, défausse, plateau, ressources, commandants), tour, phase,
## joueur actif, zone de résolution.
var state: MatchState = null
## La face de chaque entité en jeu, à cet instant.
var faces: Dictionary[CardInstance, CardFace] = {}
## Le compteur d'objectif de chaque joueur, dans l'ordre des joueurs.
var objective_counters: Array[int] = []


## L'image du match à cet instant. `glossary` sert aux faces (l'icône du Vol).
static func capture(game: Match, glossary: CardGlossary) -> DisplayFrame:
	var frame := DisplayFrame.new()
	var live: MatchState = game.state
	var copy := MatchState.new()
	copy.active_player_index = live.active_player_index
	copy.turn_number = live.turn_number
	copy.phase = live.phase
	copy.outcome = live.outcome
	copy.winner_index = live.winner_index
	copy.resolution_zone = live.resolution_zone.duplicate()
	for player: PlayerState in live.players:
		copy.players.append(_copy_player(player))
		for entity: CardInstance in player.board.entities():
			frame.faces[entity] = CardFace.of(game, entity, player.index, true, glossary)
		var objective: Objective = game.objective_of(player.index)
		frame.objective_counters.append(objective.counter if objective != null else 0)
	frame.state = copy
	return frame


## La place de cette entité sur le plateau de cette image, ou null si elle n'y est pas.
func place_of(entity: CardInstance) -> BoardPlace:
	for player: PlayerState in state.players:
		if player.board.contains(entity):
			return BoardPlace.new(player.board.line_of(entity), player.board.slot_of(entity))
	return null


## Le joueur dont le plateau porte cette entité, dans cette image, ou -1.
func owner_of(entity: CardInstance) -> int:
	for player: PlayerState in state.players:
		if player.board.contains(entity):
			return player.index
	return -1


static func _copy_player(player: PlayerState) -> PlayerState:
	var copy := PlayerState.new(player.index, player.deck)
	copy.hand = player.hand.duplicate()
	copy.discard = player.discard.duplicate()
	copy.resources = player.resources
	copy.max_resources = player.max_resources
	copy.board = Board.new()
	copy.board.front = player.board.front.duplicate()
	copy.board.back = player.board.back.duplicate()
	copy.front_commander = _copy_commander(player.front_commander)
	copy.back_commander = _copy_commander(player.back_commander)
	return copy


## Un commandant engagé ou non à cet instant.
static func _copy_commander(commander: Commander) -> Commander:
	if commander == null:
		return null
	var copy := Commander.new(commander.data)
	copy.tapped = commander.tapped
	return copy
