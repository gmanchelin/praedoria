class_name DecimateObjective
extends Objective
## Décimer l'ennemi (l'Armée des prédateurs, dans le scénario du POC) : +1 compteur Conquête par
## créature ennemie non-jeton tuée à l'issue d'un combat ; à partir de votre 2e tour, +1 à la fin de
## votre tour si l'adversaire ne contrôle aucune créature à la fin de votre phase de combat (GDD,
## Périmètre du POC).
##
## Une créature tuée par une attaque ou par une riposte rapporte un compteur, quel que soit le tour ;
## pas si elle meurt d'un sort, même en phase de combat, ni du poison, ni pour payer un coût.

## Votre tour à partir duquel l'adversaire sans créature rapporte un compteur (2 : à partir de votre
## 2e tour).
var from_own_turn: int
var _own_turns: int = 0
var _opponent_had_no_creature: bool = false


func _init(objective_owner: int, data: ObjectiveData) -> void:
	super(objective_owner, data)
	from_own_turn = data.from_own_turn


func listen_to(events: MatchEvents) -> void:
	events.turn_started.connect(_on_turn_started)
	events.entity_destroyed.connect(_on_entity_destroyed)
	events.combat_phase_ended.connect(_on_combat_phase_ended)
	events.turn_ended.connect(_on_turn_ended)


func display_name() -> String:
	return "Décimer l'ennemi"


func counter_name() -> String:
	return "Conquête"


func _on_entity_destroyed(player_index: int, entity: CardInstance, cause: MatchEvents.DestructionCause) -> void:
	if player_index != opponent_index() or cause != MatchEvents.DestructionCause.COMBAT:
		return
	if entity.data.is_creature() and not entity.is_token:
		_add_point()


func _on_turn_started(player_index: int, _turn_number: int) -> void:
	if player_index == owner_index:
		_own_turns += 1


func _on_combat_phase_ended(
	player_index: int, creatures_controlled: Array[int], _controls_thief: bool
) -> void:
	if player_index == owner_index:
		_opponent_had_no_creature = _own_turns >= from_own_turn and creatures_controlled[opponent_index()] == 0


func _on_turn_ended(player_index: int, _turn_number: int) -> void:
	if player_index == owner_index and _opponent_had_no_creature:
		_opponent_had_no_creature = false
		_add_point()
