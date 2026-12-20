class_name ParticleLayer
extends Control
## Les particules du combat (T19) : des plumes quand un Oiseau est blessé ou tué, des bulles vertes quand
## le poison frappe ou prend, et de loin en loin une petite bulle sur une créature empoisonnée au repos.
##
## Elles partent des moments de la file d'animations (AnimationQueue.moment_reached, on_moment), jamais
## des événements du moteur : le moteur résout tout d'un coup, l'image suit la file.
##
## Les deux critères du ticket, par construction :
## - **Sur la grille** : chaque particule est l'image d'une planche (ParticleSprites) posée à un pixel
##   entier (Particle.pixel_center arrondit), dessinée pixel par pixel en carrés de 1×1 ; ni rotation (une
##   plume qui se balance change d'image), ni agrandissement, ni filtre, ni transparence partielle.
## - **Ne cache rien** : le calque est au-dessus du plateau et des mains, mais sous les animations (les
##   cartes qui volent, la carte touchée qui tremble, les chiffres qui montent) et sous le panneau de
##   droite et les fenêtres ; et il saute chaque pixel d'une zone protégée (ProtectedArea : les cases,
##   les stats, les statuts, les compteurs, les textes). Les plumes naissent donc à côté de la carte
##   touchée, les bulles quand son éclair est passé.
##
## À l'échelle de temps 0 (les tests de l'écran), rien ne naît : le calque ne coûte rien.

var _screen: MatchScreen
var _rng := RandomNumberGenerator.new()
var _particles: Array[Particle] = []
## Le temps depuis la dernière chance des bulles au repos.
var _rest_clock: float = 0.0
## Ce que _draw dessine : chaque pixel et sa couleur.
var _drawn: Dictionary[Vector2i, Color] = {}


func _init(screen: MatchScreen) -> void:
	_screen = screen
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = ParticleSettings.SEED


## Plus aucune particule (une nouvelle partie) ; l'aléatoire repart de sa graine.
func clear() -> void:
	_particles.clear()
	_rest_clock = 0.0
	_rng.seed = ParticleSettings.SEED
	_refresh()


## Un moment des animations : les particules qu'il fait naître.
func on_moment(moment: AnimationMoment) -> void:
	if _is_instant():
		return
	match moment.name:
		AnimationMoment.IMPACT:
			if moment.amount > 0 and has_feathers(moment.card):
				_spawn_feathers(moment.rect, ParticleSettings.FEATHERS_ON_HIT)
		AnimationMoment.DEATH_START:
			if has_feathers(moment.card):
				_spawn_feathers(moment.rect, ParticleSettings.FEATHERS_ON_DEATH)
		AnimationMoment.POISON_TICK:
			_spawn_bubbles(moment.rect, ParticleSettings.POISON_TICK_BUBBLES, ParticleSettings.POISON_TICK_DELAY)
		AnimationMoment.STATUS_APPLIED:
			if moment.event == &"entity_poisoned":
				_spawn_bubbles(moment.rect, ParticleSettings.POISON_APPLIED_BUBBLES, ParticleSettings.POISON_APPLIED_DELAY)


## Cette carte perd-elle des plumes quand elle est touchée (un Oiseau) ?
static func has_feathers(card: CardInstance) -> bool:
	return card != null and ParticleSettings.FEATHER_RACES.has(card.data.race)


## Fait vivre les particules ce temps (en secondes du jeu) : elles bougent, les mortes disparaissent, les
## créatures empoisonnées au repos ont leur chance de bulle. Appelée à chaque image ; les tests
## l'appellent eux-mêmes.
func advance(seconds: float) -> void:
	_rest_clock += seconds
	while _rest_clock >= ParticleSettings.REST_BUBBLE_SECONDS:
		_rest_clock -= ParticleSettings.REST_BUBBLE_SECONDS
		_spawn_rest_bubbles()
	var alive: Array[Particle] = []
	for particle: Particle in _particles:
		particle.age += seconds
		if not particle.is_dead():
			alive.append(particle)
	_particles = alive
	_refresh()


