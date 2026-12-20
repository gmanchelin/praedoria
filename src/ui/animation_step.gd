class_name AnimationStep
extends RefCounted
## Une étape de la file d'animations (T15) : un événement que l'écran a reçu du moteur (ou une ligne du
## journal), avec ses arguments et l'image du match à son instant (DisplayFrame ; null pour une ligne
## du journal, qui ne change rien d'autre).

## Le nom du signal reçu : un signal de MatchEvents, ou line_added (le journal).
var event: StringName = &""
var args: Array = []
var frame: DisplayFrame = null
## Son rang d'arrivée depuis le début du match : 0, 1, 2…
var order: int = 0


func _init(step_event: StringName, step_args: Array, step_frame: DisplayFrame, step_order: int) -> void:
	event = step_event
	args = step_args
	frame = step_frame
	order = step_order


func is_log_line() -> bool:
	return event == &"line_added"
