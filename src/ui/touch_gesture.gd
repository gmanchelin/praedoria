class_name TouchGesture
extends RefCounted
## Un doigt sur une vue (T30) : un toucher (tapped) quand il se lève sans avoir glissé, avant l'appui long ;
## un appui long (long_pressed) quand il reste posé TouchSettings.LONG_PRESS_SECONDS sans glisser, doigt
## encore posé. Un doigt qui glisse de plus de TouchSettings.SLOP_PIXELS n'est ni l'un ni l'autre : il fait
## défiler un texte, ou va ailleurs. La vue lui passe ses événements (handle), dans son repère ; il suit le
## dernier doigt posé sur elle.
##
## Le clic de la souris que Godot imite avec le premier doigt (TouchSettings) part à l'appui, avant qu'on
## sache si c'est un toucher ou un appui long : les vues qui suivent un geste l'ignorent (is_emulated).
##
## L'écran tient à jour, pour toutes les vues, si le dernier pointeur est un doigt (finger_active, par
## note) : les petits boutons s'élargissent pour lui (TouchButton).

## Le doigt s'est levé : un toucher, à ce point de la vue (où il s'était posé).
signal tapped(where: Vector2)
## Le doigt est resté posé sans glisser : un appui long, à ce point de la vue.
signal long_pressed(where: Vector2)

const NO_FINGER: int = -1

## Le dernier pointeur était un doigt : un événement tactile, ou la souris que Godot imite avec lui. Un
## événement d'une vraie souris le remet à faux.
static var finger_active: bool = false

var _view: Control
var _finger: int = NO_FINGER
## Où le doigt s'est posé, dans le repère de la vue.
var _start: Vector2 = Vector2.ZERO
## Le doigt a glissé, ou l'appui long est parti : il ne fera plus de toucher.
var _spent: bool = false
## Le rang de l'appui en cours : l'appui long d'un appui fini ne part pas.
var _press_count: int = 0


func _init(view: Control) -> void:
	_view = view


## Lit cet événement de la vue : un doigt qui se pose, glisse ou se lève. Vrai s'il est tactile.
func handle(event: InputEvent) -> bool:
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			_press(touch)
		elif touch.index == _finger:
			_release(touch)
		return true
	var drag := event as InputEventScreenDrag
	if drag != null:
		if drag.index == _finger and drag.position.distance_to(_start) > TouchSettings.SLOP_PIXELS:
			_spent = true
		return true
	return false


## Un doigt est posé sur la vue.
func is_pressed() -> bool:
	return _finger != NO_FINGER


## Cet événement vient de la souris que Godot imite avec le premier doigt.
static func is_emulated(event: InputEvent) -> bool:
	return event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION


## L'écran lit chaque événement avant ses zones : le dernier pointeur est-il un doigt ? Un clavier n'y
## change rien.
static func note(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		finger_active = true
	elif event is InputEventMouse:
		finger_active = is_emulated(event)


## Un nouveau doigt prend la vue, même si le dernier n'a pas dit qu'il se levait (une transition d'écran
## a pu avaler son événement) : la vue ne reste jamais bloquée.
func _press(touch: InputEventScreenTouch) -> void:
	_finger = touch.index
	_start = touch.position
	_spent = false
	_press_count += 1
	if _view.is_inside_tree():
		var timer: SceneTreeTimer = _view.get_tree().create_timer(TouchSettings.LONG_PRESS_SECONDS)
		timer.timeout.connect(_on_long_press_due.bind(_press_count))


## Le doigt se lève : un toucher s'il n'a pas glissé, ni fait d'appui long, si le système ne l'a pas
## annulé (une notification, l'appli mise de côté), et si la vue se voit encore (sa fenêtre a pu se fermer
## sous le doigt).
func _release(touch: InputEventScreenTouch) -> void:
	var tap: bool = not _spent and not touch.canceled and _view.is_visible_in_tree()
	_finger = NO_FINGER
	if tap:
		tapped.emit(_start)


func _on_long_press_due(press: int) -> void:
	if press != _press_count or _finger == NO_FINGER or _spent:
		return
	_spent = true
	if _view.is_visible_in_tree():
		long_pressed.emit(_start)
