class_name PreCombatScreen
extends Control
## L'écran d'avant-combat (GDD, Début et fin de partie) : avant le match, il présente au joueur ce que
## lui annonce l'Oracle de l'objectif adverse, sa propre condition de victoire, qui joue en premier,
## ses commandants (qu'il peut échanger) et ceux de l'adversaire, puis un bouton pour lancer le combat.
##
## Tout vient des données du scénario (data/scenarios.csv, data/commanders.csv) : l'écran ne contient
## aucun texte de règle. L'échange des commandants passe par MatchSetup, avant que le match existe.

## Le joueur a fini de se préparer : le match se lance avec la configuration choisie.
signal launch_requested

## Le portrait du Crapaud Oracle.
const ORACLE_PORTRAIT_PATH: String = "res://data/images/praedoria-art/portrait_crapaud_oracle.png"
## Le portrait est en pixel art : agrandi d'un facteur entier, sans lissage.
const PORTRAIT_SCALE: int = 3
const ORACLE_CAPTION: String = "L'Oracle a parlé :"
const OBJECTIVE_CAPTION: String = "L'objectif adverse :"
const OPEN_QUOTE: String = "« "
const CLOSE_QUOTE: String = " »"
## L'italique : le texte penché, comme celui du thème par défaut de Godot.
const ITALIC_SLANT: float = 0.2
const BACKGROUND_COLOR: Color = Color(0.07, 0.07, 0.09)
const BOX_COLOR: Color = Color(0.13, 0.13, 0.17)
const BOX_BORDER_COLOR: Color = Color(1.0, 0.78, 0.2)
const MUTED_COLOR: Color = Color(0.65, 0.65, 0.72)
const COMMANDER_WIDTH: float = 548
const COLUMN_GAP: int = 24
const CONTENT_WIDTH: float = COMMANDER_WIDTH * 2 + COLUMN_GAP
## La marge intérieure des encadrés, et l'espace entre le portrait et la prédiction.
const BOX_MARGIN: int = 14
const PORTRAIT_GAP: int = 20
const TITLE_FONT_SIZE: int = 26
const QUOTE_FONT_SIZE: int = 20
const HEADING_FONT_SIZE: int = 18
const SMALL_FONT_SIZE: int = 13
const LINE_NAMES: Dictionary[Board.Line, String] = {
	Board.Line.FRONT: "Ligne de front", Board.Line.BACK: "Ligne arrière",
}

var _setup: MatchSetup = null
var _scenario: ScenarioData = null
var _player_index: int = 0
var _title_label: Label
var _seed_label: Label
var _portrait: TextureRect
var _oracle_caption: Label
var _oracle_label: Label
var _objective_heading: Label
var _objective_label: Label
var _first_player_label: Label
var _own_commanders: HBoxContainer
var _opponent_heading: Label
var _opponent_commanders: HBoxContainer
var _swap_button: Button
var _launch_button: Button


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


## Présente ce match, du point de vue du joueur `player_index`, et s'affiche.
func show_setup(
	setup: MatchSetup, scenario: ScenarioData, terrain: TerrainData, player_index: int
) -> void:
	_setup = setup
	_scenario = scenario
	_player_index = player_index
	var title: String = scenario.display_name
	if terrain != null:
		title += " — " + terrain.display_name
	_title_label.text = title
	_seed_label.text = "Graine : %d" % setup.seed_value
	_show_oracle(scenario.sides[_opponent_index()])
	var own_side: ScenarioSide = scenario.sides[player_index]
	_objective_heading.text = "Votre condition de victoire : %s" % _objective_name(own_side, player_index)
	_objective_label.text = own_side.objective_description()
	_first_player_label.text = _first_player_text()
	_opponent_heading.text = "Commandants adverses : %s" % scenario.sides[_opponent_index()].people
	_show_commanders()
	visible = true
	# Le clavier ne doit pas presser, sous l'écran, un bouton du plateau cliqué avant lui (« Nouvelle
	# partie ») : Entrée lance le combat.
	_launch_button.grab_focus()


## Échange la position des deux commandants du joueur, avant le match.
func swap_commanders() -> void:
	_setup.swap_starting_commanders(_player_index)
	_show_commanders()


