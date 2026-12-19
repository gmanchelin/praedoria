class_name SidePanel
extends VBoxContainer
## Le panneau de droite : le scénario et la graine, avec le bouton « Nouvelle partie », la zone de
## résolution, la liste des choix et le journal du match.
##
## Il affiche ce que lui donne l'écran. Ses boutons remontent à l'écran : une nouvelle partie
## (new_match_requested), une action choisie dans la liste (action_chosen).

## « Nouvelle partie » est cliqué.
signal new_match_requested
## Une action de la liste des choix est cliquée.
signal action_chosen(action: MatchAction)

var _glossary: CardGlossary
var _header_label: Label
var _resolution_row: HBoxContainer
## Les cartes affichées dans la zone de résolution.
var _resolution_views: Array[CardView] = []
var _choices_hint: Label
var _choices_box: VBoxContainer
var _log_text: RichTextLabel


## `glossary` donne le texte des infobulles des cartes.
func _init(glossary: CardGlossary) -> void:
	_glossary = glossary
	custom_minimum_size = Vector2(MatchScreen.RIGHT_PANEL_WIDTH, 0)
	add_theme_constant_override("separation", 6)
	var header := HBoxContainer.new()
	add_child(header)
	_header_label = Label.new()
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_header_label)
	var new_match := Button.new()
	new_match.text = "Nouvelle partie"
	new_match.pressed.connect(new_match_requested.emit)
	header.add_child(new_match)
	_add_title("Zone de résolution")
	_resolution_row = HBoxContainer.new()
	_resolution_row.custom_minimum_size = Vector2(0, CardView.CARD_SIZE.y)
	add_child(_resolution_row)
	_add_title("Choix")
	_choices_hint = Label.new()
	_choices_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_choices_hint)
	var choices_scroll := ScrollContainer.new()
	choices_scroll.custom_minimum_size = Vector2(0, 280)
	choices_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(choices_scroll)
	_choices_box = VBoxContainer.new()
	_choices_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices_scroll.add_child(_choices_box)
	_add_title("Journal")
	_log_text = RichTextLabel.new()
	_log_text.scroll_following = true
	_log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_text.add_theme_font_size_override("normal_font_size", 13)
	add_child(_log_text)


## Le titre du match (scénario, terrain, graine…), ou vide.
func show_header(text: String) -> void:
	_header_label.text = text


## Les cartes de la zone de résolution, telles que le moteur les donne.
func show_resolution_zone(game: Match) -> void:
	_resolution_views.clear()
	for child: Node in _resolution_row.get_children():
		child.queue_free()
	for card: CardInstance in game.state.resolution_zone:
		var view := CardView.new(_glossary)
		view.show_card(game, card, -1, false)
		_resolution_row.add_child(view)
		_resolution_views.append(view)


func resolution_views() -> Array[CardView]:
	return _resolution_views.duplicate()


## La liste des choix : la consigne `hint`, puis un bouton par action.
func show_choices(hint: String, actions: Array[MatchAction], game: Match) -> void:
	clear_choices()
	_choices_hint.text = hint
	for action: MatchAction in actions:
		var button := Button.new()
		button.text = ActionLabels.of(action, game)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(action_chosen.emit.bind(action))
		_choices_box.add_child(button)


## La liste des choix n'a plus aucun bouton ; la consigne reste.
func clear_choices() -> void:
	for child: Node in _choices_box.get_children():
		child.queue_free()


func add_log_line(text: String) -> void:
	_log_text.add_text(text + "\n")


func clear_log() -> void:
	_log_text.clear()


## Le journal du match, tel qu'il est affiché.
func log_text() -> String:
	return _log_text.get_parsed_text()


func _add_title(text: String) -> void:
	var title := Label.new()
	title.text = text
	title.add_theme_font_size_override("font_size", MatchScreen.TITLE_FONT_SIZE)
	title.add_theme_color_override("font_color", CardView.BORDER_COLORS[CardView.Highlight.CLICKABLE])
	add_child(title)
