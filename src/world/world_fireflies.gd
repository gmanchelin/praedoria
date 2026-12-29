class_name WorldFireflies
extends Node2D
## Les lucioles d'une carte : celles du Marécage (TerrainAmbience), semées sur toute la carte. Sur la grille,
## aux couleurs de la palette.

const SEED: int = 7

var _fireflies: Array[TerrainAmbience.Firefly] = []
var _time: float = 0.0


func show_map(map: WorldMap) -> void:
	_fireflies.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for index: int in WorldSettings.FIREFLIES.get(map.id, 0):
		var firefly := TerrainAmbience.Firefly.new()
		firefly.anchor = Vector2i(
			rng.randi_range(0, map.size.x * WorldSettings.TILE), rng.randi_range(0, map.size.y * WorldSettings.TILE)
		)
		firefly.wander_hertz = Vector2(
			rng.randf_range(ParticleSettings.FIREFLY_WANDER_HERTZ_MIN, ParticleSettings.FIREFLY_WANDER_HERTZ_MAX),
			rng.randf_range(ParticleSettings.FIREFLY_WANDER_HERTZ_MIN, ParticleSettings.FIREFLY_WANDER_HERTZ_MAX)
		)
		firefly.wander_phase = Vector2(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
		firefly.period = rng.randf_range(ParticleSettings.FIREFLY_PERIOD_MIN, ParticleSettings.FIREFLY_PERIOD_MAX)
		firefly.offset = rng.randf_range(0.0, firefly.period)
		_fireflies.append(firefly)
	queue_redraw()


func advance(seconds: float) -> void:
	if not _fireflies.is_empty():
		_time += seconds
		queue_redraw()


func _draw() -> void:
	for firefly: TerrainAmbience.Firefly in _fireflies:
		var lit: int = TerrainAmbience.firefly_step(firefly, _time)
		if lit < 0:
			continue
		var frame: ParticleSprites.Frame = ParticleSprites.frame(
			ParticleSettings.FIREFLY_SHEET, ParticleSettings.FIREFLY_FRAME_SIZE, lit
		)
		var corner: Vector2i = TerrainAmbience.firefly_center(firefly, _time) - frame.size / 2
		for index: int in frame.offsets.size():
			draw_rect(Rect2(Vector2(corner + frame.offsets[index]), Vector2.ONE), frame.colors[index])
