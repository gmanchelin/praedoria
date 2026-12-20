class_name SidePanel
extends Control
## Le panneau de droite (gabarit) : en haut, la carte survolée en grand (120×168) ; dessous, son texte
## complet (effet, traits, statuts et leur glossaire) ; en bas, les actions à choisir et le journal du
## match.
##
## La boîte du texte et celle des actions se partagent la colonne (ScreenLayout.BOXES_COLUMN). Les
## actions à choisir passent d'abord : leur boîte prend la hauteur qu'il leur faut (avec deux lignes de
## journal), entre ScreenLayout.ACTIONS_BOX_MIN_HEIGHT et ce que laisse la boîte du texte à la hauteur
## du gabarit. Le texte prend le reste, et grandit s'il en a besoin, le journal rétrécissant d'autant.
## Plus long encore, il défile à la molette, un ascenseur et une flèche le signalent : aucun texte n'est
## coupé en silence.
##
## Dans le texte d'une carte, la race et l'allégeance de la ligne du type se survolent : une petite
## fenêtre montre les traits de la race ou le lore de l'allégeance (T22, GlossaryPopup).
##
## Il affiche ce que lui donne l'écran. Une action choisie dans la liste remonte à l'écran
## (action_chosen).

## Une action de la liste des choix est cliquée.
signal action_chosen(action: MatchAction)

## Avant tout survol, la boîte du texte dit à quoi elle sert.
const WELCOME_TEXT: String = "Survolez une carte pour la voir en grand et lire son texte."
## Les boutons des actions : leur marge, et l'espace entre deux.
const CHOICE_SEPARATION: int = 1
const CHOICE_TEXT_MARGIN: int = 8
## La place laissée à l'ascenseur de la liste, à droite des boutons.
const CHOICE_SCROLLBAR_ROOM: int = 4
## Le journal garde au moins deux lignes quand la liste des actions est longue.
const LOG_MIN_HEIGHT: int = 2 * PixelTheme.LINE_HEIGHT
const BOX_MARGIN: int = 3

var _glossary: CardGlossary
var _zoom: BigCardView
var _text_box: TextBox
var _glossary_popup: GlossaryPopup
var _actions_box: PanelContainer
var _choices_scroll: ScrollContainer
var _choices: VBoxContainer
var _log_gap: Control
var _log: RichTextLabel
var _choice_texts: Array[String] = []


func _init(glossary: CardGlossary) -> void:
	_glossary = glossary
	theme = PixelTheme.theme()
	position = Vector2(ScreenLayout.RIGHT_PANEL.position)
	size = Vector2(ScreenLayout.RIGHT_PANEL.size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Panel.new()
	frame.size = size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", PixelTheme.window_box())
	add_child(frame)
	_zoom = BigCardView.new(glossary)
	_zoom.position = _local(ScreenLayout.ZOOM_CARD.position)
	_zoom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zoom)
	_text_box = TextBox.new(BOX_MARGIN)
	_text_box.position = _local(ScreenLayout.CARD_TEXT_BOX.position)
	_text_box.size = Vector2(ScreenLayout.CARD_TEXT_BOX.size)
	add_child(_text_box)
	_actions_box = PanelContainer.new()
	_actions_box.add_theme_stylebox_override("panel", PixelTheme.text_panel_box(BOX_MARGIN))
	add_child(_actions_box)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", BOX_MARGIN)
	_actions_box.add_child(stack)
	_choices_scroll = ScrollContainer.new()
	_choices_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choices_scroll.visible = false
	stack.add_child(_choices_scroll)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", CHOICE_SEPARATION)
	_choices_scroll.add_child(_choices)
	# Le journal, en bas de la boîte, montre des lignes entières : la hauteur de trop le sépare des
	# actions.
	_log_gap = Control.new()
	_log_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_log_gap)
	_log = RichTextLabel.new()
	_log.scroll_following = true
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.add_theme_color_override("default_color", PixelTheme.TEXT_MUTED)
	_log.gui_input.connect(TextBox.scroll_on_wheel.bind(_log))
	stack.add_child(_log)
	_text_box.set_text(_muted(WELCOME_TEXT))
	_glossary_popup = GlossaryPopup.new()
	add_child(_glossary_popup)
	_text_box.links().hovered.connect(_on_link_hovered)
	_text_box.links().left.connect(_glossary_popup.close)
	_layout()


