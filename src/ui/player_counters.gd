class_name PlayerCounters
extends Control
## Les ressources et le compteur d'objectif d'un joueur, en icônes, dans le coin de sa moitié de l'écran
## (gabarit) : une icône de ressource pleine par ressource disponible, vide jusqu'à son maximum ; une
## icône du compteur d'objectif (Paix, Conquête) par compteur à gagner, allumée par compteur gagné.
## Le survol donne le détail dans le panneau de droite : les nombres, l'objectif, les cartes du joueur. Au
## doigt (T30), un toucher ou un appui long le donne aussi (TouchGesture) : le doigt entre sur les
## compteurs à l'instant de l'appui, souvent pendant un verrou (T29) que cet appui enlève (MatchScreen) ;
## ce survol, arrivé avant la fin du verrou, n'a rien montré.

## Les compteurs sont survolés : le panneau de droite donne leur détail.
signal hovered(counters: PlayerCounters)

## Les icônes des ressources.
const RESOURCE_ICON: String = "ressource"
const EMPTY_RESOURCE_ICON: String = "ressource_vide"
## Les lettres accentuées des noms de compteur, pour le nom de leur image (« Conquête » : conquete).
const PLAIN_LETTERS: Dictionary[String, String] = {
	"é": "e", "è": "e", "ê": "e", "ë": "e", "à": "a", "â": "a", "î": "i", "ï": "i", "ô": "o", "ù": "u",
	"û": "u", "ç": "c",
}

var player_index: int = -1
## Ce que montrent les icônes, lu au dernier show_player.
var resources: int = 0
var max_resources: int = 0
var counter_image: String = ""
var counter: int = 0
var threshold: int = 0
var _details: String = ""
var _top_origin: Vector2i
## Le doigt posé sur les compteurs (T30).
var _touch: TouchGesture


## `at_top` : les compteurs du joueur du haut de l'écran.
func _init(at_top: bool) -> void:
	_top_origin = ScreenLayout.RESOURCES_TOP_ORIGIN if at_top else ScreenLayout.RESOURCES_BOTTOM_ORIGIN
	position = Vector2(_top_origin)
	size = Vector2(ScreenLayout.COUNTERS_SIZE)
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(func() -> void: hovered.emit(self))
	_touch = TouchGesture.new(self)
	_touch.tapped.connect(func(_where: Vector2) -> void: hovered.emit(self))
	_touch.long_pressed.connect(func(_where: Vector2) -> void: hovered.emit(self))
	gui_input.connect(func(event: InputEvent) -> void: _touch.handle(event))


## Les ressources et le compteur de ce joueur, nommé `player_name` ; `objective_text` décrit son
## objectif (pour le survol). `shown_counter`, s'il est positif ou nul, remplace le compteur du moteur :
## celui d'un instant passé (DisplayFrame, T15).
func show_player(
	game: Match, player: PlayerState, player_name: String, objective_text: String = "", shown_counter: int = -1
) -> void:
	player_index = player.index
	resources = mini(player.resources, ScreenLayout.MAX_RESOURCE_ICONS)
	max_resources = mini(player.max_resources, ScreenLayout.MAX_RESOURCE_ICONS)
	var objective: Objective = game.objective_of(player.index)
	counter_image = image_name(objective.counter_name()) if objective != null else ""
	threshold = mini(objective.threshold, ScreenLayout.MAX_OBJECTIVE_ICONS) if objective != null else 0
	var objective_counter: int = shown_counter if shown_counter >= 0 else (objective.counter if objective != null else 0)
	counter = mini(objective_counter, threshold)
	_details = CardText.of_player(game, player, player_name, objective_text, shown_counter)
	queue_redraw()


## Le rectangle de l'icône `index` (0 : la première) du compteur d'objectif, dans l'écran.
func objective_icon_rect(index: int) -> Rect2i:
	return Rect2i(Vector2i(position) + _objective_icon_position(index), ScreenLayout.COUNTER_SIZE)


## Le détail des compteurs, pour le panneau de droite (BBCode).
func details_text() -> String:
	return _details


## Le nom de l'image d'un compteur : son nom en minuscules, sans accent.
static func image_name(counter_name: String) -> String:
	var plain: String = counter_name.to_lower()
	for letter: String in PLAIN_LETTERS:
		plain = plain.replace(letter, PLAIN_LETTERS[letter])
	return plain


func _draw() -> void:
	for index: int in max_resources:
		var icon: String = RESOURCE_ICON if index < resources else EMPTY_RESOURCE_ICON
		draw_texture(ImageLibrary.icon(icon), Vector2(index * ScreenLayout.RESOURCES_STEP, 0))
	if counter_image == "":
		return
	for index: int in threshold:
		draw_texture(ImageLibrary.counter(counter_image, index < counter), Vector2(_objective_icon_position(index)))


## La place de l'icône `index` du compteur d'objectif, dans les compteurs : sous les ressources, à un pas
## qui fait tenir toutes les icônes du seuil dans leur largeur (ScreenLayout.objective_step).
func _objective_icon_position(index: int) -> Vector2i:
	var offset: Vector2i = ScreenLayout.OBJECTIVE_TOP_ORIGIN - ScreenLayout.RESOURCES_TOP_ORIGIN
	return offset + Vector2i(index * ScreenLayout.objective_step(threshold), 0)