## Les particules vivantes (attente comprise).
func particles() -> Array[Particle]:
	return _particles.duplicate()


## Les pixels que le calque dessine en ce moment, et leur couleur (pour les tests et les captures).
func drawn_pixels() -> Dictionary[Vector2i, Color]:
	return _drawn.duplicate()


## Les pixels qu'une particule dessinerait sans les zones protégées : l'image de sa planche à son pixel.
static func sprite_pixels(particle: Particle) -> Dictionary[Vector2i, Color]:
	var pixels: Dictionary[Vector2i, Color] = {}
	if not particle.is_visible_now():
		return pixels
	var frame: ParticleSprites.Frame = _frame_of(particle)
	var corner: Vector2i = particle.top_left(frame.size)
	for index: int in frame.offsets.size():
		pixels[corner + frame.offsets[index]] = frame.colors[index]
	return pixels


func _process(delta: float) -> void:
	if _is_instant():
		if not _particles.is_empty():
			clear()
		return
	# L'échelle de temps multiplie les durées : à 0,5, tout va deux fois plus vite.
	advance(delta / _screen.animation_queue().time_scale)


func _draw() -> void:
	for pixel: Vector2i in _drawn:
		draw_rect(Rect2(Vector2(pixel), Vector2.ONE), _drawn[pixel])


func _is_instant() -> bool:
	var queue: AnimationQueue = _screen.animation_queue()
	return queue == null or queue.is_instant()


## Recalcule les pixels à dessiner, hors des zones protégées ; redessine s'ils ont changé.
func _refresh() -> void:
	var pixels: Dictionary[Vector2i, Color] = {}
	for particle: Particle in _particles:
		var sprite: Dictionary[Vector2i, Color] = sprite_pixels(particle)
		for pixel: Vector2i in sprite:
			if not ProtectedArea.is_protected(pixel):
				pixels[pixel] = sprite[pixel]
	if pixels != _drawn:
		_drawn = pixels
		queue_redraw()


static func _frame_of(particle: Particle) -> ParticleSprites.Frame:
	if particle.kind == Particle.Kind.FEATHER:
		return ParticleSprites.frame(
			ParticleSettings.FEATHER_SHEET, ParticleSettings.FEATHER_FRAME_SIZE, particle.frame_index(), particle.row
		)
	return ParticleSprites.frame(ParticleSettings.BUBBLE_SHEET, ParticleSettings.BUBBLE_FRAME_SIZE, particle.frame_index())


# --- Naissances -------------------------------------------------------------------------------------------


## Des plumes de part et d'autre de la carte touchée (`card_rect` : la carte à l'écran, 40×56 debout ou
## 56×40 couchée), qui partent vers l'extérieur et vers le haut.
func _spawn_feathers(card_rect: Rect2i, count: int) -> void:
	for index: int in count:
		var side: int = -1 if index % 2 == 0 else 1
		var x: float = card_rect.position.x - ParticleSettings.FEATHER_EDGE_GAP if side < 0 else card_rect.end.x + ParticleSettings.FEATHER_EDGE_GAP
		var y: float = card_rect.position.y + _rng.randi_range(ParticleSettings.FEATHER_SPAWN_TOP, ParticleSettings.FEATHER_SPAWN_BOTTOM)
		var particle := Particle.new()
		particle.kind = Particle.Kind.FEATHER
		particle.origin = Vector2(x, y)
		particle.velocity = Vector2(
			side * _rng.randf_range(ParticleSettings.FEATHER_OUT_SPEED_MIN, ParticleSettings.FEATHER_OUT_SPEED_MAX),
			-_rng.randf_range(ParticleSettings.FEATHER_UP_SPEED_MIN, ParticleSettings.FEATHER_UP_SPEED_MAX)
		)
		particle.life = _rng.randf_range(ParticleSettings.FEATHER_LIFE_MIN, ParticleSettings.FEATHER_LIFE_MAX)
		particle.sway_pixels = ParticleSettings.FEATHER_SWAY_PIXELS
		particle.sway_hertz = _rng.randf_range(ParticleSettings.FEATHER_SWAY_HERTZ_MIN, ParticleSettings.FEATHER_SWAY_HERTZ_MAX)
		particle.sway_phase = _rng.randf_range(0.0, TAU)
		var steel: bool = _rng.randf() < ParticleSettings.STEEL_FEATHER_PART
		particle.row = ParticleSettings.STEEL_PLUMAGE if steel else ParticleSettings.RUSSET_PLUMAGE
		_add(particle)


