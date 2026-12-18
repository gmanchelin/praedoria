class_name CardView
extends PanelContainer
## Un rectangle de texte à l'écran : une carte, le dos d'une carte cachée, un emplacement vide, un
## commandant ou une pile (deck, défausse). Il affiche l'état que lui donne le moteur (stats du moment,
## statuts) et ne connaît aucune règle. Un clic émet sa clé (voir ActionKeys).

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
## Sous le nom, la carte a la place de 7 lignes : le type, les stats, les traits et les statuts en
## prennent une chacun s'ils ne sont pas vides, l'effet prend le reste. Le texte entier est dans
## l'infobulle.
const TEXT_LINES: int = 7
## Une carte qu'on ne peut pas jouer maintenant est grisée.
const DIMMED: Color = Color(1, 1, 1, 0.45)

## La clé de l'élément (ActionKeys), vide s'il ne désigne rien.
var key: String = ""
## La carte affichée, s'il y en a une.
var card: CardInstance = null
var _background: Color = NEUTRAL_COLOR
var _highlight: Highlight = Highlight.NONE
var _name_label: Label
var _cost_label: Label
var _kind_label: Label
var _stats_label: Label
var _traits_label: Label
var _effect_label: Label
var _status_label: Label


func _init() -> void:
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
	_cost_label = _label(header, TITLE_FONT_SIZE)
	_kind_label = _label(lines, TEXT_FONT_SIZE, Color(0.8, 0.8, 0.85))
	_kind_label.clip_text = true
	_stats_label = _label(lines, TEXT_FONT_SIZE)
	_traits_label = _label(lines, TEXT_FONT_SIZE, Color(1.0, 0.85, 0.55))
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
	_kind_label.text = _kind_text(shown)
	_stats_label.text = _stats_text(game, shown, in_play)
	_traits_label.text = ", ".join(data.traits)
	_effect_label.text = data.effect_text
	_status_label.text = _status_text(shown) if in_play else ""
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


func _show_text(background: Color, title: String, kind: String, effect: String) -> void:
	card = null
	_background = background
	_name_label.text = title
	_cost_label.text = ""
	_kind_label.text = kind
	_stats_label.text = ""
	_traits_label.text = ""
	_effect_label.text = effect
	_status_label.text = ""
	tooltip_text = _full_text()
	_apply_style()


func _kind_text(shown: CardInstance) -> String:
	var data: CardData = shown.data
	var kind: String = "Créature"
	if shown.is_token:
		kind = "Jeton"
	elif data.is_artifact():
		kind = ("Artéfact %s" % data.artifact_kind).strip_edges()
	elif data.is_spell():
		kind = "Sort rapide" if data.spell_speed == CardData.SpellSpeed.FAST else "Sort normal"
	var origins: Array[String] = []
	for origin: String in [data.race, data.allegiance]:
		if origin != "":
			origins.append(origin)
	if origins.is_empty():
		return kind
	return "%s · %s" % [kind, " – ".join(origins)]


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


static func _status_text(shown: CardInstance) -> String:
	var statuses: Array[String] = []
	if shown.tapped:
		statuses.append("Engagée")
	if shown.stays_tapped:
		statuses.append("ne se dégage pas")
	if shown.poisoned:
		statuses.append("Empoisonnée")
	if shown.hemorrhaging:
		statuses.append("Hémorragie")
	return " · ".join(statuses)


func _full_text() -> String:
	var parts: Array[String] = []
	var title: String = _name_label.text
	if _cost_label.text != "":
		title += " (coût %s)" % _cost_label.text
	var texts: Array[String] = [
		title, _kind_label.text, _stats_label.text, _traits_label.text, _effect_label.text, _status_label.text
	]
	for text: String in texts:
		if text != "":
			parts.append(text)
	return "\n".join(parts)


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
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