## Lance le combat, comme le bouton.
func launch() -> void:
	launch_requested.emit()


func has_launch_focus() -> bool:
	return _launch_button.has_focus()


func title_text() -> String:
	return _title_label.text


## Le texte de l'encadré de l'Oracle, guillemets compris.
func oracle_text() -> String:
	return _oracle_label.text


func is_oracle_text_italic() -> bool:
	return _oracle_label.has_theme_font_override("font")


func portrait() -> Texture2D:
	return _portrait.texture


func objective_heading() -> String:
	return _objective_heading.text


func objective_text() -> String:
	return _objective_label.text


func first_player_text() -> String:
	return _first_player_label.text


func opponent_heading() -> String:
	return _opponent_heading.text


## Les commandants du joueur, puis ceux de l'adversaire : voir _commander_texts.
func own_commander_texts() -> Array[String]:
	return _commander_texts(_own_commanders)


func opponent_commander_texts() -> Array[String]:
	return _commander_texts(_opponent_commanders)


# --- Contenu --------------------------------------------------------------------------------------


## Les textes de chaque commandant, celui de front puis celui d'arrière : sa ligne, son nom, l'effet
## de sa ligne, puis celui de l'autre ligne.
static func _commander_texts(row: HBoxContainer) -> Array[String]:
	var texts: Array[String] = []
	for box: Node in row.get_children():
		if box.is_queued_for_deletion():
			continue
		var lines: Array[String] = []
		for label: Label in box.find_children("*", "Label", true, false):
			lines.append(label.text)
		texts.append("\n".join(lines))
	return texts


func _opponent_index() -> int:
	return RulesConfig.PLAYER_COUNT - 1 - _player_index


## La prédiction de l'Oracle sur l'objectif adverse, entre guillemets et en italique. S'il n'en dit
## rien, l'objectif adverse en clair, comme dans un scénario facultatif (GDD, Le crapaud oracle).
func _show_oracle(opponent_side: ScenarioSide) -> void:
	var prediction: String = opponent_side.oracle_prediction()
	if prediction != "":
		_oracle_caption.text = ORACLE_CAPTION
		_oracle_label.text = OPEN_QUOTE + prediction + CLOSE_QUOTE
		_oracle_label.add_theme_font_override("font", _italic_font())
	else:
		_oracle_caption.text = OBJECTIVE_CAPTION
		_oracle_label.text = opponent_side.objective_description()
		_oracle_label.remove_theme_font_override("font")


static func _objective_name(side: ScenarioSide, owner_index: int) -> String:
	return ObjectiveFactory.create(side.objective, owner_index).display_name()


func _first_player_text() -> String:
	var first: int = _scenario.first_player_index()
	if first == _player_index:
		return "Vous jouez en premier."
	return "%s joue en premier." % _scenario.sides[first].people


func _show_commanders() -> void:
	_fill_commanders(_own_commanders, _player_index)
	_fill_commanders(_opponent_commanders, _opponent_index())


func _fill_commanders(row: HBoxContainer, player_index: int) -> void:
	for child: Node in row.get_children():
		child.queue_free()
	row.add_child(_commander_box(_setup.front_commanders[player_index], Board.Line.FRONT))
	row.add_child(_commander_box(_setup.back_commanders[player_index], Board.Line.BACK))


## Un commandant : sa ligne, son nom, l'effet de sa ligne, et en plus discret celui de l'autre ligne,
## puisqu'on peut les échanger pendant le match.
static func _commander_box(commander: CommanderData, line: Board.Line) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(COMMANDER_WIDTH, 0)
	box.add_theme_stylebox_override("panel", _box_style(MUTED_COLOR, 1))
	var lines := VBoxContainer.new()
	box.add_child(lines)
	var text_width: float = COMMANDER_WIDTH - 2 * BOX_MARGIN
	var other_line: Board.Line = Board.other_line(line)
	_add_label(lines, LINE_NAMES[line], SMALL_FONT_SIZE, MUTED_COLOR)
	_add_label(lines, commander.display_name, HEADING_FONT_SIZE)
	_add_label(lines, _effect_of(commander, line), 0, Color.WHITE, text_width)
	var other: String = "%s : %s" % [LINE_NAMES[other_line], _effect_of(commander, other_line)]
	_add_label(lines, other, SMALL_FONT_SIZE, MUTED_COLOR, text_width)
	return box


