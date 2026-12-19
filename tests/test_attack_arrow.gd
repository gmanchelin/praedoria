extends GutTest
## AttackArrow : la flèche d'une attaque, de la carte attaquante vers sa cible. Elle s'allonge, reste
## tant que l'attaque n'est pas finie, puis s'efface. Les tests vérifient ce qu'elle relie et son état,
## pas son dessin.

const CARD: Vector2 = Vector2(100, 80)
## Le temps de laisser finir une animation de la flèche, avec de la marge.
const MARGIN_SECONDS: float = 0.2

var arrow: AttackArrow
var attacker: Control
var target: Control


func before_each() -> void:
	var board := Control.new()
	board.size = Vector2(800, 600)
	add_child_autofree(board)
	attacker = _card_at(board, Vector2(100, 100))
	target = _card_at(board, Vector2(100, 400))
	arrow = AttackArrow.new()
	board.add_child(arrow)


func test_the_arrow_ignores_the_mouse() -> void:
	assert_eq(arrow.mouse_filter, Control.MOUSE_FILTER_IGNORE, "les cartes dessous restent cliquables")


func test_the_arrow_is_hidden_until_an_attack() -> void:
	assert_false(arrow.visible)
	assert_false(arrow.is_pointing())


func test_the_arrow_grows_from_the_attacker_to_the_target() -> void:
	arrow.point(attacker, target)
	assert_true(arrow.visible)
	assert_true(arrow.is_pointing())
	assert_same(arrow.from_view, attacker)
	assert_same(arrow.to_view, target)
	assert_eq(arrow.progress, 0.0, "elle part de l'attaquant")
	await wait_seconds(AttackArrow.GROW_SECONDS + MARGIN_SECONDS)
	assert_eq(arrow.progress, 1.0, "elle atteint la cible")
	assert_true(arrow.is_pointing(), "et y reste tant que l'attaque n'est pas finie")


## Le trait part du bord de la carte attaquante, face à la cible, et sa pointe entre un peu dans la
## carte visée : il ne cache pas le texte de l'attaquant.
func test_the_arrow_goes_from_the_edge_of_the_attacker_into_the_target() -> void:
	arrow.point(attacker, target)
	var points: PackedVector2Array = arrow.segment()
	assert_eq(points.size(), 2)
	assert_eq(points[0], Vector2(150, 180), "le bas de l'attaquant")
	assert_eq(points[1], Vector2(150, 400 + AttackArrow.HEAD_INSET), "un peu dans le haut de la cible")


func test_an_edge_point_leaves_the_rectangle_where_the_direction_crosses_it() -> void:
	var rect := Rect2(0, 0, 200, 100)
	assert_eq(AttackArrow.edge_point(rect, Vector2.RIGHT), Vector2(200, 50))
	assert_eq(AttackArrow.edge_point(rect, Vector2.UP), Vector2(100, 0))
	var diagonal: Vector2 = AttackArrow.edge_point(rect, Vector2(1, 1).normalized())
	assert_almost_eq(diagonal, Vector2(150, 100), Vector2(0.01, 0.01), "le bas, plus proche que le côté")


## La cible change de place (Repli dans le Grand-Étang) : la flèche la suit.
func test_the_arrow_follows_the_target_that_moves() -> void:
	var elsewhere: Control = _card_at(attacker.get_parent() as Control, Vector2(400, 400))
	arrow.point(attacker, target)
	arrow.follow(attacker, elsewhere)
	assert_same(arrow.to_view, elsewhere)
	assert_true(arrow.is_pointing())


## La cible a quitté le plateau : la flèche montre encore sa dernière place.
func test_a_view_left_null_keeps_the_last_place() -> void:
	arrow.point(attacker, target)
	arrow.follow(null, null)
	assert_same(arrow.from_view, attacker)
	assert_same(arrow.to_view, target)


func test_once_the_attack_is_over_the_arrow_lingers_then_fades_away() -> void:
	arrow.point(attacker, target)
	arrow.release()
	assert_false(arrow.is_pointing())
	assert_true(arrow.visible, "elle reste un instant")
	await wait_seconds(AttackArrow.LINGER_SECONDS / 2.0)
	assert_true(arrow.visible)
	var whole: float = AttackArrow.GROW_SECONDS + AttackArrow.LINGER_SECONDS + AttackArrow.FADE_SECONDS
	await wait_seconds(whole - AttackArrow.LINGER_SECONDS / 2.0 + MARGIN_SECONDS)
	assert_false(arrow.visible, "puis s'efface")
	assert_eq(arrow.progress, 1.0, "elle a fini de s'allonger avant")


## Sans s'attarder (une autre carte a pris la place visée), la flèche s'efface aussitôt allongée.
func test_without_lingering_the_arrow_fades_at_once() -> void:
	arrow.point(attacker, target)
	arrow.release(false)
	await wait_seconds(AttackArrow.GROW_SECONDS + AttackArrow.FADE_SECONDS + MARGIN_SECONDS)
	assert_false(arrow.visible)


## Une nouvelle attaque pendant que la précédente s'efface : la flèche la montre, opaque.
func test_a_new_attack_brings_the_fading_arrow_back() -> void:
	arrow.point(attacker, target)
	arrow.release()
	await wait_seconds(AttackArrow.GROW_SECONDS + AttackArrow.LINGER_SECONDS + AttackArrow.FADE_SECONDS / 2.0)
	arrow.point(target, attacker)
	assert_true(arrow.is_pointing())
	assert_eq(arrow.modulate.a, 1.0)
	assert_same(arrow.from_view, target)
	await wait_seconds(AttackArrow.FADE_SECONDS + MARGIN_SECONDS)
	assert_true(arrow.visible, "l'ancien fondu ne l'efface pas")


func test_releasing_twice_does_not_restart_the_fade() -> void:
	arrow.point(attacker, target)
	arrow.release()
	await wait_seconds(AttackArrow.GROW_SECONDS + AttackArrow.LINGER_SECONDS)
	arrow.release()
	await wait_seconds(AttackArrow.FADE_SECONDS + MARGIN_SECONDS)
	assert_false(arrow.visible)


func test_clearing_hides_the_arrow_at_once() -> void:
	arrow.point(attacker, target)
	arrow.clear()
	assert_false(arrow.visible)
	assert_false(arrow.is_pointing())
	assert_null(arrow.from_view)
	assert_true(arrow.segment().is_empty())


func _card_at(parent: Control, where: Vector2) -> Control:
	var card := Control.new()
	card.position = where
	card.size = CARD
	parent.add_child(card)
	return card
