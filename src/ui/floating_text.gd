class_name FloatingText
extends Control
## Un court texte qui monte au-dessus d'une carte puis s'efface (T15) : les dégâts (« -3 »), les soins
## (« +2 »), « Raté ». Il monte par pixels entiers, cerné de sombre pour rester lisible sur le plateau,
## et ne capte aucun clic. Il vit plus longtemps que son étape : l'animation suivante commence pendant
## qu'il monte.

var text: String = ""
var color: Color = PixelTheme.TEXT


## `center_x` et `top` : le milieu et le haut du texte, au départ, dans les coordonnées du parent.
func _init(shown_text: String, shown_color: Color, center_x: int, top: int) -> void:
	text = shown_text
	color = shown_color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Par-dessus les copies de cartes créées après lui (la créature qui meurt en fondu).
	z_index = 1
	var width: int = ceili(PixelTheme.text_width(text)) + 2
	size = Vector2(width, PixelTheme.LINE_HEIGHT + 2)
	position = Vector2(center_x - width / 2, top)


## Monte de `rise` pixels en `duration` secondes, reste opaque la part `hold` de ce temps, puis
## s'efface et disparaît. Une durée nulle : il disparaît aussitôt.
func rise_and_fade(rise: int, duration: float, hold: float) -> void:
	if duration <= 0.0:
		queue_free()
		return
	var start: Vector2 = position
	var tween: Tween = create_tween()
	tween.tween_method(
		func(progress: float) -> void: position = Vector2(start.x, start.y - roundf(rise * progress)),
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var fade: Tween = create_tween()
	fade.tween_interval(duration * hold)
	fade.tween_property(self, "modulate:a", 0.0, duration * (1.0 - hold))
	fade.tween_callback(queue_free)


func _draw() -> void:
	PixelTheme.draw_outlined_text(self, Vector2(1, 1), text, color)
