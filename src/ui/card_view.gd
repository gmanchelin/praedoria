class_name CardView
extends PanelContainer
## Un rectangle de texte à l'écran : une carte, le dos d'une carte cachée, un emplacement vide, un
## commandant ou une pile (deck, défausse). Il affiche l'état que lui donne le moteur (stats du moment,
## statuts) et ne connaît aucune règle. Un clic émet sa clé (voir ActionKeys).
##
## Au survol, une infobulle explique le mot sous la souris : un trait donne son effet, une race ses
## traits, une allégeance son lore, le marqueur d'un statut son effet. Ailleurs, elle montre le texte
## entier de la carte.

signal clicked(view: CardView)

enum Highlight { NONE, CLICKABLE, SELECTED }

const CARD_SIZE: Vector2 = Vector2(172, 150)
## Le fond des cartes de chaque joueur, dans l'ordre des joueurs : Batraciens, puis Oiseaux.
const OWNER_COLORS: Array[Color] = [Color(0.11, 0.24, 0.15), Color(0.27, 0.18, 0.1)]
const NEUTRAL_COLOR: Color = Color(0.16, 0.16, 0.2)
const EMPTY_COLOR: Color = Color(0.09, 0.09, 0.11)
const BACK_COLOR: Color = Color(0.22, 0.15, 0.32)
const BORDER_COLORS: Dictionary[Highlight, Color] = {
	Highlight.NONE: Color(0.36, 0.36, 0.42),
	Highlight.CLICKABLE: Color(1.0, 0.78, 0.2),
	Highlight.SELECTED: Color(0.3, 0.9, 1.0),
}
const BORDER_WIDTHS: Dictionary[Highlight, int] = {
	Highlight.NONE: 1, Highlight.CLICKABLE: 3, Highlight.SELECTED: 4,
}
const TITLE_FONT_SIZE: int = 13
const TEXT_FONT_SIZE: int = 11
## La ligne du type, de la race et de l'allégeance est un peu plus petite, pour tenir en entier dans la
## carte : « Oiseau – Armée des prédateurs » n'y entrait pas en taille 11.
const KIND_FONT_SIZE: int = 10
## Sous le nom, la carte a la place de 7 lignes : le type, les stats, les traits et les statuts en
## prennent une chacun s'ils ne sont pas vides, l'effet prend le reste. Le texte entier est dans
## l'infobulle.
const TEXT_LINES: int = 7
## Une carte qu'on ne peut pas jouer maintenant est grisée.
const DIMMED: Color = Color(1, 1, 1, 0.45)
## Les marqueurs des statuts, à côté du nom : un crâne pour le poison, une goutte de sang pour
## l'hémorragie (GDD, Anatomie des cartes).
const POISON_MARKER: String = "☠"
const HEMORRHAGE_MARKER: String = "🩸"

## La clé de l'élément (ActionKeys), vide s'il ne désigne rien.
var key: String = ""
## La carte affichée, s'il y en a une.
var card: CardInstance = null
var _glossary: CardGlossary
var _background: Color = NEUTRAL_COLOR
var _highlight: Highlight = Highlight.NONE
var _name_label: Label
var _markers_label: SpanLabel
var _cost_label: Label
var _kind_label: SpanLabel
var _stats_label: Label
var _traits_label: SpanLabel
var _effect_label: Label
var _status_label: Label
## Les statuts qu'affichent les marqueurs, en toutes lettres pour le texte entier de la carte.
var _marked_statuses: Array[String] = []


## `glossary` donne le texte des infobulles des traits, races, allégeances et statuts.
func _init(glossary: CardGlossary) -> void:
	_glossary = glossary
	custom_minimum_size = CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 1)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lines)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(header)
	_name_label = _label(header, TITLE_FONT_SIZE)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.clip_text = true
	_markers_label = _add_label(SpanLabel.new(), header, TITLE_FONT_SIZE) as SpanLabel
	_cost_label = _label(header, TITLE_FONT_SIZE)
	_kind_label = _add_label(SpanLabel.new(), lines, KIND_FONT_SIZE, Color(0.8, 0.8, 0.85)) as SpanLabel
	_kind_label.clip_text = true
	_stats_label = _label(lines, TEXT_FONT_SIZE)
	_traits_label = _add_label(SpanLabel.new(), lines, TEXT_FONT_SIZE, Color(1.0, 0.85, 0.55)) as SpanLabel
	_traits_label.clip_text = true
	_effect_label = _label(lines, TEXT_FONT_SIZE)
	_effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_effect_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_effect_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_status_label = _label(lines, TEXT_FONT_SIZE, Color(1.0, 0.55, 0.5))
	gui_input.connect(_on_gui_input)
	_apply_style()


