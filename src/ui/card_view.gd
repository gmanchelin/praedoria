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
## Le numéro affiché devant le nom (l'ordre choisi des cartes remises sur le deck).
const BADGE_FONT_SIZE: int = 16
const TEXT_FONT_SIZE: int = 11
## La ligne du type, de la race et de l'allégeance, et celle des statuts, sont un peu plus petites pour
## tenir en entier dans la carte : en taille 11, « Oiseau – Armée des prédateurs » n'y entrait pas, ni
## « ☠ Engagée · ne se dégage pas ».
const SMALL_FONT_SIZE: int = 10
## Sous le nom, la carte a la place de 7 lignes : le type, les stats, les traits et les statuts en
## prennent une chacun s'ils ne sont pas vides, l'effet prend le reste. Le texte entier est dans
## l'infobulle.
const TEXT_LINES: int = 7
## Une carte qu'on ne peut pas jouer maintenant est grisée.
const DIMMED: Color = Color(1, 1, 1, 0.45)
## Les marqueurs des statuts, en tête de la ligne des statuts : un crâne pour le poison, une goutte de
## sang pour l'hémorragie (GDD, Anatomie des cartes).
const POISON_MARKER: String = "☠"
const HEMORRHAGE_MARKER: String = "🩸"

## La clé de l'élément (ActionKeys), vide s'il ne désigne rien.
var key: String = ""
## La carte affichée, s'il y en a une.
var card: CardInstance = null
var _glossary: CardGlossary
var _background: Color = NEUTRAL_COLOR
var _highlight: Highlight = Highlight.NONE
var _badge_label: Label
var _name_label: Label
var _cost_label: Label
var _kind_label: SpanLabel
var _stats_label: Label
var _traits_label: SpanLabel
var _effect_label: Label
var _status_label: SpanLabel
## Les marqueurs affichés, et tous les statuts en toutes lettres pour le texte entier de la carte.
var _markers: String = ""
var _status_words: Array[String] = []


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
	_badge_label = _label(header, BADGE_FONT_SIZE, BORDER_COLORS[Highlight.SELECTED])
	_badge_label.visible = false
	_name_label = _label(header, TITLE_FONT_SIZE)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.clip_text = true
	_cost_label = _label(header, TITLE_FONT_SIZE)
	_kind_label = _add_label(SpanLabel.new(), lines, SMALL_FONT_SIZE, Color(0.8, 0.8, 0.85)) as SpanLabel
	_kind_label.clip_text = true
	_stats_label = _label(lines, TEXT_FONT_SIZE)
	_traits_label = _add_label(SpanLabel.new(), lines, TEXT_FONT_SIZE, Color(1.0, 0.85, 0.55)) as SpanLabel
	_traits_label.clip_text = true
	_effect_label = _label(lines, TEXT_FONT_SIZE)
	_effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_effect_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_effect_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_status_label = _add_label(SpanLabel.new(), lines, SMALL_FONT_SIZE, Color(1.0, 0.55, 0.5)) as SpanLabel
	_status_label.clip_text = true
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
	_fill_status(shown, in_play)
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
	_set_plain_status("Engagé" if commander.tapped else "")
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


## Un numéro devant le nom, ou rien si `text` est vide.
func set_badge(text: String) -> void:
	_badge_label.text = text
	_badge_label.visible = text != ""


func badge() -> String:
	return _badge_label.text


## Les marqueurs de statut affichés, vide s'il n'y en a pas.
func markers() -> String:
	return _markers


## Godot demande l'infobulle du point survolé.
func _get_tooltip(at_position: Vector2) -> String:
	return tooltip_at(at_position)


## L'infobulle d'un point de la carte, dans son repère : celle du trait, de la race, de l'allégeance ou
## du statut sous ce point, sinon le texte entier de la carte.
func tooltip_at(point: Vector2) -> String:
	var global_point: Vector2 = get_global_transform() * point
	for line: SpanLabel in [_kind_label, _traits_label, _status_label]:
		var line_tooltip: String = line.tooltip_at(line.get_global_transform().affine_inverse() * global_point)
		if line_tooltip != "":
			return line_tooltip
	return tooltip_text


func _show_text(background: Color, title: String, kind: String, effect: String) -> void:
	card = null
	_background = background
	_name_label.text = title
	_cost_label.text = ""
	_kind_label.clear_spans()
	_kind_label.add_span(kind)
	_stats_label.text = ""
	_traits_label.clear_spans()
	_effect_label.text = effect
	_set_plain_status("")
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


## Les statuts d'une créature en jeu : d'abord les marqueurs du poison et de l'hémorragie, avec l'effet
## du statut en infobulle, puis les autres en toutes lettres.
func _fill_status(shown: CardInstance, in_play: bool) -> void:
	_set_plain_status("")
	if not in_play:
		return
	var marked: Array[String] = []
	if shown.poisoned:
		_add_marker(POISON_MARKER, CardIds.POISONED_STATUS)
		marked.append("Empoisonnée")
	if shown.hemorrhaging:
		_add_marker(HEMORRHAGE_MARKER, CardIds.HEMORRHAGE_STATUS)
		marked.append("Hémorragie")
	if shown.tapped:
		_status_words.append("Engagée")
	if shown.stays_tapped:
		_status_words.append("ne se dégage pas")
	if not _status_words.is_empty():
		if _status_label.text != "":
			_status_label.add_span(" ")
		_status_label.add_span(" · ".join(_status_words))
	_status_words.append_array(marked)


func _add_marker(marker: String, status: String) -> void:
	if _status_label.text != "":
		_status_label.add_span(" ")
	_status_label.add_span(marker, _glossary.trait_tooltip(status))
	_markers = _status_label.text


## Une ligne de statut sans marqueur (« Engagé » pour un commandant), ou vide.
func _set_plain_status(status: String) -> void:
	_status_label.clear_spans()
	_status_label.add_span(status)
	_markers = ""
	_status_words.clear()
	if status != "":
		_status_words.append(status)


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


## Le texte entier de la carte, avec ses statuts en toutes lettres.
func _full_text() -> String:
	var parts: Array[String] = []
	var title: String = _name_label.text
	if _cost_label.text != "":
		title += " (coût %s)" % _cost_label.text
	var texts: Array[String] = [
		title, _kind_label.text, _stats_label.text, _traits_label.text, _effect_label.text, " · ".join(_status_words)
	]
	for text: String in texts:
		if text != "":
			parts.append(text)
	return CardGlossary.wrap_text("\n".join(parts))


## Les lignes vides disparaissent, et l'effet prend la place qui reste.
func _fit_lines() -> void:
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
