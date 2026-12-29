class_name TerrainAmbience
extends Control
## L'ambiance du terrain (T19), juste au-dessus du décor et sous toutes les zones de l'écran : sur le
## Marécage, quelques lucioles qui clignotent lentement et des nappes de brume qui dérivent sur l'eau.
## Peu, et calmes : le joueur lit ses cartes longtemps, une ambiance qui distrait est pire que rien.
##
## Les deux critères du ticket, par construction :
## - **Sur la grille** : une luciole est une image de luciole.png posée à un pixel entier ; la brume est
##   une trame de pixels fixe à l'écran (une matrice de Bayer) qui s'allume ou s'éteint sous les
##   volutes, peinte dans une image posée à un pixel entier ; des couleurs de la palette, sans
##   transparence partielle, sans rotation ni agrandissement.
## - **Ne cache rien** : le calque est sous le plateau, les mains, les textes et les fenêtres ; et il ne
##   dessine que dans ParticleSettings.AMBIENCE_AREA, hors des zones protégées (ProtectedArea : sous les
##   noms des lignes, l'en-tête, les compteurs, il n'y a que l'eau nue) et hors de la dalle du plateau et
##   de la pierre de résolution (ParticleSettings.AMBIENCE_EXCLUDED).
##
## Il ne se redessine que quand un pixel change (une luciole change de palier ou se déplace d'un pixel,
## les volutes d'une nappe avancent d'un pixel) ; une nappe ne se repeint que quand ses volutes
## avancent. À l'échelle de temps 0 (les tests de l'écran), il ne dessine rien et ne calcule rien.


## Une luciole : sa place, sa dérive et son clignotement.
class Firefly:
	extends RefCounted
	var anchor: Vector2i = Vector2i.ZERO
	var wander_hertz: Vector2 = Vector2.ONE
	var wander_phase: Vector2 = Vector2.ZERO
	var period: float = 1.0
	var offset: float = 0.0


## Une nappe de brume : sa zone, la vitesse de ses volutes ; les pixels d'eau où elle peut se poser,
## avec leur épaisseur au plus fort, leur seuil de trame et leur ton éclairci ; et sa brume peinte.
class MistSheet:
	extends RefCounted
	var zone: Rect2i = Rect2i()
	var speed: float = 1.0
	var start: float = 0.0
	## Les volutes, précalculées : l'épaisseur (0 à 1) pour chaque colonne de leur période et chaque
	## rangée de la zone.
	var waves: PackedFloat32Array = PackedFloat32Array()
	## Les pixels d'eau de la zone (repère de la zone), l'épaisseur de la nappe sur chacun (en paliers
	## de la trame), son seuil de trame et son ton éclairci.
	var spots: Array[Vector2i] = []
	var strengths: PackedFloat32Array = PackedFloat32Array()
	var thresholds: PackedByteArray = PackedByteArray()
	var colors: PackedColorArray = PackedColorArray()
	var painted_shift: int = -1
	## Les pixels allumés (indices dans spots), et l'image qui les porte.
	var lit: PackedInt32Array = PackedInt32Array()
	var image: Image = null
	var texture: ImageTexture = null

	## Une nappe neuve sur les mêmes données (zone, volutes, pixels d'eau : partagées, jamais modifiées),
	## sans brume peinte.
	func fresh_copy() -> MistSheet:
		var copy := MistSheet.new()
		copy.zone = zone
		copy.speed = speed
		copy.start = start
		copy.waves = waves
		copy.spots = spots
		copy.strengths = strengths
		copy.thresholds = thresholds
		copy.colors = colors
		return copy


## Les pixels où l'ambiance peut dessiner (un octet par pixel de l'écran), calculés une fois.
static var _allowed: PackedByteArray = PackedByteArray()
## Les lucioles et les nappes de chaque terrain, tirées une fois : la graine est fixe, elles sont les
## mêmes à chaque partie, et les calculer coûte plusieurs dizaines de millisecondes (une saccade au
## début de la transition d'une nouvelle partie). Clé : dossier des images + id du terrain ; valeur :
## [Array[Firefly], Array[MistSheet]], des modèles jamais peints.
static var _built_terrains: Dictionary[String, Array] = {}

