class_name EffectContext
extends RefCounted
## Ce qu'un effet de carte voit et peut faire pendant sa résolution : qui le contrôle, la carte qui le
## produit, ses cibles, et les opérations du moteur qu'un effet a le droit d'utiliser.
##
## Les joueurs agissent par l'API de Match ; les effets, eux, passent par ce contexte. C'est le seul
## code hors de Match qui appelle ses opérations internes (préfixées par « _ »).

var game: Match
var controller: PlayerState
## La carte qui produit l'effet : le sort lancé, ou l'entité dont c'est la capacité.
var source: CardInstance
var targets: EffectTargets


func _init(
	a_game: Match, a_controller: PlayerState, a_source: CardInstance, a_targets: EffectTargets
) -> void:
	game = a_game
	controller = a_controller
	source = a_source
	targets = a_targets


func opponent() -> PlayerState:
	return game.state.opponent_of(controller.index)


func turn_number() -> int:
	return game.state.turn_number


## Le numéro du tour en cours : un bonus « jusqu'à la fin du tour » dure jusqu'à la fin de ce tour.
func end_of_this_turn() -> int:
	return game.state.turn_number


## La fin du prochain tour de l'adversaire : le tour suivant si c'est le tour du contrôleur, le tour
## en cours si c'est déjà celui de l'adversaire.
func end_of_opponent_turn() -> int:
	if game.state.active_player_index == controller.index:
		return game.state.turn_number + 1
	return game.state.turn_number


## Dégâts d'un effet : ils ignorent la Défense (GDD, Combat).
func deal_damage(target: CardInstance, amount: int) -> void:
	game._deal_effect_damage(target, amount, source)


## Engage la créature, qui ne se dégagera pas au début du prochain tour de son propriétaire.
func tap_and_lock(target: CardInstance) -> void:
	game._tap_and_lock(target)


## Déplace la créature sur cet emplacement de son plateau, sans l'engager.
func move(creature: CardInstance, place: BoardPlace) -> void:
	game._move_by_effect(creature, place)


func boost(creature: CardInstance, attack: int, defense: int, attack_range: int, last_turn: int) -> void:
	var modifier := StatModifier.new()
	modifier.attack = attack
	modifier.defense = defense
	modifier.attack_range = attack_range
	modifier.last_turn = last_turn
	game._add_modifier(creature, modifier)


## Soigne la créature, sans dépasser ses PV ; sans effet sur une créature qui ne peut plus être
## soignée (Milan dépeceur).
func heal(target: CardInstance, amount: int) -> void:
	game._heal(target, amount)


## Crée un jeton du contrôleur sur cet emplacement, déjà vérifié libre par les règles de ciblage.
func create_token(token_id: String, place: BoardPlace) -> void:
	game.create_token(controller.index, token_id, place.line, place.slot)


func draw_card() -> void:
	game._draw_card(controller)


## Dégage la carte, qui retrouve ses actions de combat (Aigle royal).
func untap(entity: CardInstance) -> void:
	game._untap_by_effect(entity)


func forbid_healing(creature: CardInstance) -> void:
	game._forbid_healing(creature)


## Jusqu'à la fin du tour, les créatures du contrôleur infligent `amount` dégâts de plus aux créatures
## déjà blessées (Curée).
func add_bonus_damage_to_wounded(amount: int) -> void:
	game._add_bonus_damage_to_wounded(controller, amount)
