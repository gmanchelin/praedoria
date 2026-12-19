class_name DecimateObjective
extends Objective
## Décimer l'ennemi (l'Armée des prédateurs, dans le scénario du POC) : +1 compteur Conquête par
## créature ennemie non-jeton tuée à l'issue d'un combat ; +1 à la fin de votre tour si l'adversaire
## ne contrôle aucune créature à la fin de votre phase de combat (GDD, Périmètre du POC).
##
## Une créature tuée par une attaque ou par une riposte rapporte un compteur, quel que soit le tour ;
## pas si elle meurt d'un sort, même en phase de combat, ni du poison, ni pour payer un coût.

var _opponent_had_no_creature: bool = false


func listen_to(events: MatchEvents) -> void:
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


func _on_combat_phase_ended(player_index: int, creatures_controlled: Array[int]) -> void:
	if player_index == owner_index:
		_opponent_had_no_creature = creatures_controlled[opponent_index()] == 0


func _on_turn_ended(player_index: int, _turn_number: int) -> void:
	if player_index == owner_index and _opponent_had_no_creature:
		_opponent_had_no_creature = false
		_add_point()
