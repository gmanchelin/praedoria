class_name VolumeControls
extends VBoxContainer
## Les volumes, dans le menu (Échap) : une ligne par bus, « Musique » et « Effets », avec un bouton
## « - », le niveau (7/10) et un bouton « + ». Les boutons ont la taille des autres boutons du menu ;
## un cran est un clic (SoundPlayer, AudioSettings).

const BUS_LABELS: Dictionary[SoundPlayer.Bus, String] = {
	SoundPlayer.Bus.MUSIC: "Musique", SoundPlayer.Bus.EFFECTS: "Effets",
}
## Le trait d'union de m5x7, comme le « + » : le signe moins (−) n'y est pas, la police de secours le
## dessinerait autrement.
const DOWN_TEXT: String = "-"
const UP_TEXT: String = "+"
## Une ligne tient dans la largeur des boutons du menu (150 px), centrée : nom, « - », niveau, « + ». Le
## nom ne colle pas au bord de la fenêtre.
const NAME_WIDTH: int = 54
const STEP_BUTTON_SIZE: Vector2i = Vector2i(18, 18)
const LEVEL_WIDTH: int = 36
const SEPARATION: int = 6

var _sound: SoundPlayer
var _level_labels: Dictionary[SoundPlayer.Bus, Label] = {}
var _down_buttons: Dictionary[SoundPlayer.Bus, Button] = {}
var _up_buttons: Dictionary[SoundPlayer.Bus, Button] = {}


func _init(sound: SoundPlayer) -> void:
	_sound = sound
	add_theme_constant_override("separation", SEPARATION)
	for bus: SoundPlayer.Bus in BUS_LABELS:
		_add_row(bus)
	refresh()


## Change le volume de ce bus d'un cran (+1 ou −1), comme ses boutons.
func step(bus: SoundPlayer.Bus, steps: int) -> void:
	_sound.step_volume(bus, steps)
	refresh()


## Remet chaque ligne au volume du moment ; un bouton qui ne peut plus rien changer est grisé.
func refresh() -> void:
	for bus: SoundPlayer.Bus in BUS_LABELS:
		var level: int = _sound.volume_level(bus)
		_level_labels[bus].text = "%d/%d" % [level, AudioSettings.MAX_LEVEL]
		_down_buttons[bus].disabled = level == 0
		_up_buttons[bus].disabled = level == AudioSettings.MAX_LEVEL


func level_text(bus: SoundPlayer.Bus) -> String:
	return _level_labels[bus].text


func down_button(bus: SoundPlayer.Bus) -> Button:
	return _down_buttons[bus]


func up_button(bus: SoundPlayer.Bus) -> Button:
	return _up_buttons[bus]


func _add_row(bus: SoundPlayer.Bus) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SEPARATION)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	var name_label := Label.new()
	name_label.text = BUS_LABELS[bus]
	name_label.custom_minimum_size = Vector2(NAME_WIDTH, 0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	_down_buttons[bus] = _add_step_button(row, DOWN_TEXT, bus, -1)
	var level_label := Label.new()
	level_label.custom_minimum_size = Vector2(LEVEL_WIDTH, 0)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(level_label)
	_level_labels[bus] = level_label
	_up_buttons[bus] = _add_step_button(row, UP_TEXT, bus, 1)


func _add_step_button(row: HBoxContainer, text: String, bus: SoundPlayer.Bus, steps: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(STEP_BUTTON_SIZE)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(step.bind(bus, steps))
	row.add_child(button)
	return button
