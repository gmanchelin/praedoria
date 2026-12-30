class_name EquipmentScreen
extends Control
## L'écran d'équipement (T50 ; GDD, L'équipement et les maîtrises) : le joueur prépare ses héros avant
## un combat. En haut, chaque héros : son portrait, ses deux emplacements (un par ligne) et sa maîtrise.
## Au milieu, tous les objets, chacun avec son effet en toutes lettres et, s'il est porté, par qui. En
## bas, l'effet de l'emplacement choisi.
##
## On équipe en deux clics : l'emplacement, puis l'objet. Un objet libre se pose (MatchSetup.equip) ; un
## objet porté ailleurs s'échange avec celui de l'emplacement (MatchSetup.swap_equipment) ; « Retirer »
## vide l'emplacement (MatchSetup.unequip). Pour la maîtrise : son emplacement, puis la maîtrise ; une
## technique se propose une fois par ligne, puisqu'elle en occupe une (MatchSetup.set_mastery).
##
## L'écran ne contient aucun texte de règle : les noms et les effets viennent de data/equipment.csv et de
## data/masteries.csv, et toute règle tient dans MatchSetup. Un refus affiche la raison que donne le
## moteur. Souris, doigt (le clic émulé suffit aux boutons) et clavier.
##
## Il travaille sur le MatchSetup qu'on lui donne : celui du combat présenté (l'avant-combat), ou une
## tenue hors combat (l'écran titre, voir HeroOutfit). Il ne garde rien lui-même.

## Le joueur a fini : « Retour », ou Échap.
signal closed

const TITLE: String = "Équipement"
const BACK_TEXT: String = "Retour"
const REMOVE_TEXT: String = "Retirer"
## Les consignes, sous les héros.
const PICK_SLOT_TEXT: String = "Choisissez un emplacement, puis ce que vous y posez."
const PICK_SLOT_FIRST_TEXT: String = "Choisissez d'abord un emplacement."
const PICK_ITEM_TEXT: String = "%s, %s : choisissez un objet."
const PICK_MASTERY_TEXT: String = "%s : choisissez une maîtrise."
## Ce que montre un emplacement : le nom de sa ligne (CardText.LINE_NAMES), puis celui de ce qu'il porte.
const SLOT_TEXT: String = "%s : %s"
const EMPTY_SLOT_NAME: String = "aucun"
const MASTERY_SLOT_NAME: String = "Maîtrise"
const NO_MASTERY_NAME: String = "aucune"
const NO_MASTERY_ROW_NAME: String = "Aucune maîtrise"
## La sorte d'une maîtrise, à droite de son nom.
const KIND_NAMES: Dictionary[MasteryData.Kind, String] = {
	MasteryData.Kind.IMPROVEMENT: "Amélioration", MasteryData.Kind.TECHNIQUE: "Technique",
}
## La note d'un objet porté : « Le guerrier, ligne de front ».
const WORN_BY_TEXT: String = "%s, %s"
## La note d'une technique, proposée une fois par ligne : « Technique, ligne de front ».
const TECHNIQUE_NOTE_TEXT: String = "%s, %s"
## L'en-tête de l'encadré du bas : « Le guerrier, ligne de front : Épée de bois ».
const DETAIL_HEADING_TEXT: String = "%s, %s : %s"
## Où commence un héros, à droite de son nom.
const STANDING_TEXT: String = "commence : %s"

## L'écran de 640×360 : deux colonnes de 308 px, à 8 px des bords et l'une de l'autre, comme
## l'avant-combat.
const MARGIN: int = 8
const COLUMN_WIDTH: int = 308
const GAP: int = 8
const TITLE_TOP: int = 3
const TITLE_HEIGHT: int = 24
const BOX_MARGIN: int = 4
const PORTRAIT_GAP: int = 6
## Les encadrés des héros, sous le titre.
const HEROES_TOP: int = 31
const SLOT_BUTTON_HEIGHT: int = 17
const SLOT_GAP: int = 1
## La consigne, ou la raison d'un refus.
const NOTICE_TOP: int = 106
## Les objets (ou les maîtrises), sur deux colonnes.
const CHOICES_TOP: int = 118
const CHOICE_GAP: int = 2
## L'encadré de l'emplacement choisi, et les boutons du bas.
const DETAIL_TOP: int = 283
const DETAIL_HEIGHT: int = 44
const BUTTONS_TOP: int = 332
const BUTTON_SIZE: Vector2i = Vector2i(132, 22)

