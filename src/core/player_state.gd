class_name PlayerState
extends RefCounted
## Ce que possède un joueur pendant un match : son deck, sa main, sa défausse et ses ressources.

## 0 ou 1 : la place du joueur dans MatchState.players.
var index: int
## Le dessus du deck est la fin du tableau : on pioche avec pop_back().
var deck: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var discard: Array[CardInstance] = []
var board: Board = Board.new()
## Points de ressource disponibles. Ils ne se rechargent qu'au début du tour du joueur : ceux qu'il
## ne dépense pas restent disponibles pendant le tour adverse.
var resources: int = 0
var max_resources: int = 0
## Nombre de tours que ce joueur a commencés. À son tour N, son maximum de ressources vaut min(N, 10).
var turns_started: int = 0
## Curée : jusqu'à la fin du tour `bonus_damage_to_wounded_turn`, les créatures du joueur infligent
## `bonus_damage_to_wounded` dégâts de plus aux créatures déjà blessées.
var bonus_damage_to_wounded: int = 0
var bonus_damage_to_wounded_turn: int = -1


func _init(player_index: int, cards: Array) -> void:
	index = player_index
	deck.assign(cards)
