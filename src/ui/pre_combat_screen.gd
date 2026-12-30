class_name PreCombatScreen
extends Control
## L'écran d'avant-combat (GDD, Début et fin de partie) : avant le match, il présente au joueur ce que
## lui annonce l'Oracle de l'objectif adverse, sa propre condition de victoire, qui joue en premier,
## ses commandants (qu'il peut échanger) et ceux de l'adversaire, puis un bouton pour lancer le combat.
##
## Une escarmouche (T44) : l'Oracle prédit l'objectif des bandits, comme pour le match du POC ;
## les bandits n'ont « Aucun commandant. » ; en embuscade, le bouton d'échange laisse la place à une phrase
## qui dit que les commandants gardent leur position.
##
## Tout vient des données du scénario (data/scenarios.csv, data/commanders.csv) : l'écran ne contient
## aucun texte de règle. L'échange des commandants passe par MatchSetup, avant que le match existe.

## Le joueur a fini de se préparer : le match se lance avec la configuration choisie.
signal launch_requested
## T50 : le joueur veut changer ce que portent ses héros : l'écran d'équipement (MatchScreen l'ouvre).
signal equipment_requested

## Le Crapaud Oracle : son portrait, 64×64, est rangé avec ceux des commandants
## (data/images/portraits/crapaud_oracle.png, T37) et affiché à sa taille native.
const ORACLE_ID: String = "crapaud_oracle"
const ORACLE_CAPTION: String = "L'Oracle a parlé :"
const OBJECTIVE_CAPTION: String = "L'objectif adverse : %s"
## T44 : un camp sans commandants (les bandits d'une escarmouche).
const NO_COMMANDER_TEXT: String = "Aucun commandant."
## T44 : le joueur a des commandants, mais le scénario interdit de les échanger avant le combat (une
## embuscade) : cette phrase prend la place du bouton.
const NO_SWAP_TEXT: String = "Pas d'échange avant ce combat : vos commandants gardent leur position."
## T50 : le bouton de l'écran d'équipement, proposé quand le joueur a des héros qui en portent et que le
## scénario laisse en changer. Sinon (une embuscade), la raison que donne le moteur prend sa place.
const EQUIPMENT_TEXT: String = "Équipement"
## T50 : l'effet d'une ligne d'un héros, précédé de ce qu'il y porte : « Ligne de front, Épée de bois : … ».
const WORN_LINE_TEXT: String = "%s, %s : %s"
## T50 : la maîtrise active d'un héros, à droite de son nom.
const MASTERY_TEXT: String = "Maîtrise : %s"
const OPEN_QUOTE: String = "« "
const CLOSE_QUOTE: String = " »"
## L'écran de 640×360 : deux colonnes de 308 px, à 8 px des bords et l'une de l'autre.
const MARGIN: int = 8
const COLUMN_WIDTH: int = 308
const GAP: int = 8
## Le titre, en Jacquard 12 à sa taille native, sur la première ligne de l'écran.
const TITLE_TOP: int = 3
const TITLE_HEIGHT: int = 24
## La marge intérieure des encadrés, et l'espace entre le portrait et son texte.
const BOX_MARGIN: int = 4
const PORTRAIT_GAP: int = 6
const SWAP_BUTTON_SIZE: Vector2i = Vector2i(144, 22)
const EQUIPMENT_BUTTON_SIZE: Vector2i = Vector2i(96, 22)
const LAUNCH_BUTTON_SIZE: Vector2i = Vector2i(132, 22)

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
var _own_commanders: VBoxContainer
var _opponent_heading: Label
var _opponent_commanders: VBoxContainer
var _backdrop: TextureRect
var _swap_button: Button
var _no_swap_label: Label
var _equipment_button: Button
var _no_equipment_label: Label
## Les deux phrases ci-dessus, l'une sous l'autre, et la rangée des boutons « Échanger » et « Équipement » :
## cachées quand elles sont vides, pour ne pas pousser le bas de l'écran.
var _refusal_texts: VBoxContainer
var _choice_buttons: HBoxContainer
var _launch_button: Button