var _setup: MatchSetup = null
var _player_index: int = 0
var _out_of_combat: bool = false
## L'emplacement choisi : son héros (null : aucun), et sa ligne, ou la maîtrise.
var _selected: CommanderData = null
var _selected_line: Board.Line = Board.Line.FRONT
var _selected_is_mastery: bool = false
## La raison du dernier refus du moteur ; vide après un choix accepté.
var _refusal: String = ""

var _backdrop: TextureRect
var _heroes_row: HBoxContainer
var _notice_label: Label
var _choices: Control
var _detail_heading: Label
var _detail_label: Label
var _remove_button: Button
var _back_button: Button
## Les boutons à l'écran, par clé : « héros/ligne » et « héros/maitrise » pour les emplacements, l'id de
## l'objet pour un objet, « maîtrise/ligne » pour une maîtrise.
var _slot_buttons: Dictionary[String, Button] = {}
var _choice_rows: Dictionary[String, ChoiceRow] = {}


func _init() -> void:
	theme = PixelTheme.theme()
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


## Ouvre l'écran sur les héros du joueur `player_index` de ce match (ceux de ses commandants qui portent
## des équipements), devant ce décor. `out_of_combat` : la tenue se règle hors combat (l'écran titre), où
## l'on change librement, même pour une embuscade (GDD, Quand changer) ; le moteur le sait par ce même mot.
func open(setup: MatchSetup, player_index: int, backdrop: Texture2D, out_of_combat: bool = false) -> void:
	_out_of_combat = out_of_combat
	_setup = setup
	_player_index = player_index
	_backdrop.texture = backdrop
	_selected = null
	_selected_is_mastery = false
	_refusal = ""
	visible = true
	_refresh()
	if is_inside_tree():
		_back_button.grab_focus()


## Referme l'écran, comme « Retour ».
func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


## Les héros montrés : les commandants du joueur qui portent des équipements, celui de la ligne de
## front d'abord.
func heroes() -> Array[CommanderData]:
	var shown: Array[CommanderData] = []
	if _setup == null or not _setup.has_commanders(_player_index):
		return shown
	for commander: CommanderData in [_setup.front_commanders[_player_index], _setup.back_commanders[_player_index]]:
		if commander.carries_equipment:
			shown.append(commander)
	return shown


# --- Les choix du joueur : les boutons appellent ces fonctions --------------------------------------


## Premier clic : cet emplacement d'équipement. Le même, une seconde fois, le lâche.
func select_slot(commander_id: String, line: Board.Line) -> void:
	var hero: CommanderData = _hero(commander_id)
	if hero == null:
		return
	var same: bool = _selected == hero and not _selected_is_mastery and _selected_line == line
	_selected = null if same else hero
	_selected_line = line
	_selected_is_mastery = false
	_refusal = ""
	_refresh()


## Premier clic : l'emplacement de la maîtrise de ce héros. Le même, une seconde fois, le lâche.
func select_mastery_slot(commander_id: String) -> void:
	var hero: CommanderData = _hero(commander_id)
	if hero == null:
		return
	var same: bool = _selected == hero and _selected_is_mastery
	_selected = null if same else hero
	_selected_is_mastery = true
	_refusal = ""
	_refresh()


## Second clic : cet objet va sur l'emplacement choisi. Libre, il s'y pose ; porté ailleurs, il
## s'échange avec ce que porte l'emplacement. Sans emplacement choisi, un objet porté montre le sien ;
## un objet libre rappelle la consigne.
func choose_equipment(equipment_id: String) -> void:
	var holder: EquipmentPlacement = _setup.equipment_holder(equipment_id)
	if _selected == null or _selected_is_mastery:
		if holder != null and _hero(holder.commander_id) != null:
			select_slot(holder.commander_id, holder.line)
		else:
			_refusal = PICK_SLOT_FIRST_TEXT
			_refresh()
		return
	if holder != null and holder.commander_id == _selected.id and holder.line == _selected_line:
		# L'objet est déjà là : rien à faire, l'emplacement se lâche.
		select_slot(_selected.id, _selected_line)
		return
	var result: ActionResult
	if holder != null:
		result = _setup.swap_equipment(
			_selected.id, _selected_line, holder.commander_id, holder.line, _out_of_combat
		)
	else:
		result = _setup.equip(_selected.id, _selected_line, equipment_id, _out_of_combat)
	_finish(result)


