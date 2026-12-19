class_name DeckOrderPanel
extends ModalPanel
## La fenêtre où le joueur remet sur son deck, dans l'ordre de son choix, les cartes qu'il regarde
## (Bubos, Grand-Duc Stratège). Il clique les cartes dans l'ordre : chacune prend son numéro, 1 sur le dessus
## du deck, la prochaine piochée. Recliquer une carte la retire, et les suivantes remontent d'un numéro.
## « Confirmer » s'active quand toutes sont numérotées.
##
## La fenêtre ne connaît aucune règle : elle émet l'ordre choisi, et l'écran joue l'action du moteur
## qui remet les cartes dans cet ordre.

signal confirmed(order: Array[CardInstance])

const TITLE: String = "Remettre sur le deck"
const QUESTION: String = (
	"Cliquez les cartes dans l'ordre où vous les piocherez : la 1 va sur le dessus du deck."
	+ " Recliquez une carte pour la retirer."
)
const CONFIRM_TEXT: String = "Confirmer"

var _glossary: CardGlossary
var _cards: Array[CardInstance] = []
## Les cartes numérotées, dans l'ordre : la première a le numéro 1.
var _selected: Array[CardInstance] = []
var _views: Array[CardView] = []
var _row: HBoxContainer
var _confirm_button: Button


func _init(glossary: CardGlossary) -> void:
	super(TITLE)
	_glossary = glossary
	add_text(QUESTION)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 12)
	content.add_child(_row)
	_confirm_button = add_buttons([CONFIRM_TEXT])[0]
	_confirm_button.pressed.connect(confirm)


## Ouvre la fenêtre sur ces cartes, du joueur `owner_index`, aucune numérotée.
func show_cards(game: Match, cards: Array[CardInstance], owner_index: int) -> void:
	_cards = cards.duplicate()
	_selected.clear()
	for view: CardView in _views:
		view.queue_free()
	_views.clear()
	for card: CardInstance in _cards:
		var view := CardView.new(_glossary)
		view.show_card(game, card, owner_index, false)
		view.clicked.connect(_on_card_clicked)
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
func card_views() -> Array[CardView]:
	return _views.duplicate()


## Valide l'ordre choisi, si toutes les cartes sont numérotées.
func confirm() -> void:
	if is_complete():
		confirmed.emit(order())


func _on_card_clicked(view: CardView) -> void:
	toggle(view.card)


func _update() -> void:
	for view: CardView in _views:
		var number: int = number_of(view.card)
		view.set_badge(str(number) if number > 0 else "")
		view.set_highlight(CardView.Highlight.SELECTED if number > 0 else CardView.Highlight.CLICKABLE)
	_confirm_button.disabled = not is_complete()