func _init() -> void:
	theme = PixelTheme.theme()
	position = Vector2.ZERO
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
	_backdrop.texture = ImageLibrary.backdrop(terrain.id if terrain != null else scenario.terrain_id)
	_show_oracle(scenario.sides[_opponent_index()])
	var own_side: ScenarioSide = scenario.sides[player_index]
	_objective_heading.text = "Votre condition de victoire : %s" % _objective_name(own_side, player_index)
	_objective_label.text = own_side.objective_description()
	_first_player_label.text = _first_player_text()
	_opponent_heading.text = "Commandants adverses : %s" % scenario.sides[_opponent_index()].people
	_show_commanders()
	_swap_button.visible = setup.can_swap_starting_commanders(player_index)
	_no_swap_label.visible = setup.has_commanders(player_index) and not _swap_button.visible
	_show_equipment_choice()
	visible = true
	# Le clavier ne doit pas presser, sous l'écran, un bouton du plateau cliqué avant lui (« Nouvelle
	# partie ») : Entrée lance le combat.
	_launch_button.grab_focus()


## Échange la position des deux commandants du joueur, avant le match, si le scénario le permet
## (MatchSetup.can_swap_starting_commanders) : sinon le bouton est caché, et rien ne change.
func swap_commanders() -> void:
	if _setup.swap_starting_commanders(_player_index):
		_show_commanders()


## Lance le combat, comme le bouton.
func launch() -> void:
	launch_requested.emit()


## T50 : ouvre l'écran d'équipement, comme le bouton ; rien s'il n'est pas proposé.
func request_equipment() -> void:
	if _equipment_button.visible:
		equipment_requested.emit()


## T50 : le bouton « Équipement » est proposé : le joueur a des héros qui portent des équipements, et le
## scénario laisse en changer.
func is_equipment_offered() -> bool:
	return _equipment_button.visible


func equipment_button() -> Button:
	return _equipment_button


## T50 : la raison, donnée par le moteur, pour laquelle l'équipement ne se change pas avant ce combat
## (une embuscade) ; vide si elle n'est pas montrée.
func no_equipment_text() -> String:
	return _no_equipment_label.text if _no_equipment_label.visible else ""


## T50 : les héros du joueur qui portent des équipements.
func own_equipment_bearers() -> Array[CommanderData]:
	var bearers: Array[CommanderData] = []
	if not _setup.has_commanders(_player_index):
		return bearers
	for commander: CommanderData in [_setup.front_commanders[_player_index], _setup.back_commanders[_player_index]]:
		if commander.carries_equipment:
			bearers.append(commander)
	return bearers


## T50 : le bouton « Équipement » pour des héros dont on peut changer la tenue ; la raison du moteur à
## sa place quand il la refuse (MatchSetup.why_cannot_equip) ; rien pour des commandants aux effets
## fixes (le match du POC).
func _show_equipment_choice() -> void:
	var bearers: Array[CommanderData] = own_equipment_bearers()
	var can_change: bool = not bearers.is_empty() and _setup.can_change_equipment()
	_equipment_button.visible = can_change
	_no_equipment_label.visible = not bearers.is_empty() and not can_change
	_no_equipment_label.text = ""
	if _no_equipment_label.visible:
		_no_equipment_label.text = _setup.why_cannot_equip(bearers[0].id, Board.Line.FRONT, "")
	_refusal_texts.visible = _no_swap_label.visible or _no_equipment_label.visible
	_choice_buttons.visible = _swap_button.visible or _equipment_button.visible


## Le bouton d'échange des commandants est proposé : le joueur en a, et le scénario le permet.
func is_swap_offered() -> bool:
	return _swap_button.visible


## T44 : la phrase qui dit que l'échange est interdit avant ce combat, ou vide si elle n'est pas montrée.
func no_swap_text() -> String:
	return _no_swap_label.text if _no_swap_label.visible else ""


## T44 : « Aucun commandant. » dans la colonne du joueur, puis dans celle de l'adversaire ; vide pour un
## camp qui en a.
func no_commander_texts() -> Array[String]:
	var texts: Array[String] = []
	for column: VBoxContainer in [_own_commanders, _opponent_commanders]:
		var found: String = ""
		for child: Node in column.get_children():
			if child is Label and not child.is_queued_for_deletion():
				found = (child as Label).text
		texts.append(found)
	return texts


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


