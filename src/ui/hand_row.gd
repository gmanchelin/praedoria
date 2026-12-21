class_name HandRow
extends Control
## La main d'un joueur, en mini-cartes de gauche à droite (gabarit) : en bas de l'écran, face visible,
## celle du joueur affiché ; en haut, dont seul le bas dépasse, le dos des cartes de l'autre. Huit cartes
## tiennent côte à côte en bas, quatre en haut (ScreenLayout) ; au-delà, elles se chevauchent.
##
## Un clic ou un survol d'une carte visible remonte à l'écran, qui décide quoi en faire ; un appui long du
## doigt aussi (T30).

## Une carte visible de cette main est cliquée.
signal card_clicked(view: CardView)
## Une carte de cette main est survolée.
signal card_hovered(view: CardView)
## Un doigt est resté posé sur une carte de cette main (T30) : l'écran la verrouille sans rien jouer.
signal card_long_pressed(view: CardView)

var _glossary: CardGlossary
## Les cartes affichées, dans l'ordre de la main. Les vues servent d'une fois sur l'autre : la carte
## survolée le reste quand la main change.
var _views: Array[CardView] = []
## La main est affichée face visible : chaque carte a sa clé.
var _face_up: bool = false
## Les cartes de la main affichée, dans l'ordre, même face cachée : la file d'animations y retrouve la
## place d'une carte qui part (T15). Elles ne sont jamais montrées.
var _cards: Array[CardInstance] = []
## La file d'animations de l'écran : le soulèvement des cartes au survol suit son échelle de temps.
var animation_queue: AnimationQueue = null


## `glossary` donne le texte des races et des traits des cartes.
func _init(glossary: CardGlossary) -> void:
	_glossary = glossary
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## La main de ce joueur : face visible (`face_up`), en bas de l'écran, chaque carte a sa clé et se
## clique ; sinon, en haut, on ne voit que le bas de leur dos.
func show_hand(game: Match, player: PlayerState, face_up: bool) -> void:
	_face_up = face_up
	_cards = player.hand.duplicate()
	var count: int = player.hand.size()
	while _views.size() > count:
		var extra: CardView = _views.pop_back()
		remove_child(extra)
		extra.queue_free()
	while _views.size() < count:
		var view := CardView.new(_glossary)
		view.show_slot = false
		view.clicked.connect(_on_view_clicked)
		view.hovered.connect(card_hovered.emit)
		view.long_pressed.connect(card_long_pressed.emit)
		add_child(view)
		_views.append(view)
	for index: int in count:
		var view: CardView = _views[index]
		view.lift_on_hover = face_up
		view.lift_queue = animation_queue
		if face_up:
			view.show_card(game, player.hand[index], player.index, false)
			view.key = ActionKeys.card(player.hand[index])
		else:
			view.show_back(player.index)
			view.key = ""
			view.set_highlight(CardView.Highlight.NONE)
			view.set_dimmed(false)
		view.position = Vector2(view_position(index, count, face_up))


## L'écart entre deux cartes d'une main de `count` cartes, en bas de l'écran (`face_up`) ou en haut :
## celui du gabarit, ou moins pour qu'elles tiennent dans la largeur de leur main.
static func card_step(count: int, face_up: bool = true) -> int:
	if count <= 1:
		return ScreenLayout.HAND_STEP
	var width: int = ScreenLayout.HAND_BOTTOM_WIDTH if face_up else ScreenLayout.HAND_TOP_WIDTH
	return mini(ScreenLayout.HAND_STEP, (width - ScreenLayout.CARD_SIZE.x) / (count - 1))


## La place de la vue (44×60) de la carte `index` d'une main de `count` cartes, en bas de l'écran
## (`face_up`) ou en haut.
static func view_position(index: int, count: int, face_up: bool) -> Vector2i:
	var origin: Vector2i = ScreenLayout.HAND_BOTTOM_ORIGIN if face_up else ScreenLayout.HAND_TOP_ORIGIN
	return ScreenLayout.slot_for_card(origin + Vector2i(index * card_step(count, face_up), 0))


## La place de cette carte dans la main affichée, ou -1.
func index_of(shown: CardInstance) -> int:
	return _cards.find(shown)


## La main est affichée face visible.
func is_face_up() -> bool:
	return _face_up


## Les cartes affichées : la main face visible, ou leur dos.
func views() -> Array[CardView]:
	return _views.duplicate()


## Les cartes qui ont une clé, à mettre en surbrillance : toute la main si elle est face visible,
## aucune sinon.
func keyed_views() -> Array[CardView]:
	if _face_up:
		return _views.duplicate()
	return []


func _on_view_clicked(view: CardView) -> void:
	if _face_up:
		card_clicked.emit(view)
