class_name PhaseBar
extends VBoxContainer
## Le bandeau de phase, entre les deux moitiés du plateau : le tour, le joueur actif et la phase, les
## boutons (annuler, échanger les commandants, passer, terminer la phase), puis la consigne (ce que le
## moteur attend) et le message d'un clic qui ne mène à rien.
##
## Il affiche ce que lui donne l'écran. Ses boutons remontent à l'écran : « Annuler » annule les
## éléments choisis (cancel_clicked), les autres se cliquent par leur clé (key_clicked, ActionKeys).

## Un bouton qui joue une action est cliqué : sa clé (ActionKeys).
signal key_clicked(key: String)
## « Annuler » est cliqué.
signal cancel_clicked

const NOTICE_COLOR: Color = Color(1.0, 0.5, 0.45)
const PHASE_NAMES: Dictionary[MatchState.Phase, String] = {
	MatchState.Phase.NOT_STARTED: "Avant le match",
	MatchState.Phase.DRAW: "Pioche",
	MatchState.Phase.MAIN: "Phase principale",
	MatchState.Phase.COMBAT: "Phase de combat",
	MatchState.Phase.END: "Fin de tour",
}

var _phase_label: Label
var _instruction_label: Label
var _notice_label: Label
var _end_phase_button: Button
var _swap_button: Button
var _pass_button: Button
var _cancel_button: Button


func _init() -> void:
	add_theme_constant_override("separation", 2)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	add_child(top)
	_phase_label = Label.new()
	_phase_label.add_theme_font_size_override("font_size", MatchScreen.TITLE_FONT_SIZE)
	_phase_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_phase_label)
	_cancel_button = _bar_button(top, "Annuler", cancel_clicked.emit)
	_swap_button = _bar_button(top, "Échanger les commandants", key_clicked.emit.bind(ActionKeys.SWAP_BUTTON))
	_pass_button = _bar_button(top, "Passer", key_clicked.emit.bind(ActionKeys.PASS_BUTTON))
	_end_phase_button = _bar_button(top, "Terminer la phase", key_clicked.emit.bind(ActionKeys.END_PHASE_BUTTON))
	var bottom := HBoxContainer.new()
	add_child(bottom)
	_instruction_label = Label.new()
	_instruction_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_instruction_label.clip_text = true
	bottom.add_child(_instruction_label)
	_notice_label = Label.new()
	_notice_label.add_theme_color_override("font_color", NOTICE_COLOR)
	bottom.add_child(_notice_label)


## Le tour, le joueur actif et la phase ; `decider`, s'il n'est pas vide, est le joueur qui doit
## décider alors que ce n'est pas son tour. Le bouton de fin de phase nomme la phase qu'il termine.
func show_phase(state: MatchState, names: Array[String], decider: String) -> void:
	var text: String = "Tour %d    ·    %s    ·    %s" % [
		state.turn_number, names[state.active_player_index], PHASE_NAMES[state.phase]
	]
	if decider != "":
		text += "    ·    à %s de décider" % decider
	_phase_label.text = text
	_end_phase_button.text = (
		"Terminer la phase de combat" if state.phase == MatchState.Phase.COMBAT
		else "Terminer la phase principale"
	)


## Ce que le moteur attend, en une phrase.
func show_instruction(text: String) -> void:
	_instruction_label.text = text


## Le message d'un clic qui ne mène à rien, ou d'une action refusée ; vide, aucun.
func show_notice(text: String) -> void:
	_notice_label.text = text


## Chaque bouton s'active si le sélecteur attend son clic ; « Annuler », s'il y a des éléments choisis.
func show_buttons(picker: ActionPicker, game: Match) -> void:
	var clickable: Dictionary[String, bool] = picker.clickable_keys()
	_end_phase_button.disabled = not clickable.has(ActionKeys.END_PHASE_BUTTON)
	_swap_button.disabled = not clickable.has(ActionKeys.SWAP_BUTTON)
	_pass_button.disabled = not clickable.has(ActionKeys.PASS_BUTTON)
	_pass_button.text = _pass_button_text(picker, game)
	_cancel_button.disabled = picker.selected.is_empty()


## Plus aucun bouton ne répond.
func disable_buttons() -> void:
	for button: Button in [_end_phase_button, _swap_button, _pass_button, _cancel_button]:
		button.disabled = true


func phase_text() -> String:
	return _phase_label.text


func instruction_text() -> String:
	return _instruction_label.text


func notice_text() -> String:
	return _notice_label.text


## Le texte du bouton : celui de l'action qu'il joue (refuser le Têtard, renoncer à l'attaque…).
static func _pass_button_text(picker: ActionPicker, game: Match) -> String:
	for action: MatchAction in picker.actions:
		if action.kind == MatchAction.Kind.PASS:
			return ActionLabels.of(action, game)
	return "Passer"


func _bar_button(parent: Control, text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	parent.add_child(button)
	return button