static func _effect_of(commander: CommanderData, line: Board.Line) -> String:
	return commander.front_effect_text if line == Board.Line.FRONT else commander.back_effect_text


static func _italic_font() -> FontVariation:
	var italic := FontVariation.new()
	italic.base_font = ThemeDB.fallback_font
	italic.variation_transform = Transform2D(Vector2(1.0, ITALIC_SLANT), Vector2(0.0, 1.0), Vector2.ZERO)
	return italic


# --- Mise en page ---------------------------------------------------------------------------------


func _build() -> void:
	var background := ColorRect.new()
	background.color = BACKGROUND_COLOR
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(CONTENT_WIDTH, 0)
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	_title_label = _add_label(column, "", TITLE_FONT_SIZE)
	_seed_label = _add_label(column, "", SMALL_FONT_SIZE, MUTED_COLOR)
	column.add_child(_build_oracle_box())
	_objective_heading = _add_label(column, "", HEADING_FONT_SIZE, BOX_BORDER_COLOR)
	_objective_label = _add_label(column, "", 0, Color.WHITE, CONTENT_WIDTH)
	_first_player_label = _add_label(column, "", HEADING_FONT_SIZE)
	_add_label(column, "Vos commandants", HEADING_FONT_SIZE, BOX_BORDER_COLOR)
	_own_commanders = _add_row(column, BoxContainer.ALIGNMENT_BEGIN)
	_swap_button = Button.new()
	_swap_button.text = "Échanger leurs positions"
	_swap_button.pressed.connect(swap_commanders)
	_add_row(column, BoxContainer.ALIGNMENT_END).add_child(_swap_button)
	_opponent_heading = _add_label(column, "", HEADING_FONT_SIZE, BOX_BORDER_COLOR)
	_opponent_commanders = _add_row(column, BoxContainer.ALIGNMENT_BEGIN)
	_launch_button = Button.new()
	_launch_button.text = "Lancer le combat"
	_launch_button.custom_minimum_size = Vector2(260, 48)
	_launch_button.add_theme_font_size_override("font_size", HEADING_FONT_SIZE)
	_launch_button.pressed.connect(launch)
	_add_row(column, BoxContainer.ALIGNMENT_END).add_child(_launch_button)


static func _add_row(parent: Control, alignment: BoxContainer.AlignmentMode) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = alignment
	row.add_theme_constant_override("separation", COLUMN_GAP)
	parent.add_child(row)
	return row


## L'encadré de l'Oracle : son portrait, et sa prédiction.
func _build_oracle_box() -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box_style(BOX_BORDER_COLOR, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", PORTRAIT_GAP)
	box.add_child(row)
	_portrait = TextureRect.new()
	_portrait.texture = load(ORACLE_PORTRAIT_PATH) as Texture2D
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _portrait.texture != null:
		_portrait.custom_minimum_size = _portrait.texture.get_size() * PORTRAIT_SCALE
	row.add_child(_portrait)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_oracle_caption = _add_label(words, "", SMALL_FONT_SIZE, MUTED_COLOR)
	var quote_width: float = CONTENT_WIDTH - _portrait.custom_minimum_size.x - 2 * BOX_MARGIN - PORTRAIT_GAP
	_oracle_label = _add_label(words, "", QUOTE_FONT_SIZE, Color.WHITE, quote_width)
	return box


static func _box_style(border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BOX_COLOR
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(BOX_MARGIN)
	return style


## Un texte ; `font_size` 0 garde la taille du thème, `width` > 0 le coupe à cette largeur.
static func _add_label(
	parent: Control, text: String, font_size: int, color: Color = Color.WHITE, width: float = 0
) -> Label:
	var label := Label.new()
	label.text = text
	if font_size > 0:
		label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if width > 0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(width, 0)
	parent.add_child(label)
	return label
