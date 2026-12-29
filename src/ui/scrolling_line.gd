class_name ScrollingLine
extends Control
## Une ligne de texte dans un bandeau étroit (le nom et le type d'une carte zoomée). Un texte qui tient
## est centré ; un texte plus long défile lentement d'un bout à l'autre, pixel par pixel, avec une pause
## à chaque bout : il n'est jamais coupé sans qu'on puisse le lire en entier. Le texte complet est aussi
## dans la boîte de texte du panneau de droite.

## La pause à chaque bout, et le temps d'avancer d'un pixel.
const PAUSE_SECONDS: float = 1.2
const STEP_SECONDS: float = 0.05
## Une marge d'un pixel de chaque côté, pour le contour du texte.
const MARGIN: int = 1

var text: String = ""
var color: Color = PixelTheme.TEXT
## Cerné d'un contour sombre (un texte clair) ; sans contour, un texte sombre sur un bandeau clair.
var outlined: bool = true
var _offset: int = 0
var _direction: int = 1
var _wait: float = 0.0


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Le même texte continue de défiler où il en est : l'écran remontre la carte survolée à chaque état du
## match, plus souvent que la pause du début (le délai de l'IA).
func show_text(new_text: String, new_color: Color = PixelTheme.TEXT) -> void:
	if new_text == text and new_color == color:
		return
	text = new_text
	color = new_color
	_offset = 0
	_direction = 1
	_wait = PAUSE_SECONDS
	set_process(overflow() > 0)
	queue_redraw()


## Les pixels qui dépassent du bandeau, 0 si le texte tient.
func overflow() -> int:
	return maxi(0, int(PixelTheme.text_width(text)) - int(size.x) + 2 * MARGIN)


## Le décalage du texte, en pixels entiers.
func scroll_offset() -> int:
	return _offset


func _process(delta: float) -> void:
	var previous_offset: int = _offset
	_wait -= delta
	while _wait <= 0.0:
		_offset += _direction
		_wait += STEP_SECONDS
		if _offset <= 0 or _offset >= overflow():
			_offset = clampi(_offset, 0, overflow())
			_direction = -_direction
			_wait += PAUSE_SECONDS
	if _offset != previous_offset:
		queue_redraw()


func _draw() -> void:
	if text == "":
		return
	var width: float = PixelTheme.text_width(text)
	var left: float = MARGIN - _offset
	if overflow() == 0:
		left = floorf((size.x - width) / 2.0)
	var top: float = floorf((size.y - PixelTheme.CAPITAL_HEIGHT) / 2.0) - PixelTheme.CAPITAL_TOP
	var outline: Color = PixelTheme.OUTLINE if outlined else Color.TRANSPARENT
	PixelTheme.draw_outlined_text(self, Vector2(left, top), text, color, outline)