## Une carte, face visible. En jeu, ses stats sont celles du moment (bonus compris) ; ailleurs, celles
## de la carte.
func show_card(game: Match, shown: CardInstance, owner_index: int, in_play: bool) -> void:
	card = shown
	var data: CardData = shown.data
	_background = OWNER_COLORS[owner_index] if owner_index >= 0 else NEUTRAL_COLOR
	_name_label.text = data.display_name
	_cost_label.text = "" if shown.is_token else str(data.cost)
	_fill_kind(shown)
	_stats_label.text = _stats_text(game, shown, in_play)
	_fill_traits(data.traits)
	_effect_label.text = data.effect_text
	_status_label.text = _status_text(shown) if in_play else ""
	_fill_markers(shown, in_play)
	tooltip_text = _full_text()
	_apply_style()


## Le dos d'une carte de la main adverse.
func show_back() -> void:
	_show_text(BACK_COLOR, "Carte cachée", "", "")


## Un emplacement libre du plateau.
func show_empty(place_name: String) -> void:
	_show_text(EMPTY_COLOR, "", place_name, "")


func show_commander(commander: Commander, line: Board.Line, owner_index: int) -> void:
	var effect: String = commander.data.front_effect_text
	if line == Board.Line.BACK:
		effect = commander.data.back_effect_text
	var kind: String = "Commandant, %s" % ActionLabels.line_name(line)
	_show_text(OWNER_COLORS[owner_index], commander.data.display_name, kind, effect)
	_status_label.text = "Engagé" if commander.tapped else ""
	tooltip_text = _full_text()
	_apply_style()


## Une pile : son nom, son nombre de cartes, et la carte du dessus si on la voit.
func show_pile(title: String, cards: Array[CardInstance], owner_index: int, top_visible: bool) -> void:
	var count: String = "%d carte%s" % [cards.size(), "s" if cards.size() > 1 else ""]
	var top: String = ""
	if top_visible and not cards.is_empty():
		top = "Dessus : %s" % cards[-1].data.display_name
	_show_text(OWNER_COLORS[owner_index].darkened(0.35), title, count, top)


func set_highlight(highlight: Highlight) -> void:
	_highlight = highlight
	_apply_style()


func set_dimmed(dimmed: bool) -> void:
	modulate = DIMMED if dimmed else Color.WHITE


## Les marqueurs de statut affichés à côté du nom, vide s'il n'y en a pas.
func markers() -> String:
	return _markers_label.text


## Godot demande l'infobulle du point survolé.
func _get_tooltip(at_position: Vector2) -> String:
	return tooltip_at(at_position)


## L'infobulle d'un point de la carte, dans son repère : celle du trait, de la race, de l'allégeance ou
## du statut sous ce point, sinon le texte entier de la carte.
func tooltip_at(point: Vector2) -> String:
	var global_point: Vector2 = get_global_transform() * point
	for line: SpanLabel in [_markers_label, _kind_label, _traits_label]:
		var line_tooltip: String = line.tooltip_at(line.get_global_transform().affine_inverse() * global_point)
		if line_tooltip != "":
			return line_tooltip
	return tooltip_text


func _show_text(background: Color, title: String, kind: String, effect: String) -> void:
	card = null
	_background = background
	_name_label.text = title
	_markers_label.clear_spans()
	_marked_statuses.clear()
	_cost_label.text = ""
	_kind_label.clear_spans()
	_kind_label.add_span(kind)
	_stats_label.text = ""
	_traits_label.clear_spans()
	_effect_label.text = effect
	_status_label.text = ""
	tooltip_text = _full_text()
	_apply_style()


## Le type de la carte, puis sa race et son allégeance, chacune avec son infobulle. Une créature
## n'affiche que « Race – Allégeance », comme dans le GDD : ses stats la distinguent déjà, et la ligne
## tient ainsi dans la carte.
func _fill_kind(shown: CardInstance) -> void:
	var data: CardData = shown.data
	_kind_label.clear_spans()
	var kind: String = ""
	if shown.is_token:
		kind = "Jeton"
	elif data.is_artifact():
		kind = ("Artéfact %s" % data.artifact_kind).strip_edges()
	elif data.is_spell():
		kind = "Sort rapide" if data.spell_speed == CardData.SpellSpeed.FAST else "Sort normal"
	elif data.race == "" and data.allegiance == "":
		kind = "Créature"
	_kind_label.add_span(kind)
	var separator: String = " · " if kind != "" else ""
	if data.race != "":
		_kind_label.add_span(separator)
		_kind_label.add_span(data.race, _glossary.race_tooltip(data.race))
		separator = " – "
	if data.allegiance != "":
		_kind_label.add_span(separator)
		_kind_label.add_span(data.allegiance, _glossary.allegiance_tooltip(data.allegiance))