var _screen: MatchScreen
var _rng := RandomNumberGenerator.new()
var _terrain_id: String = ""
## Les lucioles et les nappes ne se créent qu'à la première image animée : rien à l'échelle de temps 0.
var _built: bool = false
var _fireflies: Array[Firefly] = []
var _sheets: Array[MistSheet] = []
var _time: float = 0.0
## Le palier et le pixel de chaque luciole dessinés, et leurs pixels.
var _firefly_state: PackedInt32Array = PackedInt32Array()
var _firefly_pixels: Dictionary[Vector2i, Color] = {}


## `screen` donne l'échelle de temps (sa file d'animations) ; null : toujours animée (les tests).
func _init(screen: MatchScreen = null) -> void:
	_screen = screen
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## L'ambiance de ce terrain (aucune pour un terrain qui n'en a pas), depuis le début : les mêmes
## lucioles et les mêmes nappes à chaque partie (ParticleSettings.SEED).
func show_terrain(terrain_id: String) -> void:
	_terrain_id = terrain_id
	_built = false
	_time = 0.0
	_fireflies.clear()
	_sheets.clear()
	_firefly_state = PackedInt32Array()
	_firefly_pixels.clear()
	queue_redraw()


## Fait vivre l'ambiance ce temps (secondes). Appelée à chaque image ; les tests l'appellent eux-mêmes.
func advance(seconds: float) -> void:
	if not _built:
		_build()
	_time += seconds
	var changed: bool = false
	for sheet: MistSheet in _sheets:
		var shift: int = mist_shift(sheet, _time)
		if shift != sheet.painted_shift:
			_paint_sheet(sheet, shift)
			changed = true
	var state: PackedInt32Array = _current_firefly_state()
	if state != _firefly_state:
		_firefly_state = state
		_firefly_pixels = _compute_firefly_pixels()
		changed = true
	if changed:
		queue_redraw()


func fireflies() -> Array[Firefly]:
	return _fireflies.duplicate()


func mist_sheets() -> Array[MistSheet]:
	return _sheets.duplicate()


## Les pixels dessinés en ce moment, et leur couleur (pour les tests et les captures).
func drawn_pixels() -> Dictionary[Vector2i, Color]:
	var pixels: Dictionary[Vector2i, Color] = {}
	for sheet: MistSheet in _sheets:
		for index: int in sheet.lit:
			pixels[sheet.zone.position + sheet.spots[index]] = sheet.colors[index]
	pixels.merge(_firefly_pixels, true)
	return pixels


## L'ambiance peut-elle dessiner sur ce pixel ?
static func allows(pixel: Vector2i) -> bool:
	var screen: Vector2i = ScreenLayout.SCREEN_SIZE
	if pixel.x < 0 or pixel.y < 0 or pixel.x >= screen.x or pixel.y >= screen.y:
		return false
	if _allowed.is_empty():
		var cleared: Array[Rect2i] = ParticleSettings.AMBIENCE_EXCLUDED.duplicate()
		cleared.append_array(ProtectedArea.rects())
		_allowed = ProtectedArea.mask_of([ParticleSettings.AMBIENCE_AREA], cleared)
	return _allowed[pixel.y * screen.x + pixel.x] != 0


## Le centre de cette luciole à cet instant, au pixel.
static func firefly_center(firefly: Firefly, time: float) -> Vector2i:
	var amplitude: float = ParticleSettings.FIREFLY_WANDER_PIXELS
	var drift := Vector2(
		amplitude * sin(TAU * firefly.wander_hertz.x * time + firefly.wander_phase.x),
		amplitude * sin(TAU * firefly.wander_hertz.y * time + firefly.wander_phase.y)
	)
	return firefly.anchor + Vector2i(roundi(drift.x), roundi(drift.y))