## Les couleurs des textes de chaque commandant, dans l'ordre de _commander_texts.
func own_commander_colors() -> Array[Array]:
	return _commander_colors(_own_commanders)


func opponent_commander_colors() -> Array[Array]:
	return _commander_colors(_opponent_commanders)


## Le haut des commandants du joueur, puis de ceux de l'adversaire, dans l'écran.
func commander_tops() -> Array[float]:
	return [_own_commanders.global_position.y, _opponent_commanders.global_position.y]


# --- Contenu --------------------------------------------------------------------------------------


## Les textes de chaque commandant, celui de front puis celui d'arrière : son nom, puis l'effet de la
## ligne de front et celui de la ligne arrière, chacun après le nom de sa ligne.
static func _commander_texts(row: Container) -> Array[String]:
	var texts: Array[String] = []
	for box: Node in row.get_children():
		if box.is_queued_for_deletion() or not box is PanelContainer:
			continue
		var lines: Array[String] = []
		for label: Label in box.find_children("*", "Label", true, false):
			lines.append(label.text)
		texts.append("\n".join(lines))
	return texts


static func _commander_colors(row: Container) -> Array[Array]:
	var colors: Array[Array] = []
	for box: Node in row.get_children():
		if box.is_queued_for_deletion() or not box is PanelContainer:
			continue
		var lines: Array[Color] = []
		for label: Label in box.find_children("*", "Label", true, false):
			lines.append(label.get_theme_color("font_color"))
		colors.append(lines)
	return colors


func _opponent_index() -> int:
	return RulesConfig.PLAYER_COUNT - 1 - _player_index


## La prédiction de l'Oracle sur l'objectif adverse, entre guillemets et en italique. S'il n'en dit
## rien, l'objectif adverse en clair, comme dans un scénario facultatif (GDD, Le crapaud oracle).
func _show_oracle(opponent_side: ScenarioSide) -> void:
	var prediction: String = opponent_side.oracle_prediction()
	if prediction != "":
		_oracle_caption.text = ORACLE_CAPTION
		_oracle_label.text = OPEN_QUOTE + prediction + CLOSE_QUOTE
		_oracle_label.add_theme_font_override("font", PixelTheme.italic_font())
	else:
		_oracle_caption.text = OBJECTIVE_CAPTION % _objective_name(opponent_side, _opponent_index())
		_oracle_label.text = opponent_side.objective_description()
		_oracle_label.remove_theme_font_override("font")


static func _objective_name(side: ScenarioSide, owner_index: int) -> String:
	return ObjectiveFactory.create(side.objective, owner_index).display_name()


func _first_player_text() -> String:
	var first: int = _scenario.first_player_index()
	if first == _player_index:
		return "Vous jouez en premier."
	var people: String = _scenario.sides[first].people
	if MatchLog.PLURAL_PEOPLES.has(people):
		return "Les %s jouent en premier." % people
	return "%s joue en premier." % people


func _show_commanders() -> void:
	_fill_commanders(_own_commanders, _player_index)
	_fill_commanders(_opponent_commanders, _opponent_index())


func _fill_commanders(column: VBoxContainer, player_index: int) -> void:
	for child: Node in column.get_children():
		column.remove_child(child)
		child.queue_free()
	# Un camp sans commandants (les bandits d'une escarmouche) : la colonne le dit (T44).
	if not _setup.has_commanders(player_index):
		_add_label(column, NO_COMMANDER_TEXT, PixelTheme.TEXT_MUTED)
		return
	column.add_child(_commander_box(_setup.front_commanders[player_index], Board.Line.FRONT, player_index))
	column.add_child(_commander_box(_setup.back_commanders[player_index], Board.Line.BACK, player_index))


