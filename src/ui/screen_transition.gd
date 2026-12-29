class_name ScreenTransition
extends Control
## Les transitions entre les écrans (T19) : l'avant-combat qui laisse place au match, le match qui laisse
## place à la fenêtre de fin, une nouvelle partie qui commence.
##
## Juste avant le changement, l'écran est capturé tel que le joueur le voit ; l'écran change aussitôt
## dessous, et la capture, posée par-dessus tout, se défait par blocs carrés alignés sur la grille des
## pixels (ParticleSettings.TRANSITION_BLOCK), en quelques paliers (TRANSITION_STEPS), selon une
## diagonale tramée du haut à gauche vers le bas à droite. Pas de fondu : chaque pixel est l'ancien ou le
## nouveau.
##
## Le changement d'écran reste donc instantané et synchrone : le match se lance, la fenêtre de fin
## s'ouvre, sans rien attendre ; la transition n'est qu'une image par-dessus. Pendant qu'elle se défait,
## elle arrête toutes les entrées (souris et clavier). Une durée nulle (l'échelle de temps 0 des tests),
## ou une capture impossible (en headless), et il n'y a pas de transition du tout.

## Prend l'image de l'écran : func() -> Image. Les tests la remplacent.
var snapshot_source: Callable = _grab_screen

## La capture, et ce qu'il en reste au palier affiché.
var _snapshot: Image = null
var _shown: Image = null
var _texture: ImageTexture = null
var _duration: float = 0.0
var _elapsed: float = 0.0
var _step: int = -1
## Le palier où chaque bloc disparaît (de 1 à TRANSITION_STEPS), bloc par bloc, ligne après ligne.
var _block_steps: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	_block_steps = block_steps()


## Capture l'écran et le défait en ce temps (déjà à l'échelle de temps). À appeler juste avant de
## changer l'écran. Rien pour une durée nulle, ou si la capture est impossible.
func dissolve(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var shot: Image = snapshot_source.call()
	if shot == null or shot.is_empty():
		return
	var snapshot: Image = shot.duplicate() as Image
	snapshot.convert(Image.FORMAT_RGBA8)
	if snapshot.get_size() != ScreenLayout.SCREEN_SIZE:
		snapshot.resize(ScreenLayout.SCREEN_SIZE.x, ScreenLayout.SCREEN_SIZE.y, Image.INTERPOLATE_NEAREST)
	_snapshot = snapshot
	_shown = snapshot.duplicate() as Image
	_texture = null
	_duration = seconds
	_elapsed = 0.0
	_step = -1
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)
	_show_step(0)


func is_active() -> bool:
	return _snapshot != null


## Arrête la transition tout de suite : plus rien n'est dessiné, les entrées passent.
func clear() -> void:
	_snapshot = null
	_shown = null
	_texture = null
	_step = -1
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	queue_redraw()


## Fait avancer la transition de ce temps. Appelée à chaque image ; les tests l'appellent eux-mêmes.
func advance(seconds: float) -> void:
	if not is_active():
		return
	_elapsed += seconds
	if _elapsed >= _duration:
		clear()
		return
	_show_step(int(_elapsed / _duration * ParticleSettings.TRANSITION_STEPS))


## Le palier affiché (0 : la capture entière), ou -1 sans transition.
func step() -> int:
	return _step


## Ce qui reste de la capture au palier affiché : ses pixels encore là, transparents ailleurs ; null
## sans transition.
func shown_image() -> Image:
	return _shown


## Le palier où chaque bloc de la capture disparaît, de 1 à TRANSITION_STEPS, bloc par bloc (ligne après
## ligne de blocs) : d'abord le haut à gauche, puis en diagonale, chaque palier tramé par une matrice de
## Bayer.
static func block_steps() -> PackedInt32Array:
	var block: int = ParticleSettings.TRANSITION_BLOCK
	var columns: int = ceili(float(ScreenLayout.SCREEN_SIZE.x) / block)
	var rows: int = ceili(float(ScreenLayout.SCREEN_SIZE.y) / block)
	var bayer: Array[int] = ParticleSettings.MIST_BAYER
	var bayer_size: int = ParticleSettings.MIST_BAYER_SIZE
	var sweep: float = ParticleSettings.TRANSITION_SWEEP_PART
	var steps := PackedInt32Array()
	for row: int in rows:
		for column: int in columns:
			var diagonal: float = float(row + column) / maxi(rows + columns - 2, 1)
			var dither: float = (bayer[(row % bayer_size) * bayer_size + column % bayer_size] + 0.5) / bayer.size()
			var order: float = sweep * diagonal + (1.0 - sweep) * dither
			steps.append(clampi(floori(order * ParticleSettings.TRANSITION_STEPS) + 1, 1, ParticleSettings.TRANSITION_STEPS))
	return steps


func _process(delta: float) -> void:
	advance(delta)


## Pendant la transition, aucune entrée ne passe : ni clic, ni touche (ce nœud est le dernier de l'écran,
## il reçoit les entrées le premier).
func _input(_event: InputEvent) -> void:
	if is_active():
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if _texture != null:
		draw_texture(_texture, Vector2.ZERO)


## Les blocs dont le palier est passé disparaissent de la capture affichée (ceux des paliers sautés par
## une image lente aussi).
func _show_step(new_step: int) -> void:
	if new_step == _step:
		return
	var old_step: int = _step
	_step = new_step
	var block: int = ParticleSettings.TRANSITION_BLOCK
	var columns: int = ceili(float(ScreenLayout.SCREEN_SIZE.x) / block)
	for index: int in _block_steps.size():
		if _block_steps[index] > old_step and _block_steps[index] <= new_step:
			var corner := Vector2i(index % columns, index / columns) * block
			_shown.fill_rect(Rect2i(corner, Vector2i(block, block)), Color(0, 0, 0, 0))
	if _texture == null:
		_texture = ImageTexture.create_from_image(_shown)
	else:
		_texture.update(_shown)
	queue_redraw()


## L'image de l'écran, telle que le joueur la voit (640×360) ; null si impossible (en headless).
func _grab_screen() -> Image:
	var viewport: Viewport = get_viewport()
	if viewport == null or DisplayServer.get_name() == "headless":
		return null
	return viewport.get_texture().get_image()