## Un nouveau match : plus de carte survolée, plus d'actions, un journal vide.
func reset() -> void:
	_zoom.clear()
	_text_box.set_text(_muted(WELCOME_TEXT))
	clear_choices()
	clear_log()


# --- La carte survolée --------------------------------------------------------------------------------


## Une carte en grand, et son texte (BBCode). `face`, s'il est donné : la face que montre l'écran
## (pendant les animations, celle d'un instant passé).
func show_card(
	game: Match, card: CardInstance, owner_index: int, in_play: bool, details: String, face: CardFace = null
) -> void:
	_zoom.show_card(game, card, owner_index, in_play, face)
	show_details(details)


## Un commandant en grand, et son texte. Ses deux effets viennent toujours dans le même ordre (T22) :
## quand celui de la ligne où il se tient, en blanc, vient en second et que la boîte ne montre pas tout,
## le texte s'ouvre défilé juste assez pour le montrer en entier.
func show_commander(commander: Commander, line: Board.Line, owner_index: int, details: String) -> void:
	_zoom.show_commander(commander, line, owner_index)
	var changed: bool = details != _text_box.bbcode()
	show_details(details)
	if changed:
		_text_box.scroll_into_view(CardText.commander_line_text(commander.data, line))


## Un texte sans carte à montrer en grand (une pile, les compteurs d'un joueur) : la place de la carte
## reste vide.
func show_text_only(details: String) -> void:
	_zoom.clear()
	show_details(details)


## Le texte de la boîte (BBCode) ; la boîte grandit s'il le faut.
func show_details(details: String) -> void:
	_text_box.set_text(details)
	_layout()


## Le texte de la boîte, tel que le lit le joueur.
func details_text() -> String:
	return _text_box.plain_text()


func zoom() -> BigCardView:
	return _zoom


func text_box() -> TextBox:
	return _text_box


## La petite fenêtre d'un nom survolé dans le texte.
func glossary_popup() -> GlossaryPopup:
	return _glossary_popup


## Fait défiler le texte (la molette au-dessus du plateau) : `steps` positif vers le bas.
func scroll_details(steps: int) -> void:
	_text_box.scroll_lines(steps * TextBox.SCROLL_LINES)


## La race ou l'allégeance survolée dans le texte : ses traits ou son lore, près de la souris.
func _on_link_hovered(link: String, shown_name: String, anchor: Rect2, mouse: Vector2) -> void:
	_glossary_popup.open(CardText.of_link(link, shown_name, _glossary), anchor, mouse)


# --- Actions et journal -------------------------------------------------------------------------------


## La liste des choix : un bouton par action, au-dessus du journal.
func show_choices(actions: Array[MatchAction], game: Match) -> void:
	var texts: Array[String] = []
	for action: MatchAction in actions:
		texts.append(ActionLabels.of(action, game))
	if texts == _choice_texts and _choices.get_child_count() == actions.size():
		# Les mêmes actions, mais de nouveaux objets : les boutons jouent les nouvelles.
		for index: int in actions.size():
			var button: Button = _choices.get_child(index) as Button
			for connection: Dictionary in button.pressed.get_connections():
				button.pressed.disconnect(connection["callable"])
			button.pressed.connect(action_chosen.emit.bind(actions[index]))
		return
	clear_choices()
	_choice_texts = texts
	var width: int = ScreenLayout.BOXES_COLUMN.size.x - 2 * BOX_MARGIN - CHOICE_SCROLLBAR_ROOM
	for index: int in actions.size():
		var button := Button.new()
		button.text = texts[index]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(width, _button_height(texts[index], width))
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(action_chosen.emit.bind(actions[index]))
		_choices.add_child(button)
	_layout()