## Vide l'emplacement choisi (son objet redevient libre), ou retire la maîtrise.
func remove_selected() -> void:
	if _selected == null:
		return
	if _selected_is_mastery:
		if _setup.mastery_of(_selected.id) == "":
			# Rien à retirer : l'emplacement se lâche, sans message.
			select_mastery_slot(_selected.id)
			return
		_finish(_setup.clear_mastery(_selected.id, _out_of_combat))
	else:
		_finish(_setup.unequip(_selected.id, _selected_line, _out_of_combat))


## Second clic, l'emplacement de la maîtrise choisi : cette maîtrise devient celle du héros.
## `technique_line` : la ligne qu'occupe une technique.
func choose_mastery(mastery_id: String, technique_line: Board.Line = Board.Line.FRONT) -> void:
	if _selected == null or not _selected_is_mastery:
		_refusal = PICK_SLOT_FIRST_TEXT
		_refresh()
		return
	_finish(_setup.set_mastery(_selected.id, mastery_id, technique_line, _out_of_combat))


## Accepté : le choix est fait, l'emplacement se lâche. Refusé : il reste choisi, et la raison du moteur
## s'affiche.
func _finish(result: ActionResult) -> void:
	if result.ok:
		_selected = null
		_selected_is_mastery = false
		_refusal = ""
	else:
		_refusal = result.reason
	_refresh()


# --- Ce que l'écran montre (pour les tests et les captures) -----------------------------------------


## Le bouton de cet emplacement d'équipement ; null si ce héros n'est pas à l'écran.
func slot_button(commander_id: String, line: Board.Line) -> Button:
	return _slot_buttons.get(_slot_key(commander_id, line))


func mastery_slot_button(commander_id: String) -> Button:
	return _slot_buttons.get(_mastery_slot_key(commander_id))


## Le bouton de cet objet ; null quand l'écran montre les maîtrises.
func equipment_row(equipment_id: String) -> ChoiceRow:
	return _choice_rows.get(equipment_id)


## Le bouton de cette maîtrise (pour une technique, celui de cette ligne) ; null quand l'écran montre les
## objets.
func mastery_row(mastery_id: String, technique_line: Board.Line = Board.Line.FRONT) -> ChoiceRow:
	return _choice_rows.get(_mastery_key(mastery_id, technique_line))


## « Aucune maîtrise », parmi les maîtrises.
func no_mastery_row() -> ChoiceRow:
	return _choice_rows.get(_mastery_key("", Board.Line.FRONT))


## Les boutons des objets ou des maîtrises, dans l'ordre de l'écran.
func choice_rows() -> Array[ChoiceRow]:
	var rows: Array[ChoiceRow] = []
	for child: Node in _choices.get_children():
		if child is ChoiceRow and not child.is_queued_for_deletion():
			rows.append(child as ChoiceRow)
	return rows


func is_showing_masteries() -> bool:
	return _selected != null and _selected_is_mastery


## La consigne, ou la raison du dernier refus.
func notice_text() -> String:
	return _notice_label.text


func is_notice_a_refusal() -> bool:
	return _refusal != ""


## L'encadré du bas : l'en-tête de l'emplacement choisi et son effet ; vides sans emplacement choisi.
func detail_heading() -> String:
	return _detail_heading.text


func detail_text() -> String:
	return _detail_label.text


func remove_button() -> Button:
	return _remove_button


func back_button() -> Button:
	return _back_button


func has_selection() -> bool:
	return _selected != null


# --- Contenu ----------------------------------------------------------------------------------------


func _hero(commander_id: String) -> CommanderData:
	for hero: CommanderData in heroes():
		if hero.id == commander_id:
			return hero
	return null


## Remet l'écran à jour. Ses boutons sont refaits : le clavier revient sur celui qui le tenait (le même
## emplacement, le même objet), sinon sur l'emplacement choisi, sinon sur « Retour ».
func _refresh() -> void:
	var focused_key: String = _focused_key()
	var had_focus: bool = focused_key != "" or _remove_button.has_focus()
	_show_heroes()
	if is_showing_masteries():
		_show_masteries()
	else:
		_show_equipment()
	_show_notice()
	_show_detail()
	if had_focus and is_inside_tree():
		_restore_focus(focused_key)


## La clé du bouton d'emplacement ou de choix qui tient le clavier ; vide si ce n'est aucun d'eux.
func _focused_key() -> String:
	for key: String in _slot_buttons:
		if _slot_buttons[key].has_focus():
			return key
	for key: String in _choice_rows:
		if _choice_rows[key].has_focus():
			return key
	return ""


