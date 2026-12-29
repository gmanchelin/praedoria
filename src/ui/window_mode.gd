class_name WindowMode
extends RefCounted
## Le jeu se lance dans une fenêtre de 1280×720 centrée (project.godot : l'écran de 640×360 agrandi
## ×2) ; F11 passe en plein écran (×3 en 1080p), et revient à la fenêtre de 1280×720, recentrée.
## L'image s'agrandit toujours d'un facteur entier, avec des bandes noires autour si la fenêtre ou
## l'écran n'est pas un multiple de 640×360.

const WINDOWED_SIZE: Vector2i = Vector2i(1280, 720)


static func is_fullscreen() -> bool:
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	return mode in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


## Plein écran ou fenêtre, l'un après l'autre. Sans affichage (les tests, la simulation), rien ne change.
static func toggle() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if is_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(WINDOWED_SIZE)
		var screen: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		DisplayServer.window_set_position(screen.position + (screen.size - WINDOWED_SIZE) / 2)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