## La liste des choix n'a plus aucun bouton.
func clear_choices() -> void:
	_choice_texts.clear()
	for child: Node in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	_layout()


## La boîte des actions et du journal, sous celle du texte.
func actions_box() -> Control:
	return _actions_box


## Le journal, en bas de la boîte des actions.
func log_view() -> RichTextLabel:
	return _log


func choice_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child: Node in _choices.get_children():
		buttons.append(child as Button)
	return buttons


func add_log_line(text: String) -> void:
	if _log.get_parsed_text() != "":
		_log.add_text("\n")
	_log.add_text(text)


func clear_log() -> void:
	_log.clear()


## Le journal du match, tel qu'il est affiché.
func log_text() -> String:
	return _log.get_parsed_text()


# --- Mise en page ---------------------------------------------------------------------------------------


## Les actions d'abord, avec deux lignes de journal ; le texte ensuite ; le journal prend le reste, en
## lignes entières.
func _layout() -> void:
	var column: Rect2i = ScreenLayout.BOXES_COLUMN
	var free_height: int = column.size.y - ScreenLayout.BOXES_GAP
	var choices_height: int = _choices_height()
	# Les marges de la boîte, l'espace au-dessus du journal, et deux lignes de journal.
	var actions_needed: int = 3 * BOX_MARGIN + LOG_MIN_HEIGHT
	if choices_height > 0:
		actions_needed += choices_height + BOX_MARGIN
	var actions_height: int = clampi(
		actions_needed, ScreenLayout.ACTIONS_BOX_MIN_HEIGHT, free_height - ScreenLayout.CARD_TEXT_BOX.size.y
	)
	var text_height: int = clampi(
		_text_box.needed_height(column.size.x), ScreenLayout.CARD_TEXT_BOX.size.y, free_height - actions_height
	)
	_text_box.size = Vector2(column.size.x, text_height)
	var actions_top: int = column.position.y + text_height + ScreenLayout.BOXES_GAP
	var inner_height: int = column.end.y - actions_top - 2 * BOX_MARGIN
	_choices_scroll.visible = choices_height > 0
	var log_height: int = inner_height - BOX_MARGIN
	if choices_height > 0:
		var shown: int = mini(choices_height, inner_height)
		if inner_height - shown - 2 * BOX_MARGIN < PixelTheme.LINE_HEIGHT:
			# Pas la place pour une ligne de journal : la liste prend toute la boîte, et défile.
			shown = inner_height
		_choices_scroll.custom_minimum_size = Vector2(0, shown)
		log_height = inner_height - shown - 2 * BOX_MARGIN
	_log.visible = log_height >= PixelTheme.LINE_HEIGHT
	_log_gap.visible = _log.visible
	_log.custom_minimum_size = Vector2(0, maxi(1, floori(float(log_height) / PixelTheme.LINE_HEIGHT)) * PixelTheme.LINE_HEIGHT)
	# La boîte se pose après son contenu : une boîte ne peut pas être plus petite que lui.
	_actions_box.position = _local(Vector2i(column.position.x, actions_top))
	_actions_box.size = Vector2(column.size.x, column.end.y - actions_top)


## La hauteur de la liste des actions, tous ses boutons visibles.
func _choices_height() -> int:
	var height: int = 0
	for child: Node in _choices.get_children():
		height += int((child as Control).custom_minimum_size.y) + CHOICE_SEPARATION
	return maxi(0, height - CHOICE_SEPARATION)


## La hauteur d'un bouton d'action : son texte coupé à sa largeur, et ses marges.
static func _button_height(text: String, width: int) -> int:
	var style: StyleBox = PixelTheme.button_box("normal")
	return PixelTheme.wrapped_height(text, width - CHOICE_TEXT_MARGIN) + int(style.get_minimum_size().y)


static func _muted(text: String) -> String:
	return "[color=#%s]%s[/color]" % [PixelTheme.TEXT_MUTED.to_html(false), text]


## Un point de l'écran, dans le repère du panneau.
static func _local(screen_position: Vector2i) -> Vector2:
	return Vector2(screen_position - ScreenLayout.RIGHT_PANEL.position)
