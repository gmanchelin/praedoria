class_name DeckOrderPanel
extends ModalPanel
## La fenêtre où le joueur remet sur son deck, dans l'ordre de son choix, les cartes qu'il regarde
## (Bubos, Grand-Duc Stratège). Il clique les cartes dans l'ordre : chacune prend son numéro, 1 sur le
## dessus du deck, la prochaine piochée. Recliquer une carte la retire, et les suivantes remontent d'un
## numéro. « Confirmer » s'active quand toutes sont numérotées. Au doigt (T30), un appui long sur une
## carte la montre dans le panneau de droite sans la numéroter.
##
## La fenêtre suit le gabarit (fenetre_grand_duc) : les cartes en grand format, côte à côte, sous le
## titre. Elle ne connaît aucune règle : elle émet l'ordre choisi, et l'écran joue l'action du moteur
## qui remet les cartes dans cet ordre.

signal confirmed(order: Array[CardInstance])
## Une carte de la fenêtre est survolée : le panneau de droite donne son texte.
signal card_hovered(view: BigCardView)
## Une carte de la fenêtre est cliquée (après avoir pris ou perdu son numéro) : l'écran la montre dans le
## panneau de droite, sans la verrouiller (T38 : numéroter est un choix).
signal card_clicked(view: BigCardView)
## Un doigt est resté posé sur une carte (T30) : l'écran la verrouille, sans la numéroter.
signal card_long_pressed(view: BigCardView)

const TITLE: String = "Cliquez les cartes dans l'ordre de pioche : la 1 va sur le dessus."
const CONFIRM_TEXT: String = "Confirmer"

var _glossary: CardGlossary
var _cards: Array[CardInstance] = []
## Les cartes numérotées, dans l'ordre : la première a le numéro 1.
var _selected: Array[CardInstance] = []
var _views: Array[BigCardView] = []
var _row: Control
var _confirm_button: Button


func _init(glossary: CardGlossary) -> void:
	super(TITLE)
	_glossary = glossary
	place_at(ScreenLayout.DECK_ORDER_WINDOW)
	_row = Control.new()
	var title_bottom: int = ScreenLayout.DECK_ORDER_TITLE.end.y + SEPARATION
	_row.custom_minimum_size = Vector2(
		ScreenLayout.DECK_ORDER_TITLE.size.x, ScreenLayout.DECK_ORDER_BUTTON.position.y - title_bottom - SEPARATION
	)
	content.add_child(_row)
	_confirm_button = add_buttons([CONFIRM_TEXT])[0]
	_confirm_button.pressed.connect(confirm)


## Ouvre la fenêtre sur ces cartes, du joueur `owner_index`, aucune numérotée.
func show_cards(game: Match, cards: Array[CardInstance], owner_index: int) -> void:
	_cards = cards.duplicate()
	_selected.clear()
	for view: BigCardView in _views:
		view.queue_free()
	_views.clear()
	# Moins de trois cartes (un deck presque vide) : elles restent centrées.
	var width: int = _cards.size() * ScreenLayout.DECK_ORDER_STEP - (ScreenLayout.DECK_ORDER_STEP - ScreenLayout.BIG_CARD_SIZE.x)
	var left: int = (ScreenLayout.DECK_ORDER_TITLE.size.x - width) / 2
	for index: int in _cards.size():
		var view := BigCardView.new(_glossary)
		view.show_card(game, _cards[index], owner_index, false)
		view.position = Vector2(left + index * ScreenLayout.DECK_ORDER_STEP, 0)
		view.clicked.connect(_on_card_clicked)
		view.hovered.connect(card_hovered.emit)
		view.long_pressed.connect(card_long_pressed.emit)
		_row.add_child(view)
		_views.append(view)
	_update()
	open()


## Numérote cette carte à la suite, ou la retire si elle l'est déjà.
func toggle(card: CardInstance) -> void:
	if _selected.has(card):
		_selected.erase(card)
	elif _cards.has(card):
		_selected.append(card)
	_update()


## Le numéro de la carte, de 1 (dessus du deck) au nombre de cartes ; 0 si elle n'en a pas.
func number_of(card: CardInstance) -> int:
	return _selected.find(card) + 1


## Les cartes numérotées, la 1 en premier.
func order() -> Array[CardInstance]:
	return _selected.duplicate()


func is_complete() -> bool:
	return not _cards.is_empty() and _selected.size() == _cards.size()


func is_confirm_enabled() -> bool:
	return not _confirm_button.disabled


## Les cartes affichées, dans l'ordre où le moteur les a montrées.
func card_views() -> Array[BigCardView]:
	return _views.duplicate()


## Valide l'ordre choisi, si toutes les cartes sont numérotées.
func confirm() -> void:
	if is_complete():
		confirmed.emit(order())


func _on_card_clicked(view: BigCardView) -> void:
	toggle(view.card)
	card_clicked.emit(view)


func _update() -> void:
	for view: BigCardView in _views:
		var number: int = number_of(view.card)
		view.set_badge(str(number) if number > 0 else "")
		view.set_highlight(CardView.Highlight.SELECTED if number > 0 else CardView.Highlight.CLICKABLE)
	_confirm_button.disabled = not is_complete()