## Des bulles qui montent de l'illustration de la carte, après `delay`, chacune à son tour.
func _spawn_bubbles(card_rect: Rect2i, count: int, delay: float) -> void:
	for index: int in count:
		var particle: Particle = _new_bubble(card_rect)
		particle.velocity = Vector2(0.0, -_rng.randf_range(ParticleSettings.BUBBLE_RISE_MIN, ParticleSettings.BUBBLE_RISE_MAX))
		particle.life = _rng.randf_range(ParticleSettings.BUBBLE_LIFE_MIN, ParticleSettings.BUBBLE_LIFE_MAX)
		particle.delay = delay + ParticleSettings.BUBBLE_SPREAD_SECONDS * index / maxi(count - 1, 1)
		var big: bool = _rng.randf() < ParticleSettings.BIG_BUBBLE_PART
		particle.bubble_frame = ParticleSettings.BUBBLE_BIG if big else ParticleSettings.BUBBLE_SMALL
		_add(particle)


## Au repos, chaque créature empoisonnée affichée sur le plateau a sa chance de lâcher une petite bulle.
func _spawn_rest_bubbles() -> void:
	for card_rect: Rect2i in _poisoned_card_rects():
		if _rng.randf() >= ParticleSettings.REST_BUBBLE_CHANCE:
			continue
		var particle: Particle = _new_bubble(card_rect)
		particle.velocity = Vector2(0.0, -ParticleSettings.REST_BUBBLE_RISE)
		particle.life = ParticleSettings.REST_BUBBLE_LIFE
		_add(particle)


## Une bulle naît dans l'illustration de la carte : debout, ou couchée (T20), où l'illustration a tourné
## avec elle.
func _new_bubble(card_rect: Rect2i) -> Particle:
	var area: Rect2i = ParticleSettings.BUBBLE_SPAWN_IN_CARD
	if ScreenLayout.is_lying_card(card_rect):
		area = ScreenLayout.in_lying_card(area)
	var particle := Particle.new()
	particle.kind = Particle.Kind.BUBBLE
	particle.origin = Vector2(
		card_rect.position.x + _rng.randi_range(area.position.x, area.end.x - 1),
		card_rect.position.y + _rng.randi_range(area.position.y, area.end.y - 1)
	)
	particle.sway_pixels = ParticleSettings.BUBBLE_WOBBLE_PIXELS
	particle.sway_hertz = _rng.randf_range(ParticleSettings.BUBBLE_WOBBLE_HERTZ_MIN, ParticleSettings.BUBBLE_WOBBLE_HERTZ_MAX)
	particle.sway_phase = _rng.randf_range(0.0, TAU)
	return particle


func _add(particle: Particle) -> void:
	if _particles.size() < ParticleSettings.MAX_PARTICLES:
		_particles.append(particle)


## Les cartes (à l'écran, debout ou couchées) des créatures empoisonnées que montre le plateau : l'image
## affichée, celle de la file pendant les animations.
func _poisoned_card_rects() -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var half: BoardHalf = _screen.board_half(player_index)
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				var view: CardView = half.slot_view(line, slot)
				var face: CardFace = view.face()
				if face != null and face.status_icons.has(CardFace.POISON_ICON) and view.modulate.a > 0.0:
					var drawn: Rect2i = view.card_rect()
					found.append(Rect2i(Vector2i(view.global_position - global_position) + drawn.position, drawn.size))
	return found
