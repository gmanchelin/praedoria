class_name ResolutionZone
extends Control
## La zone de résolution : un emplacement à gauche du plateau, à mi-hauteur entre les deux camps (T20),
## où le sort lancé attend sa résolution, et la réponse par-dessus, décalée. Chaque carte a le cadre du
## peuple de son lanceur ; le survol l'envoie au panneau de droite, le clic l'y verrouille (T29) s'il n'a
## rien à y faire (T38).

## Une carte de la zone est survolée.
signal card_hovered(view: CardView)
## Une carte de la zone est cliquée.
signal card_clicked(view: CardView)
## Un doigt est resté posé sur une carte de la zone (T30).
signal card_long_pressed(view: CardView)

const TITLE: String = "Résolution"
## Une réponse se pose par-dessus le sort, décalée d'autant vers la droite.
const STACK_STEP: int = 8

var _glossary: CardGlossary
var _slot: CardView
var _views: Array[CardView] = []


func _init(glossary: CardGlossary) -> void:
	_glossary = glossary
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot = CardView.new(glossary)
	_slot.position = Vector2(ScreenLayout.RESOLUTION_SLOT.position)
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.show_empty(TITLE)
	add_child(_slot)


## Les cartes de la zone, telles que le moteur les donne ; `casters` donne le lanceur de chacune.
func show_zone(game: Match, casters: Dictionary[CardInstance, int]) -> void:
	show_cards(game, game.state.resolution_zone, casters)


## Ces cartes dans la zone, dans l'ordre (celles d'un instant passé, DisplayFrame, T15).
func show_cards(game: Match, cards: Array[CardInstance], casters: Dictionary[CardInstance, int]) -> void:
	for view: CardView in _views:
		remove_child(view)
		view.queue_free()
	_views.clear()
	for index: int in cards.size():
		var view := CardView.new(_glossary)
		view.show_slot = false
		view.show_card(game, cards[index], casters.get(cards[index], -1), false)
		view.position = Vector2(card_position(index))
		view.hovered.connect(card_hovered.emit)
		view.clicked.connect(card_clicked.emit)
		view.long_pressed.connect(card_long_pressed.emit)
		add_child(view)
		_views.append(view)


## La place de la vue de la carte `index` de la zone : une réponse se décale vers la droite.
static func card_position(index: int) -> Vector2i:
	return ScreenLayout.RESOLUTION_SLOT.position + Vector2i(index * STACK_STEP, 0)


## L'emplacement vide de la zone, sous les cartes.
func slot_view() -> CardView:
	return _slot


func views() -> Array[CardView]:
	return _views.duplicate()


## Le nom de la zone, au-dessus de son emplacement.
func _draw() -> void:
	var slot: Rect2i = ScreenLayout.RESOLUTION_SLOT
	var left: float = slot.position.x + floorf((slot.size.x - PixelTheme.text_width(TITLE)) / 2.0)
	PixelTheme.draw_outlined_text(self, Vector2(left, slot.position.y - PixelTheme.LINE_HEIGHT), TITLE, PixelTheme.TEXT_MUTED)