## Le palier de cette luciole à cet instant (l'image de luciole.png), ou -1 : éteinte.
static func firefly_step(firefly: Firefly, time: float) -> int:
	var lit_time: float = firefly.period * ParticleSettings.FIREFLY_LIT_PART
	var in_period: float = fposmod(time + firefly.offset, firefly.period)
	if in_period >= lit_time:
		return -1
	var steps: Array[int] = ParticleSettings.FIREFLY_STEPS
	return steps[mini(int(in_period / lit_time * steps.size()), steps.size() - 1)]


## De combien de pixels les volutes de cette nappe ont glissé vers la droite à cet instant (modulo leur
## période : elles se répètent).
static func mist_shift(sheet: MistSheet, time: float) -> int:
	return posmod(floori(sheet.start + sheet.speed * time), ParticleSettings.MIST_WAVE_PERIOD)


func _process(delta: float) -> void:
	if _is_instant():
		if _built:
			show_terrain(_terrain_id)
		return
	advance(delta)


func _draw() -> void:
	for sheet: MistSheet in _sheets:
		if sheet.texture != null and not sheet.lit.is_empty():
			draw_texture(sheet.texture, Vector2(sheet.zone.position))
	for pixel: Vector2i in _firefly_pixels:
		draw_rect(Rect2(Vector2(pixel), Vector2.ONE), _firefly_pixels[pixel])


func _is_instant() -> bool:
	if _screen == null:
		return false
	var queue: AnimationQueue = _screen.animation_queue()
	return queue == null or queue.is_instant()


## Les lucioles et les nappes du terrain : tirées une fois par terrain (_built_terrains), chaque nappe
## repart sans brume peinte.
func _build() -> void:
	_built = true
	var key: String = ImageLibrary.root + _terrain_id
	if not _built_terrains.has(key):
		_built_terrains[key] = _roll_terrain()
	var built: Array = _built_terrains[key]
	_fireflies.assign(built[0])
	for model: MistSheet in built[1]:
		_sheets.append(model.fresh_copy())


## Les lucioles et les nappes du terrain, tirées de la graine : [Array[Firefly], Array[MistSheet]].
func _roll_terrain() -> Array:
	_rng.seed = ParticleSettings.SEED
	var rolled_fireflies: Array[Firefly] = []
	for index: int in ParticleSettings.AMBIENCE_FIREFLIES.get(_terrain_id, 0):
		var firefly: Firefly = _new_firefly()
		if firefly != null:
			rolled_fireflies.append(firefly)
	var rolled_sheets: Array[MistSheet] = []
	var zones: Array = ParticleSettings.AMBIENCE_MIST.get(_terrain_id, [])
	var backdrop: Image = ParticleSprites.image_at("decors/%s.png" % _terrain_id) if not zones.is_empty() else null
	if backdrop != null:
		backdrop.convert(Image.FORMAT_RGBA8)
		for zone: Rect2i in zones:
			rolled_sheets.append(_new_sheet(zone, backdrop))
	return [rolled_fireflies, rolled_sheets]


func _current_firefly_state() -> PackedInt32Array:
	var state := PackedInt32Array()
	for firefly: Firefly in _fireflies:
		var center: Vector2i = firefly_center(firefly, _time)
		state.append_array([center.x, center.y, firefly_step(firefly, _time)])
	return state


func _compute_firefly_pixels() -> Dictionary[Vector2i, Color]:
	var pixels: Dictionary[Vector2i, Color] = {}
	for firefly: Firefly in _fireflies:
		var step: int = firefly_step(firefly, _time)
		if step < 0:
			continue
		var frame: ParticleSprites.Frame = ParticleSprites.frame(
			ParticleSettings.FIREFLY_SHEET, ParticleSettings.FIREFLY_FRAME_SIZE, step
		)
		var corner: Vector2i = firefly_center(firefly, _time) - frame.size / 2
		for index: int in frame.offsets.size():
			var pixel: Vector2i = corner + frame.offsets[index]
			if allows(pixel):
				pixels[pixel] = frame.colors[index]
	return pixels