## Un commandant : son portrait, son nom, puis ses deux effets, toujours la ligne de front avant la
## ligne arrière, chacun après le nom de sa ligne (on peut les échanger pendant le match) : celui de la
## ligne où il commence en blanc, l'autre en gris (T22, comme dans le panneau de droite). La ligne
## blanche dit où il se tient : l'encadré n'a plus de titre de ligne.
static func _commander_box(commander: CommanderData, line: Board.Line, player_index: int) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	box.add_theme_stylebox_override("panel", PixelTheme.text_panel_box(BOX_MARGIN))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", PORTRAIT_GAP)
	box.add_child(row)
	row.add_child(_portrait_rect(ImageLibrary.portrait(commander.id, ImageLibrary.people_of_player(player_index))))
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	row.add_child(lines)
	var text_width: int = COLUMN_WIDTH - 2 * BOX_MARGIN - ScreenLayout.PORTRAIT_SIZE.x - PORTRAIT_GAP
	_add_name_line(lines, commander)
	for effect_line: Board.Line in CardText.COMMANDER_LINES:
		var color: Color = CardText.commander_line_color(effect_line, line)
		_add_label(lines, _line_text(commander, effect_line), color, text_width)
	return box


## Le nom du commandant. T50 : à sa droite, la maîtrise active d'un héros, par son nom (son effet se lit
## sur l'écran d'équipement, et pendant le combat sur le commandant).
static func _add_name_line(lines: VBoxContainer, commander: CommanderData) -> void:
	if commander.mastery() == null:
		_add_label(lines, commander.display_name, PixelTheme.GOLD)
		return
	var heading := HBoxContainer.new()
	lines.add_child(heading)
	var name_label: Label = _add_label(heading, commander.display_name, PixelTheme.GOLD)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_label(heading, MASTERY_TEXT % commander.mastery().display_name, PixelTheme.TEXT_MUTED)


## L'effet d'une ligne d'un commandant, après le nom de sa ligne. T50 : un héros montre ce qu'il y porte,
## par son nom, puis l'effet de cet objet : son équipement, ou la technique qui a pris sa place. Un
## emplacement vide le dit par son effet (CommanderData.effect_text_on).
static func _line_text(commander: CommanderData, effect_line: Board.Line) -> String:
	var worn_name: String = ""
	var worn_effect: String = ""
	if commander.has_technique_on(effect_line):
		worn_name = commander.mastery().display_name
		worn_effect = commander.mastery().effect_text
	elif commander.equipment_on(effect_line) != null:
		worn_name = commander.equipment_on(effect_line).display_name
		worn_effect = commander.equipment_on(effect_line).effect_text
	if worn_name == "":
		return CardText.commander_line_text(commander, effect_line)
	return WORN_LINE_TEXT % [CardText.LINE_NAMES[effect_line], worn_name, worn_effect]


