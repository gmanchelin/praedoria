class_name DiscardPanel
extends ModalPanel
## La fenêtre de la défausse d'un joueur (gabarit fenetre_defausse) : ses cartes en mini-cartes, 8 par
## rangée, 3 rangées visibles ; au-delà, un ascenseur (et la molette) fait défiler les rangées. Une carte
## qu'une action désigne est en surbrillance, et se clique ; le survol l'envoie au panneau de droite. Au
## doigt (T30), la défausse défile quand il glisse sur ses cartes, en le suivant (_scroll_with_finger).

signal card_clicked(view: CardView)
signal card_hovered(view: CardView)
## Un doigt est resté posé sur une carte (T30) : l'écran la verrouille, la fenêtre reste ouverte.
signal card_long_pressed(view: CardView)

const CLOSE_TEXT: String = "Fermer"

var _glossary: CardGlossary
var _clip: Control
var _grid: Control
var _scrollbar: VScrollBar
## Au doigt (T30) : la fraction de pixel glissée qui n'a pas encore fait défiler la défausse.
var _drag_rest: float = 0.0
var _views: Array[CardView] = []


func _init(glossary: CardGlossary) -> void:
	super("Défausse")
	_glossary = glossary
	place_at(ScreenLayout.DISCARD_WINDOW)
	var area := Control.new()
	var cards_top: int = ScreenLayout.DISCARD_TITLE.end.y + SEPARATION
	area.custom_minimum_size = Vector2(
		ScreenLayout.DISCARD_TITLE.size.x, ScreenLayout.DISCARD_BUTTON.position.y - cards_top - SEPARATION
	)
	content.add_child(area)
	# Les vues (44×60) posent leurs cartes au gabarit : 2 px plus haut et à gauche.
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.position = Vector2(-ScreenLayout.CARD_IN_SLOT)
	_clip.size = Vector2(
		ScreenLayout.DISCARD_COLUMNS * ScreenLayout.HAND_STEP, ScreenLayout.DISCARD_VISIBLE_ROWS * ScreenLayout.SLOT_SIZE.y
	)
	_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	_clip.gui_input.connect(_on_clip_input)
	area.add_child(_clip)
	_grid = Control.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_grid)
	_scrollbar = VScrollBar.new()
	_scrollbar.position = Vector2(ScreenLayout.DISCARD_SCROLLBAR.position - ScreenLayout.DISCARD_FIRST_CARD)
	_scrollbar.size = Vector2(ScreenLayout.DISCARD_SCROLLBAR.size)
	_scrollbar.step = 1.0
	_scrollbar.value_changed.connect(func(value: float) -> void: _grid.position.y = -roundf(value))
	area.add_child(_scrollbar)
	add_buttons([CLOSE_TEXT])[0].pressed.connect(close)


## Ouvre la fenêtre sur la défausse de ce joueur ; `highlight_of` donne la surbrillance de chaque clé.
func show_discard(game: Match, player: PlayerState, player_name: String, highlight_of: Callable) -> void:
	set_title("Défausse de %s (%s)" % [player_name, CardText.count_text(player.discard.size())])
	for view: CardView in _views:
		view.queue_free()
	_views.clear()
	# La carte du dessus en premier, comme sur la pile.
	var cards: Array[CardInstance] = player.discard.duplicate()
	cards.reverse()
	for index: int in cards.size():
		var view := CardView.new(_glossary)
		view.show_slot = false
		view.show_card(game, cards[index], player.index, false)
		view.key = ActionKeys.card(cards[index])
		view.set_highlight(highlight_of.call(view.key))
		view.position = Vector2(
			(index % ScreenLayout.DISCARD_COLUMNS) * ScreenLayout.HAND_STEP,
			(index / ScreenLayout.DISCARD_COLUMNS) * ScreenLayout.SLOT_SIZE.y,
		)
		view.clicked.connect(card_clicked.emit)
		view.hovered.connect(card_hovered.emit)
		view.long_pressed.connect(card_long_pressed.emit)
		_grid.add_child(view)
		_views.append(view)
	var rows: int = ceili(cards.size() / float(ScreenLayout.DISCARD_COLUMNS))
	_scrollbar.max_value = rows * ScreenLayout.SLOT_SIZE.y
	_scrollbar.page = _clip.size.y
	_scrollbar.value = 0.0
	_scrollbar.visible = rows > ScreenLayout.DISCARD_VISIBLE_ROWS
	_grid.position.y = 0.0
	open()


func card_views() -> Array[CardView]:
	return _views.duplicate()


## La molette fait défiler la défausse d'une rangée ; le doigt qui glisse (T30), au pixel entier près, comme
## la poignée de l'ascenseur.
func _on_clip_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_drag_rest = 0.0
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null:
		_scroll_with_finger(drag)
		return
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	if wheel == null or not wheel.pressed:
		return
	if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
		_scrollbar.value -= ScreenLayout.SLOT_SIZE.y
		_clip.accept_event()
	elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_scrollbar.value += ScreenLayout.SLOT_SIZE.y
		_clip.accept_event()


## Les cartes suivent le doigt, par pixels entiers ; ce qui reste d'un pixel attend le glisser suivant.
func _scroll_with_finger(drag: InputEventScreenDrag) -> void:
	_drag_rest -= drag.relative.y
	var pixels: float = roundf(_drag_rest)
	_drag_rest -= pixels
	_scrollbar.value += pixels
	_clip.accept_event()