## Les traits propres à la carte, chacun avec son infobulle (ceux de sa race sont dans celle de la race).
func _fill_traits(traits: Array[String]) -> void:
	_traits_label.clear_spans()
	for trait_name: String in traits:
		if _traits_label.text != "":
			_traits_label.add_span(", ")
		_traits_label.add_span(trait_name, _glossary.trait_tooltip(trait_name))


## Un marqueur par statut d'une créature en jeu, avec l'effet du statut en infobulle.
func _fill_markers(shown: CardInstance, in_play: bool) -> void:
	_markers_label.clear_spans()
	_marked_statuses.clear()
	if in_play and shown.poisoned:
		_add_marker(POISON_MARKER, CardIds.POISONED_STATUS)
	if in_play and shown.hemorrhaging:
		_add_marker(HEMORRHAGE_MARKER, CardIds.HEMORRHAGE_STATUS)


func _add_marker(marker: String, status: String) -> void:
	if _markers_label.text != "":
		_markers_label.add_span(" ")
	_markers_label.add_span(marker, _glossary.trait_tooltip(status))
	_marked_statuses.append(status)


func _stats_text(game: Match, shown: CardInstance, in_play: bool) -> String:
	var data: CardData = shown.data
	if data.is_spell():
		return ""
	var defense: int = game.defense_of(shown) if in_play else data.defense
	var hp: String = "%d/%d" % [game.remaining_hp_of(shown), game.max_hp_of(shown)] if in_play else str(data.hp)
	if data.is_artifact():
		return "DÉF %d · PV %s" % [defense, hp]
	var attack: int = game.attack_of(shown) if in_play else data.attack
	var attack_range: int = game.range_of(shown) if in_play else data.attack_range
	return "ATQ %d · DÉF %d · PV %s · Portée %d" % [attack, defense, hp, attack_range]


## Les statuts sans marqueur : le poison et l'hémorragie ont le leur, à côté du nom.
static func _status_text(shown: CardInstance) -> String:
	var statuses: Array[String] = []
	if shown.tapped:
		statuses.append("Engagée")
	if shown.stays_tapped:
		statuses.append("ne se dégage pas")
	return " · ".join(statuses)


## Le texte entier de la carte, avec ses statuts en toutes lettres.
func _full_text() -> String:
	var parts: Array[String] = []
	var title: String = _name_label.text
	if _cost_label.text != "":
		title += " (coût %s)" % _cost_label.text
	var statuses: Array[String] = []
	for status: String in [_status_label.text] + _marked_statuses:
		if status != "":
			statuses.append(status)
	var texts: Array[String] = [
		title, _kind_label.text, _stats_label.text, _traits_label.text, _effect_label.text, " · ".join(statuses)
	]
	for text: String in texts:
		if text != "":
			parts.append(text)
	return CardGlossary.wrap_text("\n".join(parts))


## Les lignes vides disparaissent, et l'effet prend la place qui reste.
func _fit_lines() -> void:
	_markers_label.visible = _markers_label.text != ""
	var used: int = 0
	for label: Label in [_kind_label, _stats_label, _traits_label, _status_label]:
		label.visible = label.text != ""
		used += 1 if label.visible else 0
	_effect_label.visible = _effect_label.text != ""
	_effect_label.max_lines_visible = TEXT_LINES - used


func _apply_style() -> void:
	_fit_lines()
	var style := StyleBoxFlat.new()
	style.bg_color = _background
	style.border_color = BORDER_COLORS[_highlight]
	style.set_border_width_all(BORDER_WIDTHS[_highlight])
	style.set_corner_radius_all(4)
	style.set_content_margin_all(5)
	add_theme_stylebox_override("panel", style)


func _on_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()


static func _label(parent: Control, font_size: int, color: Color = Color.WHITE) -> Label:
	return _add_label(Label.new(), parent, font_size, color)


static func _add_label(label: Label, parent: Control, font_size: int, color: Color = Color.WHITE) -> Label:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
