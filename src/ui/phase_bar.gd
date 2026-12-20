class_name PhaseBar
extends Control
## Le déroulement du tour, en quatre places de l'écran :
## - le bandeau de phase, entre les deux moitiés du plateau (gabarit) : le tour, le joueur actif et la
##   phase ; deux flèches dorées pointent vers la moitié du joueur actif, si elles tiennent à côté du
##   texte ;
## - la consigne, dans la boîte à gauche du plateau, au-dessus de la zone de résolution : ce que le
##   moteur attend ;
## - l'aide, dans la boîte sous la zone de résolution : que cliquer, et le message d'un clic qui ne mène
##   à rien ;
## - le bouton du bas à gauche (gabarit, « Fin de phase ») : il annule les éléments choisis s'il y en a,
##   sinon il termine la phase, ou passe (refuse le Têtard, renonce à l'attaque) quand c'est ce que le
##   moteur propose.
##
## Il affiche ce que lui donne l'écran. Son bouton remonte à l'écran : « Annuler » annule les éléments
## choisis (cancel_clicked), les autres se cliquent par leur clé (key_clicked, ActionKeys).

## Un bouton qui joue une action est cliqué : sa clé (ActionKeys).
signal key_clicked(key: String)
## « Annuler » est cliqué.
signal cancel_clicked

const PHASE_NAMES: Dictionary[MatchState.Phase, String] = {
	MatchState.Phase.NOT_STARTED: "Avant le match",
	MatchState.Phase.DRAW: "Pioche",
	MatchState.Phase.MAIN: "Principale",
	MatchState.Phase.COMBAT: "Combat",
	MatchState.Phase.END: "Fin de tour",
}
## Le nom d'un peuple dans le bandeau, sans « Peuple du » : « Grand-Étang », « Prédateurs Aériens ».
const PEOPLE_PREFIXES: Array[String] = ["Peuple des ", "Peuple du ", "Peuple de la ", "Peuple de l'", "Peuple "]
const SEPARATOR: String = " · "
const END_PHASE_TEXT: String = "Fin de phase"
const CANCEL_TEXT: String = "Annuler"
## Le bouton passe : ses mots courts, selon ce que le moteur attend ; le texte entier de l'action est
## dans son infobulle.
const PASS_TEXTS: Dictionary[MatchState.Decision, String] = {
	MatchState.Decision.TERRAIN_TOKEN: "Refuser",
	MatchState.Decision.NEW_ATTACK_TARGET: "Renoncer",
}
const PASS_TEXT: String = "Passer"
## Les flèches du bandeau : un triangle de 7 px de large, juste après les bouts à queue d'aronde du
## bandeau (8 px, leur clou doré compris) ; plus loin, elles mordraient sur « Tour 12 · Prédateurs
## Aériens · Principale ».
const ARROW_HALF_WIDTH: int = 3
const ARROW_WIDTH: int = 2 * ARROW_HALF_WIDTH + 1
const ARROW_HEIGHT: int = 4
const ARROW_INSET: int = ScreenLayout.PHASE_BAND_FRAME_END

## Le joueur dont la moitié est en haut de l'écran.
var top_player_index: int = 1
## Le décalage du texte du bandeau, en pixels vers la droite : la file d'animations le fait glisser à sa
## place quand la phase change (T15).
var band_text_offset: int = 0:
	set(value):
		band_text_offset = value
		queue_redraw()
var _band_text: String = ""
var _active_player: int = -1
var _instruction: String = ""
var _hint: String = ""
var _notice: String = ""
var _instruction_box: TextBox
var _help_box: TextBox
var _button: Button
## Ce que fait le bouton : annuler, ou cliquer cette clé.
var _button_key: String = ""
var _button_cancels: bool = false
var _band_box: StyleBoxTexture = PixelTheme.phase_band_box()


func _init() -> void:
	# Le thème d'abord : la taille d'un bouton se borne à celle de son texte, dans sa police.
	theme = PixelTheme.theme()
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_instruction_box = _text_box(ScreenLayout.INSTRUCTION_BOX)
	_help_box = _text_box(ScreenLayout.HELP_BOX)
	_button = Button.new()
	_button.text = END_PHASE_TEXT
	_button.disabled = true
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(_on_button_pressed)
	add_child(_button)
	PixelTheme.place(_button, ScreenLayout.END_PHASE_BUTTON)


## Le tour, le joueur actif et la phase. `decider`, s'il n'est pas vide, est le joueur qui doit décider
## alors que ce n'est pas son tour : la consigne le nomme déjà, le bandeau garde le joueur actif.
func show_phase(state: MatchState, names: Array[String], _decider: String = "") -> void:
	_active_player = state.active_player_index
	_band_text = "Tour %d%s%s%s%s" % [
		state.turn_number, SEPARATOR, short_people_name(names[state.active_player_index]), SEPARATOR,
		PHASE_NAMES[state.phase],
	]
	queue_redraw()


## Ce que le moteur attend, en une phrase.
func show_instruction(text: String) -> void:
	_instruction = text
	_update_box()


## Que cliquer, en plus discret, dans la boîte de l'aide.
func show_hint(text: String) -> void:
	_hint = text
	_update_box()


## Le message d'un clic qui ne mène à rien, ou d'une action refusée ; vide, aucun.
func show_notice(text: String) -> void:
	_notice = text
	_update_box()


