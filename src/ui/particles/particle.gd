class_name Particle
extends RefCounted
## Une particule du combat (T19) : une plume ou une bulle, de simples données. Sa place se calcule à
## partir de son âge (des formules, pas une intégration image par image) : la même particule est au même
## pixel au même âge, quel que soit le rythme des images. Elle se dessine à un pixel entier (position
## arrondie), avec l'image de sa planche que choisit frame_index(), sans rotation.

enum Kind { FEATHER, BUBBLE }

var kind: Kind = Kind.FEATHER
## Son centre à sa naissance (pixels natifs de l'écran), et sa vitesse de départ (pixels par seconde).
var origin: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
## Elle attend ce temps avant de paraître, puis vit ce temps.
var delay: float = 0.0
var life: float = 1.0
## Son âge depuis sa création, attente comprise.
var age: float = 0.0
## Son balancement (plume) ou son ondulation (bulle) : amplitude (pixels), fréquence, phase.
var sway_pixels: float = 0.0
var sway_hertz: float = 1.0
var sway_phase: float = 0.0
## La rangée de sa planche (le plumage d'une plume), et pour une bulle son image (petite ou grosse).
var row: int = 0
var bubble_frame: int = ParticleSettings.BUBBLE_SMALL


## Le temps depuis qu'elle a paru ; négatif tant qu'elle attend.
func time() -> float:
	return age - delay


func is_dead() -> bool:
	return time() >= life


## Paraît-elle à cet instant ? Pas pendant son attente ; elle clignote à la fin de sa vie.
func is_visible_now() -> bool:
	var t: float = time()
	if t < 0.0 or t >= life:
		return false
	if t < life * (1.0 - ParticleSettings.BLINK_PART) or kind == Kind.BUBBLE:
		return true
	return int(floorf(t * ParticleSettings.BLINK_HERTZ * 2.0)) % 2 == 0


## Son centre à cet instant, arrondi au pixel.
func pixel_center() -> Vector2i:
	var t: float = maxf(time(), 0.0)
	var center: Vector2
	match kind:
		Kind.FEATHER:
			# Freinée par l'air (dv/dt = -k·(v - chute)) : elle part, ralentit, puis tombe à sa vitesse de
			# chute en se balançant.
			var k: float = ParticleSettings.FEATHER_DRAG
			var braked: float = (1.0 - exp(-k * t)) / k
			var fall: float = ParticleSettings.FEATHER_FALL_SPEED
			center = origin + Vector2(velocity.x * braked, fall * t + (velocity.y - fall) * braked)
			center.x += sway_pixels * sin(TAU * sway_hertz * t + sway_phase) - sway_pixels * sin(sway_phase)
		Kind.BUBBLE:
			center = origin + Vector2(0.0, velocity.y * t)
			center.x += sway_pixels * sin(TAU * sway_hertz * t + sway_phase)
	return Vector2i(roundi(center.x), roundi(center.y))


## L'image de sa planche à cet instant : une plume penche du côté où elle se balance ; une bulle éclate
## à la fin de sa vie.
func frame_index() -> int:
	var t: float = maxf(time(), 0.0)
	if kind == Kind.BUBBLE:
		return ParticleSettings.BUBBLE_POP if t >= life - ParticleSettings.BUBBLE_POP_SECONDS else bubble_frame
	var swing: float = cos(TAU * sway_hertz * t + sway_phase)
	if swing > ParticleSettings.FEATHER_TILT_THRESHOLD:
		return ParticleSettings.FEATHER_TILT_RIGHT
	if swing < -ParticleSettings.FEATHER_TILT_THRESHOLD:
		return ParticleSettings.FEATHER_TILT_LEFT
	return ParticleSettings.FEATHER_FLAT


## Le coin en haut à gauche de son image, pour une image de cette taille.
func top_left(frame_size: Vector2i) -> Vector2i:
	return pixel_center() - frame_size / 2