## Peint la brume de cette nappe, ses volutes glissées de ce nombre de pixels : un pixel d'eau
## s'éclaircit quand l'épaisseur de la nappe sur lui atteint son seuil de trame (de 1 à 16 seizièmes :
## une épaisseur nulle n'allume rien).
func _paint_sheet(sheet: MistSheet, shift: int) -> void:
	sheet.painted_shift = shift
	var period: int = ParticleSettings.MIST_WAVE_PERIOD
	var lit := PackedInt32Array()
	for index: int in sheet.spots.size():
		var spot: Vector2i = sheet.spots[index]
		var wave: float = sheet.waves[spot.y * period + posmod(spot.x - shift, period)]
		if sheet.thresholds[index] + 1 <= sheet.strengths[index] * wave:
			lit.append(index)
	if lit == sheet.lit:
		return
	sheet.lit = lit
	if sheet.image == null:
		sheet.image = Image.create(sheet.zone.size.x, sheet.zone.size.y, false, Image.FORMAT_RGBA8)
	sheet.image.fill(Color(0, 0, 0, 0))
	for index: int in lit:
		sheet.image.set_pixelv(sheet.spots[index], sheet.colors[index])
	if sheet.texture == null:
		sheet.texture = ImageTexture.create_from_image(sheet.image)
	else:
		sheet.texture.update(sheet.image)


## Une luciole placée au hasard dans l'ambiance, toute sa dérive comprise ; null si aucune place n'est
## trouvée.
func _new_firefly() -> Firefly:
	var reach: int = ceili(ParticleSettings.FIREFLY_WANDER_PIXELS) + ParticleSettings.FIREFLY_FRAME_SIZE.x / 2
	var area: Rect2i = ParticleSettings.AMBIENCE_AREA
	for attempt: int in ParticleSettings.FIREFLY_PLACE_TRIES:
		var anchor := Vector2i(_rng.randi_range(area.position.x, area.end.x - 1), _rng.randi_range(area.position.y, area.end.y - 1))
		if not _room_around(anchor, reach):
			continue
		var firefly := Firefly.new()
		firefly.anchor = anchor
		firefly.wander_hertz = Vector2(
			_rng.randf_range(ParticleSettings.FIREFLY_WANDER_HERTZ_MIN, ParticleSettings.FIREFLY_WANDER_HERTZ_MAX),
			_rng.randf_range(ParticleSettings.FIREFLY_WANDER_HERTZ_MIN, ParticleSettings.FIREFLY_WANDER_HERTZ_MAX)
		)
		firefly.wander_phase = Vector2(_rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU))
		firefly.period = _rng.randf_range(ParticleSettings.FIREFLY_PERIOD_MIN, ParticleSettings.FIREFLY_PERIOD_MAX)
		firefly.offset = _rng.randf_range(0.0, firefly.period)
		return firefly
	return null


## Tout le carré autour de ce pixel (sa dérive et sa lueur) est-il permis à l'ambiance ?
static func _room_around(center: Vector2i, reach: int) -> bool:
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			if not allows(center + Vector2i(x, y)):
				return false
	return true