func _restore_focus(key: String) -> void:
	var target: Button = _slot_buttons.get(key)
	if target == null:
		target = _choice_rows.get(key)
	if target == null and _selected != null:
		var selected_key: String = (
			_mastery_slot_key(_selected.id) if _selected_is_mastery else _slot_key(_selected.id, _selected_line)
		)
		target = _slot_buttons.get(selected_key)
	if target == null:
		target = _back_button
	target.grab_focus()


func _show_notice() -> void:
	var text: String = PICK_SLOT_TEXT
	if _refusal != "":
		text = _refusal
	elif not _setup.can_change_equipment() and not _out_of_combat:
		# Le moteur dit pourquoi rien ne se change ici (une embuscade).
		var first: Array[CommanderData] = heroes()
		if not first.is_empty():
			text = _setup.why_cannot_equip(first[0].id, Board.Line.FRONT, "")
	elif _selected != null and _selected_is_mastery:
		text = PICK_MASTERY_TEXT % _selected.display_name
	elif _selected != null:
		text = PICK_ITEM_TEXT % [_selected.display_name, _line_name(_selected_line)]
	_notice_label.text = text
	_notice_label.add_theme_color_override("font_color", PixelTheme.NOTICE if _refusal != "" else PixelTheme.TEXT_MUTED)


## L'encadré du bas : ce que donne l'emplacement choisi, tel que le héros le portera au combat (l'effet
## de la ligne, maîtrise comprise), ou sa maîtrise.
func _show_detail() -> void:
	_detail_heading.text = ""
	_detail_label.text = ""
	_remove_button.visible = false
	if _selected == null:
		return
	if _selected_is_mastery:
		var mastery: MasteryData = _mastery(_setup.mastery_of(_selected.id))
		var mastery_name: String = mastery.display_name if mastery != null else NO_MASTERY_NAME
		_detail_heading.text = DETAIL_HEADING_TEXT % [_selected.display_name, MASTERY_SLOT_NAME.to_lower(), mastery_name]
		_detail_label.text = mastery.effect_text if mastery != null else ""
		_remove_button.visible = mastery != null
		return
	var item: EquipmentData = _selected.equipment_on(_selected_line)
	_detail_heading.text = DETAIL_HEADING_TEXT % [
		_selected.display_name, _line_name(_selected_line), _slot_content_name(_selected, _selected_line)
	]
	_detail_label.text = _selected.effect_text_on(_selected_line)
	_remove_button.visible = item != null


func _show_heroes() -> void:
	for child: Node in _heroes_row.get_children():
		_heroes_row.remove_child(child)
		child.queue_free()
	_slot_buttons.clear()
	for hero: CommanderData in heroes():
		_heroes_row.add_child(_hero_box(hero))


## Un héros : son portrait, son nom et la ligne où il commence, ses deux emplacements, sa maîtrise.
func _hero_box(hero: CommanderData) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	box.add_theme_stylebox_override("panel", PixelTheme.text_panel_box(BOX_MARGIN))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", PORTRAIT_GAP)
	box.add_child(row)
	var portrait := TextureRect.new()
	portrait.texture = ImageLibrary.portrait(hero.id, ImageLibrary.people_of_player(_player_index))
	portrait.custom_minimum_size = Vector2(ScreenLayout.PORTRAIT_SIZE)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(portrait)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", SLOT_GAP)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lines)
	var heading := HBoxContainer.new()
	lines.add_child(heading)
	var name_label := _label(hero.display_name, PixelTheme.GOLD)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(name_label)
	heading.add_child(_label(STANDING_TEXT % _line_name(_standing_line(hero)), PixelTheme.TEXT_MUTED))
	for line: Board.Line in CardText.COMMANDER_LINES:
		var text: String = SLOT_TEXT % [CardText.LINE_NAMES[line], _slot_content_name(hero, line)]
		var chosen: bool = _selected == hero and not _selected_is_mastery and _selected_line == line
		var button: Button = _slot_button(text, chosen, select_slot.bind(hero.id, line))
		_slot_buttons[_slot_key(hero.id, line)] = button
		lines.add_child(button)
	var mastery: MasteryData = _mastery(_setup.mastery_of(hero.id))
	var mastery_text: String = SLOT_TEXT % [MASTERY_SLOT_NAME, mastery.display_name if mastery != null else NO_MASTERY_NAME]
	var mastery_button: Button = _slot_button(
		mastery_text, _selected == hero and _selected_is_mastery, select_mastery_slot.bind(hero.id)
	)
	_slot_buttons[_mastery_slot_key(hero.id)] = mastery_button
	lines.add_child(mastery_button)
	return box