## Un portrait 64×64 à sa taille native.
static func _portrait_rect(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.custom_minimum_size = Vector2(ScreenLayout.PORTRAIT_SIZE)
	rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return rect


# --- Mise en page ---------------------------------------------------------------------------------


## Le décor du terrain, assombri ; le titre ; puis deux colonnes : à gauche l'Oracle, vos commandants
## et le bouton d'échange ; à droite votre condition de victoire, les commandants adverses et le bouton
## du combat.
func _build() -> void:
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	_backdrop = TextureRect.new()
	_backdrop.position = Vector2(ScreenLayout.BACKDROP_POSITION)
	_backdrop.size = Vector2(ScreenLayout.BACKDROP_SIZE)
	add_child(_backdrop)
	var dim := ColorRect.new()
	dim.color = PixelTheme.DIM
	dim.size = size
	add_child(dim)
	_title_label = _add_label(self, "", PixelTheme.GOLD)
	_title_label.add_theme_font_override("font", PixelTheme.title_font())
	_title_label.add_theme_font_size_override("font_size", PixelTheme.TITLE_FONT_SIZE)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.position = Vector2(MARGIN, TITLE_TOP)
	_title_label.size = Vector2(ScreenLayout.SCREEN_SIZE.x - 2 * MARGIN, TITLE_HEIGHT)
	_seed_label = _add_label(self, "", PixelTheme.TEXT_MUTED)
	_seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_seed_label.position = Vector2(MARGIN, TITLE_TOP + 6)
	_seed_label.size = Vector2(ScreenLayout.SCREEN_SIZE.x - 2 * MARGIN, PixelTheme.LINE_HEIGHT)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", GAP)
	columns.position = Vector2(MARGIN, TITLE_TOP + TITLE_HEIGHT + 4)
	add_child(columns)
	var left := _column(columns)
	var right := _column(columns)
	left.add_child(_build_oracle_box())
	right.add_child(_build_objective_box())
	_add_label(left, "Vos commandants", PixelTheme.GOLD)
	_own_commanders = _column(left)
	_swap_button = Button.new()
	_swap_button.text = "Échanger leurs positions"
	_swap_button.custom_minimum_size = Vector2(SWAP_BUTTON_SIZE)
	_swap_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_swap_button.pressed.connect(swap_commanders)
	_add_spacer(left)
	_refusal_texts = VBoxContainer.new()
	_refusal_texts.add_theme_constant_override("separation", 0)
	left.add_child(_refusal_texts)
	_no_swap_label = _add_label(_refusal_texts, NO_SWAP_TEXT, PixelTheme.TEXT_MUTED, COLUMN_WIDTH)
	_no_swap_label.visible = false
	_no_equipment_label = _add_label(_refusal_texts, "", PixelTheme.TEXT_MUTED, COLUMN_WIDTH)
	_no_equipment_label.visible = false
	# T50 : « Équipement » à côté du bouton d'échange, sur la même ligne.
	_choice_buttons = HBoxContainer.new()
	_choice_buttons.add_theme_constant_override("separation", GAP)
	left.add_child(_choice_buttons)
	_choice_buttons.add_child(_swap_button)
	_equipment_button = Button.new()
	_equipment_button.text = EQUIPMENT_TEXT
	_equipment_button.custom_minimum_size = Vector2(EQUIPMENT_BUTTON_SIZE)
	_equipment_button.pressed.connect(request_equipment)
	_equipment_button.visible = false
	_choice_buttons.add_child(_equipment_button)
	_opponent_heading = _add_label(right, "", PixelTheme.GOLD)
	_opponent_commanders = _column(right)
	_launch_button = Button.new()
	_launch_button.text = "Lancer le combat"
	_launch_button.custom_minimum_size = Vector2(LAUNCH_BUTTON_SIZE)
	_launch_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_launch_button.pressed.connect(launch)
	_add_spacer(right)
	right.add_child(_launch_button)


## Un espace qui prend la hauteur libre de la colonne : les deux boutons s'alignent en bas.
static func _add_spacer(column: VBoxContainer) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)


static func _column(parent: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	column.add_theme_constant_override("separation", BOX_MARGIN)
	parent.add_child(column)
	return column


## L'encadré de l'Oracle : son portrait, et sa prédiction.
func _build_oracle_box() -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", PixelTheme.window_box(ScreenLayout.WINDOW_FRAME_CORNER))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", PORTRAIT_GAP)
	box.add_child(row)
	var texture: Texture2D = ImageLibrary.portrait(ORACLE_ID, ImageLibrary.BATRACHIANS)
	_portrait = _portrait_rect(texture)
	row.add_child(_portrait)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_oracle_caption = _add_label(words, "", PixelTheme.TEXT_MUTED)
	var quote_width: int = (
		COLUMN_WIDTH - 2 * ScreenLayout.WINDOW_FRAME_CORNER - ScreenLayout.PORTRAIT_SIZE.x - PORTRAIT_GAP
	)
	_oracle_label = _add_label(words, "", PixelTheme.TEXT, quote_width)
	return box


## Votre condition de victoire, et qui joue en premier. L'encadré a au moins la hauteur de celui de
## l'Oracle (son portrait dans son cadre) : en dessous, les deux colonnes restent alignées.
func _build_objective_box() -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", PixelTheme.text_panel_box(BOX_MARGIN))
	box.custom_minimum_size = Vector2(0, ScreenLayout.PORTRAIT_SIZE.y + 2 * ScreenLayout.WINDOW_FRAME_CORNER)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	box.add_child(lines)
	var width: int = COLUMN_WIDTH - 2 * BOX_MARGIN
	_objective_heading = _add_label(lines, "", PixelTheme.GOLD, width)
	_objective_label = _add_label(lines, "", PixelTheme.TEXT, width)
	_first_player_label = _add_label(lines, "", PixelTheme.TEXT_MUTED, width)
	return box


## Un texte de cette couleur ; `width` > 0 le coupe à cette largeur.
static func _add_label(parent: Control, text: String, color: Color = PixelTheme.TEXT, width: int = 0) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	if width > 0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(width, 0)
	parent.add_child(label)
	return label
