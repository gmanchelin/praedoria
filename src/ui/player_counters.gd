class_name PlayerCounters
extends Label
## Les ressources et le compteur d'objectif d'un joueur, sur une ligne entre sa main et sa moitié du
## plateau : son nom (marqué s'il est le joueur actif), ses ressources, son compteur d'objectif (une
## pastille allumée par compteur gagné) et le nombre de cartes de sa main.

const ACTIVE_MARKER: String = "▶ "
const LIT_COUNTER: String = "●"
const UNLIT_COUNTER: String = "○"


func _init() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Les ressources et le compteur de ce joueur, nommé `player_name`.
func show_player(game: Match, player: PlayerState, player_name: String) -> void:
	text = _info_text(game, player, player_name)


func _info_text(game: Match, player: PlayerState, player_name: String) -> String:
	var parts: Array[String] = []
	var marker: String = ACTIVE_MARKER if player.index == game.state.active_player_index else ""
	parts.append("%s%s" % [marker, player_name])
	parts.append("Ressources : %d / %d" % [player.resources, player.max_resources])
	var objective: Objective = game.objective_of(player.index)
	if objective != null:
		var lit: int = mini(objective.counter, objective.threshold)
		parts.append("%s : %s (%s)" % [
			objective.counter_name(),
			LIT_COUNTER.repeat(lit) + UNLIT_COUNTER.repeat(objective.threshold - lit),
			objective.display_name(),
		])
	parts.append("Main : %d" % player.hand.size())
	return "    ·    ".join(parts)
