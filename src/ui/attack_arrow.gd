class_name AttackArrow
extends Control
## La flèche d'une attaque, de la carte attaquante vers sa cible, dessinée par-dessus le plateau. Elle
## s'allonge vers la cible quand l'attaque est déclarée, reste tant que l'attaque attend une réponse ou
## une nouvelle cible, puis s'efface en fondu une fois l'attaque finie. Elle ne capte aucun clic.
##
## Elle relie deux vues de l'écran, pas deux cartes : l'écran lui dit lesquelles, et les change quand
## l'attaquant ou la cible changent de place (follow).

## En pixel art (écran de 640×360) : un trait de 2 px cerné d'un pixel sombre, sans anticrénelage.
const COLOR: Color = PixelTheme.RED
## Un liseré sombre détache la flèche des cartes qu'elle survole.
const OUTLINE_COLOR: Color = PixelTheme.OUTLINE
const WIDTH: float = 2.0
const OUTLINE_WIDTH: float = 1.0
const HEAD_LENGTH: float = 8.0
const HEAD_HALF_WIDTH: float = 5.0
## La pointe entre un peu dans la carte visée, pour qu'on voie laquelle elle désigne.
const HEAD_INSET: float = 5.0
const GROW_SECONDS: float = 0.3
## Une fois l'attaque finie, la flèche reste encore ce temps, puis s'efface.
const LINGER_SECONDS: float = 0.8
const FADE_SECONDS: float = 0.3

## La vue de l'attaquant et celle de la cible.
var from_view: Control = null
var to_view: Control = null
## La part de la flèche déjà tracée, de 0 à 1.
var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()
## L'attaque est finie : la flèche s'efface, ou s'est effacée.
var _released: bool = true
var _tween: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	visibility_changed.connect(func() -> void: set_process(visible))
	set_process(false)


## Une attaque est déclarée, ou rejouée sur une nouvelle cible : la flèche s'allonge de l'une à l'autre,
## en `grow_seconds` (l'écran du match lui donne la durée de son animation, T15 ; nulle : d'un coup).
func point(attacker_view: Control, target_view: Control, grow_seconds: float = GROW_SECONDS) -> void:
	_stop_tween()
	from_view = attacker_view
	to_view = target_view
	_released = false
	modulate.a = 1.0
	visible = true
	if grow_seconds <= 0.0:
		progress = 1.0
		return
	progress = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "progress", 1.0, grow_seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## L'attaquant ou la cible a changé de place : la flèche suit. Une vue nulle garde la précédente (la
## carte a quitté le plateau : la flèche montre encore sa dernière place).
func follow(attacker_view: Control, target_view: Control) -> void:
	if attacker_view != null:
		from_view = attacker_view
	if target_view != null:
		to_view = target_view
	queue_redraw()


## L'attaque est finie : la flèche finit de s'allonger, reste un instant si `linger`, puis s'efface.
func release(linger: bool = true) -> void:
	if _released:
		return
	_released = true
	_stop_tween()
	_tween = create_tween()
	if progress < 1.0:
		_tween.tween_property(self, "progress", 1.0, GROW_SECONDS * (1.0 - progress))
	if linger:
		_tween.tween_interval(LINGER_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(hide)


## L'attaque se joue à l'écran (l'attaquant bondit) : la flèche s'efface en `duration` secondes, sans
## s'attarder (T15). Une durée nulle : tout de suite.
func vanish(duration: float) -> void:
	if not visible:
		return
	_released = true
	_stop_tween()
	if duration <= 0.0:
		hide()
		return
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, duration)
	_tween.tween_callback(hide)


## Plus de flèche, tout de suite (une nouvelle partie).
func clear() -> void:
	_stop_tween()
	_released = true
	from_view = null
	to_view = null
	visible = false


## La flèche montre une attaque en cours : déclarée, et pas encore finie.
func is_pointing() -> bool:
	return visible and not _released


## Le trait entier de la flèche, dans les coordonnées de la flèche : du bord de la carte attaquante
## jusqu'à la pointe, un peu entrée dans la cible. Vide s'il manque une vue.
func segment() -> PackedVector2Array:
	if from_view == null or to_view == null:
		return PackedVector2Array()
	var from_rect: Rect2 = _local_rect(from_view)
	var to_rect: Rect2 = _local_rect(to_view)
	var direction: Vector2 = to_rect.get_center() - from_rect.get_center()
	if direction.is_zero_approx():
		return PackedVector2Array()
	direction = direction.normalized()
	var start: Vector2 = edge_point(from_rect, direction)
	var end: Vector2 = edge_point(to_rect, -direction) + direction * HEAD_INSET
	return PackedVector2Array([start, end])


## Le point du bord de ce rectangle par où sort une demi-droite partie de son centre dans cette direction.
static func edge_point(rect: Rect2, direction: Vector2) -> Vector2:
	var half: Vector2 = rect.size / 2.0
	var scale_x: float = half.x / absf(direction.x) if not is_zero_approx(direction.x) else INF
	var scale_y: float = half.y / absf(direction.y) if not is_zero_approx(direction.y) else INF
	return rect.get_center() + direction * minf(scale_x, scale_y)


func _process(_delta: float) -> void:
	# Le plateau peut bouger (fenêtre redimensionnée) : la flèche suit ses cartes.
	queue_redraw()


func _draw() -> void:
	var points: PackedVector2Array = segment()
	if points.is_empty() or progress <= 0.0:
		return
	var start: Vector2 = points[0]
	var tip: Vector2 = start.lerp(points[1], progress)
	var length: float = start.distance_to(tip)
	if length < 1.0:
		return
	var direction: Vector2 = (tip - start) / length
	var head_length: float = minf(HEAD_LENGTH, length)
	var head_base: Vector2 = tip - direction * head_length
	var normal: Vector2 = direction.orthogonal() * HEAD_HALF_WIDTH * head_length / HEAD_LENGTH
	var head := PackedVector2Array([tip, head_base + normal, head_base - normal])
	draw_line(start, head_base, OUTLINE_COLOR, WIDTH + 2.0 * OUTLINE_WIDTH)
	draw_colored_polygon(_grown(head, OUTLINE_WIDTH), OUTLINE_COLOR)
	# Le trait entre un peu sous la pointe : pas de jour entre les deux.
	draw_line(start, head_base + direction, COLOR, WIDTH)
	draw_colored_polygon(head, COLOR)


## Ce triangle, agrandi de `amount` pixels autour de son centre : le liseré de la pointe.
static func _grown(triangle: PackedVector2Array, amount: float) -> PackedVector2Array:
	var center: Vector2 = (triangle[0] + triangle[1] + triangle[2]) / 3.0
	var grown := PackedVector2Array()
	for point: Vector2 in triangle:
		var away: Vector2 = point - center
		grown.append(point + away.normalized() * amount * 2.0)
	return grown


## Le rectangle de la vue dans le repère de la flèche : son emplacement, ou la carte couchée (T20), qui
## en déborde à gauche et à droite : la flèche part de son bord et s'arrête à son bord.
func _local_rect(view: Control) -> Rect2:
	var rect: Rect2 = view.get_global_rect()
	var card_view: CardView = view as CardView
	if card_view != null and card_view.is_lying():
		var lying: Rect2i = card_view.card_rect()
		rect = Rect2(rect.position + Vector2(lying.position), Vector2(lying.size))
	rect.position -= get_global_rect().position
	return rect


func _stop_tween() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
