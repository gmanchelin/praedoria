class_name DeckOrderPanel
extends ModalPanel
## La fenêtre où le joueur remet sur son deck, dans l'ordre de son choix, les cartes qu'il regarde
## (Bubos, Grand-Duc Stratège). Il clique les cartes dans l'ordre : chacune prend son numéro, 1 sur le
## dessus du deck, la prochaine piochée. Recliquer une carte la retire, et les suivantes remontent d'un
## numéro. « Confirmer » s'active quand toutes sont numérotées. Au doigt (T30), un appui long sur une
## carte la montre dans le panneau de droite sans la numéroter.
##
## T44, le lettré (ligne de front) : il regarde la carte du dessus et peut la mettre sous son deck. La
## fenêtre le propose alors par deux boutons, sans rien à numéroter : « Laisser dessus » et « Mettre
## dessous ».
##
## La fenêtre suit le gabarit (fenetre_grand_duc) : les cartes en grand format, côte à côte, sous le
## titre. Elle ne connaît aucune règle : elle émet l'ordre choisi, et l'écran joue l'action du moteur
## qui remet les cartes dans cet ordre.

signal confirmed(order: Array[CardInstance])
## « Mettre dessous » : les cartes regardées vont sous le deck (T44).
signal put_under_requested
## Une carte de la fenêtre est survolée : le panneau de droite donne son texte.
signal card_hovered(view: BigCardView)
## Une carte de la fenêtre est cliquée (après avoir pris ou perdu son numéro) : l'écran la montre dans le
## panneau de droite, sans la verrouiller (T38 : numéroter est un choix).
signal card_clicked(view: BigCardView)
## Un doigt est resté posé sur une carte (T30) : l'écran la verrouille, sans la numéroter.
signal card_long_pressed(view: BigCardView)

const TITLE: String = "Cliquez les cartes dans l'ordre de pioche : la 1 va sur le dessus."
const CONFIRM_TEXT: String = "Confirmer"
## T44 : la carte regardée peut aussi aller sous le deck (le lettré).
const UNDER_TITLE: String = "La carte du dessus de votre deck : laissez-la, ou mettez-la dessous."
const KEEP_TEXT: String = "Laisser dessus"
const UNDER_TEXT: String = "Mettre dessous"
## T48, Œil vif : une seule des cartes regardées revient sur le dessus, l'autre va sous le deck.
const KEEP_ONE_TITLE: String = "Cliquez les cartes : la 1 reste sur le dessus, l'autre va sous le deck."

var _glossary: CardGlossary
var _cards: Array[CardInstance] = []
## Les cartes numérotées, dans l'ordre : la première a le numéro 1.
var _selected: Array[CardInstance] = []
var _views: Array[BigCardView] = []
var _row: Control
var _confirm_button: Button
var _under_button: Button
## Les cartes regardées peuvent aller sous le deck.
var _may_put_under: bool = false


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
	var buttons: Array[Button] = add_buttons([CONFIRM_TEXT, UNDER_TEXT])
	_confirm_button = buttons[0]
	_confirm_button.pressed.connect(confirm)
	_under_button = buttons[1]
	_under_button.pressed.connect(put_under_requested.emit)
	_under_button.visible = false


## Ouvre la fenêtre sur ces cartes, du joueur `owner_index`, aucune numérotée. `may_put_under` : elles
## peuvent aussi aller sous le deck (Match.can_put_under_deck) ; une carte seule n'a alors rien à
## numéroter, « Laisser dessus » la remet telle quelle. `keeps_one_on_top` : seule la carte numérotée 1
## revient sur le dessus, les autres vont dessous (Match.keeps_one_on_top) ; le titre le dit.
func show_cards(
	game: Match, cards: Array[CardInstance], owner_index: int, may_put_under: bool = false,
	keeps_one_on_top: bool = false
) -> void:
	_cards = cards.duplicate()
	_selected.clear()
	_may_put_under = may_put_under
	if may_put_under and _cards.size() == 1:
		_selected.append(_cards[0])
	if keeps_one_on_top and _cards.size() > 1:
		set_title(KEEP_ONE_TITLE)
	else:
		set_title(UNDER_TITLE if may_put_under else TITLE)
	_confirm_button.text = KEEP_TEXT if may_put_under else CONFIRM_TEXT
	_under_button.visible = may_put_under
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


## « Mettre dessous » est proposé (le lettré).
func is_put_under_offered() -> bool:
	return _under_button.visible


## Le bouton qui remet les cartes sur le deck, et celui qui les met dessous.
func confirm_button() -> Button:
	return _confirm_button


func put_under_button() -> Button:
	return _under_button


## Les cartes affichées, dans l'ordre où le moteur les a montrées.
func card_views() -> Array[BigCardView]:
	return _views.duplicate()


## Valide l'ordre choisi, si toutes les cartes sont numérotées.
func confirm() -> void:
	if is_complete():
		confirmed.emit(order())


func _on_card_clicked(view: BigCardView) -> void:
	# Une carte seule qui peut aller dessous n'a pas de numéro à prendre ni à perdre : ses boutons décident.
	if not (_may_put_under and _cards.size() == 1):
		toggle(view.card)
	card_clicked.emit(view)


func _update() -> void:
	for view: BigCardView in _views:
		var number: int = number_of(view.card)
		var single: bool = _may_put_under and _cards.size() == 1
		view.set_badge(str(number) if number > 0 and not single else "")
		if single:
			view.set_highlight(CardView.Highlight.NONE)
		else:
			view.set_highlight(CardView.Highlight.SELECTED if number > 0 else CardView.Highlight.CLICKABLE)
	_confirm_button.disabled = not is_complete()