## Le bouton : « Annuler » s'il y a des éléments choisis ; sinon terminer la phase, ou passer, si le
## sélecteur attend ce clic ; sinon grisé.
func show_buttons(picker: ActionPicker, game: Match) -> void:
	var clickable: Dictionary[String, bool] = picker.clickable_keys()
	_button_cancels = not picker.selected.is_empty()
	_button_key = ""
	_button.tooltip_text = ""
	if _button_cancels:
		_button.text = CANCEL_TEXT
	elif clickable.has(ActionKeys.END_PHASE_BUTTON):
		_button.text = END_PHASE_TEXT
		_button_key = ActionKeys.END_PHASE_BUTTON
		_button.tooltip_text = _action_text(picker, game, MatchAction.Kind.END_PHASE)
	elif clickable.has(ActionKeys.PASS_BUTTON):
		_button.text = PASS_TEXTS.get(game.awaited_decision(), PASS_TEXT)
		_button_key = ActionKeys.PASS_BUTTON
		_button.tooltip_text = _action_text(picker, game, MatchAction.Kind.PASS)
	else:
		_button.text = END_PHASE_TEXT
	_button.disabled = not _button_cancels and _button_key == ""


## Plus aucun bouton ne répond.
func disable_buttons() -> void:
	_button_cancels = false
	_button_key = ""
	_button.disabled = true


func phase_text() -> String:
	return _band_text


func instruction_text() -> String:
	return _instruction


func hint_text() -> String:
	return _hint


func notice_text() -> String:
	return _notice


func button() -> Button:
	return _button


func instruction_box() -> TextBox:
	return _instruction_box


func help_box() -> TextBox:
	return _help_box


## Le nom d'un peuple sans « Peuple du » : « Peuple du Grand-Étang » donne « Grand-Étang ».
static func short_people_name(people: String) -> String:
	for prefix: String in PEOPLE_PREFIXES:
		if people.begins_with(prefix):
			return people.trim_prefix(prefix)
	return people


func _draw() -> void:
	var band := Rect2(ScreenLayout.PHASE_BAND)
	_band_box.draw(get_canvas_item(), band)
	PixelTheme.draw_centered_text(self, Rect2(band.position + Vector2(band_text_offset, 0), band.size), _band_text, PixelTheme.TEXT)
	if _active_player < 0 or not arrows_fit(band, _band_text, band_text_offset):
		return
	var up: bool = _active_player == top_player_index
	for x: float in arrow_lefts(band):
		_draw_arrow(Vector2(x, band.position.y + floorf((band.size.y - ARROW_HEIGHT) / 2.0)), up)


## Le bord gauche des deux flèches de ce bandeau, juste après ses bouts.
static func arrow_lefts(band: Rect2) -> Array[float]:
	return [band.position.x + ARROW_INSET, band.end.x - ARROW_INSET - ARROW_WIDTH]


## Les flèches tiennent entre les bouts du bandeau et son texte centré, décalé de `offset` pixels vers
## la droite (le texte qui glisse quand la phase change, T15). Sinon (la fin de tour des Prédateurs
## Aériens), elles ne se dessinent pas plutôt que de cacher des lettres : le texte nomme déjà le joueur
## actif.
static func arrows_fit(band: Rect2, text: String, offset: int = 0) -> bool:
	var width: float = PixelTheme.text_width(text)
	var left: float = band.position.x + floorf((band.size.x - width) / 2.0) + offset
	var lefts: Array[float] = arrow_lefts(band)
	return left >= lefts[0] + ARROW_WIDTH and left + width <= lefts[1]


## Un triangle plein, pixel par pixel : pointe en haut (`up`) ou en bas.
func _draw_arrow(top_left: Vector2, up: bool) -> void:
	for row: int in ARROW_HEIGHT:
		var half: int = row if up else ARROW_HEIGHT - 1 - row
		var rect := Rect2(top_left + Vector2(ARROW_HALF_WIDTH - half, row), Vector2(2 * half + 1, 1))
		draw_rect(rect, PixelTheme.GOLD)


func _update_box() -> void:
	_instruction_box.set_text(_escaped(_instruction))
	var lines: Array[String] = []
	if _hint != "":
		lines.append(_colored(_hint, PixelTheme.TEXT_MUTED))
	if _notice != "":
		lines.append(_colored(_notice, PixelTheme.NOTICE))
	_help_box.set_text("\n".join(lines))


func _text_box(rect: Rect2i) -> TextBox:
	var box := TextBox.new()
	box.position = Vector2(rect.position)
	box.size = Vector2(rect.size)
	add_child(box)
	return box


func _on_button_pressed() -> void:
	if _button_cancels:
		cancel_clicked.emit()
	elif _button_key != "":
		key_clicked.emit(_button_key)


## Le texte entier de l'action de ce type que propose le sélecteur (« Refuser le Têtard du terrain »).
static func _action_text(picker: ActionPicker, game: Match, kind: MatchAction.Kind) -> String:
	for action: MatchAction in picker.actions:
		if action.kind == kind:
			return ActionLabels.of(action, game)
	return ""


static func _colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), _escaped(text)]


static func _escaped(text: String) -> String:
	return text.replace("[", "[lb]")