## Ce qu'un emplacement porte, par son nom : son équipement, la technique qui a pris sa place, ou rien.
func _slot_content_name(hero: CommanderData, line: Board.Line) -> String:
	var mastery: MasteryData = _mastery(_setup.mastery_of(hero.id))
	if hero.has_technique_on(line):
		return mastery.display_name
	var item: EquipmentData = hero.equipment_on(line)
	return item.display_name if item != null else EMPTY_SLOT_NAME


func _slot_button(text: String, chosen: bool, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.custom_minimum_size = Vector2(0, SLOT_BUTTON_HEIGHT)
	if chosen:
		for state: String in ["normal", "hover"]:
			button.add_theme_stylebox_override(state, PixelTheme.button_box("appuye"))
		for color: String in ["font_color", "font_hover_color", "font_focus_color"]:
			button.add_theme_color_override(color, PixelTheme.SELECTED)
	button.pressed.connect(action)
	return button


## La ligne où ce héros commence le combat.
func _standing_line(hero: CommanderData) -> Board.Line:
	return Board.Line.FRONT if _setup.front_commanders[_player_index] == hero else Board.Line.BACK


## Tous les objets, dans l'ordre des données, sur deux colonnes : son nom, qui le porte, son effet.
func _show_equipment() -> void:
	_clear_choices()
	var rows: Array[ChoiceRow] = []
	for item: EquipmentData in _setup.equipment:
		var row := ChoiceRow.new(COLUMN_WIDTH)
		row.show_content(item.display_name, _worn_by(item.id), item.effect_text)
		var holder: EquipmentPlacement = _setup.equipment_holder(item.id)
		row.set_marked(
			_selected != null and not _selected_is_mastery and holder != null
			and holder.commander_id == _selected.id and holder.line == _selected_line
		)
		row.pressed.connect(choose_equipment.bind(item.id))
		_choice_rows[item.id] = row
		rows.append(row)
	_lay_out_choices(rows)


## « Le guerrier, ligne de front » pour un objet porté ; vide pour un objet libre.
func _worn_by(equipment_id: String) -> String:
	var holder: EquipmentPlacement = _setup.equipment_holder(equipment_id)
	if holder == null:
		return ""
	var bearer: CommanderData = null
	for commander: CommanderData in _setup.equipment_bearers():
		if commander.id == holder.commander_id:
			bearer = commander
	return WORN_BY_TEXT % [bearer.display_name if bearer != null else holder.commander_id, _line_name(holder.line)]


## Les maîtrises, dans l'ordre des données : son nom, sa sorte, son effet. Une technique occupe une
## ligne : elle se propose une fois par ligne. Puis « Aucune maîtrise ».
func _show_masteries() -> void:
	_clear_choices()
	var rows: Array[ChoiceRow] = []
	var active: String = _setup.mastery_of(_selected.id)
	for mastery: MasteryData in _setup.masteries_for(_selected.id):
		var lines: Array[Board.Line] = [Board.Line.FRONT]
		if mastery.is_technique():
			lines = CardText.COMMANDER_LINES.duplicate()
		for line: Board.Line in lines:
			var row := ChoiceRow.new(COLUMN_WIDTH)
			var note: String = KIND_NAMES[mastery.kind]
			if mastery.is_technique():
				note = TECHNIQUE_NOTE_TEXT % [note, _line_name(line)]
			row.show_content(mastery.display_name, note, mastery.effect_text)
			row.set_marked(
				mastery.id == active and (not mastery.is_technique() or _selected.mastery_line == line)
			)
			row.pressed.connect(choose_mastery.bind(mastery.id, line))
			_choice_rows[_mastery_key(mastery.id, line)] = row
			rows.append(row)
	var none := ChoiceRow.new(COLUMN_WIDTH)
	none.show_content(NO_MASTERY_ROW_NAME, "", "")
	none.set_marked(active == "")
	none.pressed.connect(remove_selected)
	_choice_rows[_mastery_key("", Board.Line.FRONT)] = none
	rows.append(none)
	_lay_out_choices(rows)


func _mastery(mastery_id: String) -> MasteryData:
	for mastery: MasteryData in _setup.masteries:
		if mastery.id == mastery_id:
			return mastery
	return null


func _clear_choices() -> void:
	for child: Node in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	_choice_rows.clear()


## Pose les boutons sur deux colonnes, ligne par ligne (le premier à gauche, le deuxième à droite…) :
## chaque ligne a la hauteur du plus haut de ses deux boutons.
func _lay_out_choices(rows: Array[ChoiceRow]) -> void:
	var top: int = 0
	for index: int in range(0, rows.size(), 2):
		var height: int = int(rows[index].custom_minimum_size.y)
		if index + 1 < rows.size():
			height = maxi(height, int(rows[index + 1].custom_minimum_size.y))
		for column: int in 2:
			if index + column >= rows.size():
				break
			var row: ChoiceRow = rows[index + column]
			_choices.add_child(row)
			PixelTheme.place(row, Rect2i(column * (COLUMN_WIDTH + GAP), top, COLUMN_WIDTH, height))
		top += height + CHOICE_GAP


static func _line_name(line: Board.Line) -> String:
	return CardText.LINE_NAMES[line].to_lower()


static func _slot_key(commander_id: String, line: Board.Line) -> String:
	return "%s/%d" % [commander_id, line]


static func _mastery_slot_key(commander_id: String) -> String:
	return "%s/maitrise" % commander_id


static func _mastery_key(mastery_id: String, line: Board.Line) -> String:
	return "maitrise:%s/%d" % [mastery_id, line]


# --- Mise en page -----------------------------------------------------------------------------------


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## De l'arrière vers l'avant : le décor assombri, le titre, les héros, la consigne, les objets, l'encadré
## de l'emplacement choisi, puis « Retirer » et « Retour ».
func _build() -> void:
	_backdrop = TextureRect.new()
	_backdrop.position = Vector2(ScreenLayout.BACKDROP_POSITION)
	_backdrop.size = Vector2(ScreenLayout.BACKDROP_SIZE)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	var dim := ColorRect.new()
	dim.color = PixelTheme.DIM
	dim.size = size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var inner_width: int = ScreenLayout.SCREEN_SIZE.x - 2 * MARGIN
	var title := _label(TITLE, PixelTheme.GOLD)
	title.add_theme_font_override("font", PixelTheme.title_font())
	title.add_theme_font_size_override("font_size", PixelTheme.TITLE_FONT_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(MARGIN, TITLE_TOP)
	title.size = Vector2(inner_width, TITLE_HEIGHT)
	add_child(title)
	_heroes_row = HBoxContainer.new()
	_heroes_row.add_theme_constant_override("separation", GAP)
	_heroes_row.position = Vector2(MARGIN, HEROES_TOP)
	add_child(_heroes_row)
	_notice_label = _label("", PixelTheme.TEXT_MUTED)
	_notice_label.position = Vector2(MARGIN, NOTICE_TOP)
	_notice_label.size = Vector2(inner_width, PixelTheme.LINE_HEIGHT)
	_notice_label.clip_text = true
	add_child(_notice_label)
	_choices = Control.new()
	_choices.position = Vector2(MARGIN, CHOICES_TOP)
	_choices.size = Vector2(inner_width, DETAIL_TOP - CHOICES_TOP)
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_choices)
	var detail := PanelContainer.new()
	detail.add_theme_stylebox_override("panel", PixelTheme.text_panel_box(BOX_MARGIN))
	PixelTheme.place(detail, Rect2i(MARGIN, DETAIL_TOP, inner_width, DETAIL_HEIGHT))
	add_child(detail)
	var detail_lines := VBoxContainer.new()
	detail_lines.add_theme_constant_override("separation", 0)
	detail.add_child(detail_lines)
	_detail_heading = _label("", PixelTheme.GOLD)
	detail_lines.add_child(_detail_heading)
	_detail_label = _label("", PixelTheme.TEXT)
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_label.custom_minimum_size = Vector2(inner_width - 2 * BOX_MARGIN, 0)
	detail_lines.add_child(_detail_label)
	_remove_button = Button.new()
	_remove_button.text = REMOVE_TEXT
	_remove_button.pressed.connect(remove_selected)
	PixelTheme.place(_remove_button, Rect2i(Vector2i(MARGIN, BUTTONS_TOP), BUTTON_SIZE))
	add_child(_remove_button)
	_back_button = Button.new()
	_back_button.text = BACK_TEXT
	_back_button.pressed.connect(close)
	PixelTheme.place(
		_back_button, Rect2i(Vector2i(ScreenLayout.SCREEN_SIZE.x - MARGIN - BUTTON_SIZE.x, BUTTONS_TOP), BUTTON_SIZE)
	)
	add_child(_back_button)


static func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	return label
