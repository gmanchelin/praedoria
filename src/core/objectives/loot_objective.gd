class_name LootObjective
extends Objective
## Détrousser (les bandits, dans une escarmouche) : à la fin de votre phase de combat, si vous
## contrôlez sur votre ligne de front une créature dégagée, en jeu depuis le début du tour : +1
## compteur Butin (GDD, Escarmouche : les bandits).
##
## Un seul Butin par tour, quel que soit le nombre de créatures qui remplissent la condition. C'est le
## moteur qui dit, à la fin de la phase de combat, si le joueur actif contrôle un tel voleur
## (MatchEvents.combat_phase_ended) : l'objectif ne fouille pas le plateau.


func listen_to(events: MatchEvents) -> void:
	events.combat_phase_ended.connect(_on_combat_phase_ended)


func display_name() -> String:
	return "Détrousser"


func counter_name() -> String:
	return "Butin"


func counts_thieves() -> bool:
	return true


func _on_combat_phase_ended(player_index: int, _creatures_controlled: Array[int], controls_thief: bool) -> void:
	if player_index == owner_index and controls_thief:
		_add_point()
