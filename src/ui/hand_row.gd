class_name HandRow
extends ScrollContainer
## La main d'un joueur, en une rangée centrée : ses cartes face visible si c'est le joueur affiché,
## leur dos sinon. Une main trop longue défile de côté.
##
## Un clic sur une carte visible remonte à l'écran (card_clicked), qui décide quoi en faire.

## Une carte visible de cette main est cliquée.
signal card_clicked(view: CardView)

var _glossary: CardGlossary
var _row: HBoxContainer
## Les cartes affichées, dans l'ordre de la main.
var _views: Array[CardView] = []
## La main est affichée face visible : chaque carte a sa clé.
var _face_up: bool = false


## `glossary` donne le texte des infobulles des cartes.
func _init(glossary: CardGlossary) -> void:
	_glossary = glossary
	custom_minimum_size = Vector2(0, CardView.CARD_SIZE.y + 4)
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_row = HBoxContainer.new()
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_row)


## La main de ce joueur : face visible (`face_up`), chaque carte a sa clé et se clique ; sinon, on ne
## voit que leur dos.
func show_hand(game: Match, player: PlayerState, face_up: bool) -> void:
	_face_up = face_up
	_views.clear()
	for child: Node in _row.get_children():
		child.queue_free()
	for card: CardInstance in player.hand:
		var view := CardView.new(_glossary)
		if face_up:
			view.show_card(game, card, player.index, false)
			view.key = ActionKeys.card(card)
			view.clicked.connect(card_clicked.emit)
		else:
			view.show_back()
		_row.add_child(view)
		_views.append(view)


## Les cartes affichées : la main face visible, ou leur dos.
func views() -> Array[CardView]:
	return _views.duplicate()


## Les cartes qui ont une clé, à mettre en surbrillance : toute la main si elle est face visible,
## aucune sinon.
func keyed_views() -> Array[CardView]:
	if _face_up:
		return _views.duplicate()
	return []
