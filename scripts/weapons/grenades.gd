class_name Grenades
extends Node3D
## Grenades in the air. Each flies in a low arc and goes off at the first zombie or boss, a wall, or the end of its range.

signal burst(at: Vector2, stats: Dictionary)
## Called many times on the way, for the smoke trail.
signal passed(at: Vector3)

const MOST := 8
const SPEED := 17.0
const PEAK := 1.3
const TOUCH := 0.65
const PARTS := preload("res://assets/weapons/parts.glb")


class Shot:
	var from := Vector2.ZERO
	var along := Vector2.ZERO
	var gone := 0.0
	var reach := 0.0
	var stats: Dictionary
	var view: MeshInstance3D


var _swarm: Swarm
var _shots: Array[Shot] = []
var _next := 0


func _init(swarm: Swarm) -> void:
	_swarm = swarm
	var all := PARTS.instantiate()
	var shape := (all.find_child("grenade", true, false) as MeshInstance3D).mesh
	all.free()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("b6e03a")
	paint.emission_enabled = true
	paint.emission = Color("5f8a2c")
	for i in MOST:
		var shot := Shot.new()
		shot.view = MeshInstance3D.new()
		shot.view.mesh = shape
		shot.view.material_override = paint
		shot.view.scale = Vector3.ONE * 2.0
		shot.view.visible = false
		add_child(shot.view)
		_shots.append(shot)


func lob(from: Vector2, along: Vector2, stats: Dictionary) -> void:
	var shot := _shots[_next]
	_next = (_next + 1) % MOST
	shot.from = from
	shot.along = along
	shot.gone = 0.0
	shot.reach = maxf(0.1, _swarm.nav.shot_length(from, along, float(stats["range"])))
	shot.stats = stats
	shot.view.visible = true


func clear() -> void:
	for shot in _shots:
		shot.view.visible = false


func flying() -> int:
	return _shots.filter(func(shot: Shot) -> bool: return shot.view.visible).size()


func _physics_process(delta: float) -> void:
	for shot in _shots:
		if not shot.view.visible:
			continue
		shot.gone = minf(shot.reach, shot.gone + SPEED * delta)
		var at := shot.from + shot.along * shot.gone
		var share := shot.gone / shot.reach
		shot.view.position = Vector3(at.x, 1.2 * (1.0 - share) + PEAK * 4.0 * share * (1.0 - share) * 0.5 + 0.1, at.y)
		shot.view.rotation = Vector3(shot.gone * 1.4, atan2(shot.along.x, shot.along.y), 0)
		passed.emit(shot.view.position)
		var wall := maxf(absf(at.x), absf(at.y)) >= _swarm.half_size
		if share >= 1.0 or wall or not _swarm.query_circle(at, TOUCH).is_empty() or not Foe.in_arc(_swarm.foes, at, shot.along, PI, TOUCH).is_empty():
			shot.view.visible = false
			burst.emit(at, shot.stats)
