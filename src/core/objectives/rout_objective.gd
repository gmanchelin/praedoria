class_name RoutObjective
extends Objective
## Mettre en fuite (le joueur, dans une escarmouche contre des bandits) : +1 compteur Déroute par
## créature adverse non-jeton détruite, quelle que soit la cause (GDD, Escarmouche : les bandits).
##
## La Déroute compte les morts au combat (attaque ou riposte), par un sort ou une capacité, et par le
## poison, quel que soit le tour. Un jeton ne rapporte rien, un artéfact non plus, ni l'une de vos
## propres créatures.


func listen_to(events: MatchEvents) -> void:
	events.entity_destroyed.connect(_on_entity_destroyed)


func display_name() -> String:
	return "Mettre en fuite"


func counter_name() -> String:
	return "Déroute"


## « Quelle que soit la cause » : la cause n'est pas regardée. Une créature adverse détruite pour payer
## un coût de son propriétaire (DestructionCause.COST) compte donc aussi.
func _on_entity_destroyed(player_index: int, entity: CardInstance, _cause: MatchEvents.DestructionCause) -> void:
	if player_index != opponent_index():
		return
	if entity.data.is_creature() and not entity.is_token:
		_add_point()
