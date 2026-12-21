class_name TouchButton
extends Button
## Un petit bouton qu'un doigt attrape plus facilement (T30) : tant que le dernier pointeur est un doigt
## (TouchGesture.finger_active), il se touche dans toute sa zone de toucher, plus large que lui. Son dessin
## ne change pas. À la souris, il ne se clique que dans son rectangle, comme avant.

## La zone de toucher, dans le repère du bouton ; vide, c'est son rectangle.
var touch_area: Rect2 = Rect2()


## La zone de toucher d'un bouton posé à `button_rect`, donnée dans le repère de l'écran (ScreenLayout).
func set_touch_rect(touch_rect: Rect2i, button_rect: Rect2i) -> void:
	touch_area = Rect2(Vector2(touch_rect.position - button_rect.position), Vector2(touch_rect.size))


func _has_point(point: Vector2) -> bool:
	if TouchGesture.finger_active and touch_area.has_area():
		return touch_area.has_point(point)
	return Rect2(Vector2.ZERO, size).has_point(point)