## Une nappe de brume dans cette zone du décor : ses volutes, et les pixels d'eau où elle se pose.
func _new_sheet(zone: Rect2i, backdrop: Image) -> MistSheet:
	var sheet := MistSheet.new()
	sheet.zone = zone
	sheet.speed = _rng.randf_range(ParticleSettings.MIST_SPEED_MIN, ParticleSettings.MIST_SPEED_MAX)
	sheet.start = _rng.randf_range(0.0, ParticleSettings.MIST_WAVE_PERIOD)
	sheet.waves = _new_waves(zone.size.y)
	var fades: PackedInt32Array = _distances_to_forbidden(zone)
	var levels: int = ParticleSettings.MIST_BAYER.size()
	var bayer_size: int = ParticleSettings.MIST_BAYER_SIZE
	var half := Vector2(zone.size) / 2.0
	for y: int in zone.size.y:
		var v: float = (y + 0.5 - half.y) / half.y
		for x: int in zone.size.x:
			var pixel: Vector2i = zone.position + Vector2i(x, y)
			var fade: float = float(fades[y * zone.size.x + x]) / ParticleSettings.MIST_EDGE_FADE
			if fade <= 0.0 or not Rect2i(Vector2i.ZERO, backdrop.get_size()).has_point(pixel - ScreenLayout.BACKDROP_POSITION):
				continue
			var water: Color = backdrop.get_pixelv(pixel - ScreenLayout.BACKDROP_POSITION)
			var lighter: Variant = ParticleSettings.MIST_LIGHTER.get(Color8(water.r8, water.g8, water.b8))
			if lighter == null:
				continue
			var u: float = (x + 0.5 - half.x) / half.x
			var swell: float = sqrt((1.0 - u * u) * (1.0 - v * v))
			var strength: float = swell * fade * ParticleSettings.MIST_MAX_DENSITY * levels
			sheet.spots.append(Vector2i(x, y))
			sheet.strengths.append(strength)
			sheet.thresholds.append(ParticleSettings.MIST_BAYER[(pixel.y % bayer_size) * bayer_size + pixel.x % bayer_size])
			sheet.colors.append(lighter)
	return sheet


## Les volutes d'une nappe de cette hauteur : leur épaisseur (0 à 1) pour chaque colonne de leur période
## et chaque rangée. Des traînées horizontales qui ondulent, coupées par endroits ; leurs phases sont
## tirées au hasard.
func _new_waves(height: int) -> PackedFloat32Array:
	var period: int = ParticleSettings.MIST_WAVE_PERIOD
	var bend_phase: float = _rng.randf_range(0.0, TAU)
	var break_phase: float = _rng.randf_range(0.0, TAU)
	var waves := PackedFloat32Array()
	waves.resize(period * height)
	for x: int in period:
		var along: float = TAU * x / period
		var bend: float = ParticleSettings.MIST_STREAK_BEND * sin(along + bend_phase)
		var unbroken: float = 0.5 + 0.5 * sin(ParticleSettings.MIST_STREAK_BREAKS * along + break_phase)
		for y: int in height:
			var across: float = 0.5 + 0.5 * sin(TAU * y / ParticleSettings.MIST_STREAK_ROWS + bend)
			var floor_part: float = ParticleSettings.MIST_WAVE_FLOOR
			waves[y * period + x] = maxf(0.0, (across * unbroken - floor_part) / (1.0 - floor_part))
	return waves


## Pour chaque pixel de cette zone, sa distance (en pas de pixel, au plus MIST_EDGE_FADE) au pixel le
## plus proche interdit à l'ambiance ; hors de la zone, tout est permis (la nappe s'y efface déjà).
static func _distances_to_forbidden(zone: Rect2i) -> PackedInt32Array:
	var width: int = zone.size.x
	var height: int = zone.size.y
	var far: int = ParticleSettings.MIST_EDGE_FADE
	var distances := PackedInt32Array()
	distances.resize(width * height)
	for y: int in height:
		for x: int in width:
			distances[y * width + x] = far if allows(zone.position + Vector2i(x, y)) else 0
	for y: int in height:
		for x: int in width:
			var index: int = y * width + x
			if x > 0:
				distances[index] = mini(distances[index], distances[index - 1] + 1)
			if y > 0:
				distances[index] = mini(distances[index], distances[index - width] + 1)
	for y: int in range(height - 1, -1, -1):
		for x: int in range(width - 1, -1, -1):
			var index: int = y * width + x
			if x < width - 1:
				distances[index] = mini(distances[index], distances[index + 1] + 1)
			if y < height - 1:
				distances[index] = mini(distances[index], distances[index + width] + 1)
	return distances
