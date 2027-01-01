class_name Companion
extends Node3D
## A helper that circles the hero and shoots the nearest zombie by itself.

signal fired(from: Vector2, to: Vector2)

var swarm: Swarm
var boosts: Boosts
var active := false:
	set(value):
		active = value
		visible = value

var _row: Dictionary
var _wait := 0.0
var _turn := 0.0


func _init(row: Dictionary, start_turn := 0.0) -> void:
	_row = row
	_turn = start_turn
	active = bool(row["always"])


func _ready() -> void:
	# Ignores the hero's turning, so it does not swing around with the mouse.
	top_level = true
	add_child(Shapes.companion(_row["figure"]))


func step(delta: float, owner_at: Vector2) -> void:
	if not active:
		return
	_turn += delta * 2.0
	var at := owner_at + Vector2.from_angle(_turn) * 1.5
	position = Vector3(at.x, float(_row["height"]), at.y)
	_wait -= delta
	if _wait > 0.0:
		return
	var nearest := -1
	for i in swarm.query_circle(at, float(_row["range"])):
		if nearest < 0 or swarm.position_of(i).distance_squared_to(at) < swarm.position_of(nearest).distance_squared_to(at):
			nearest = i
	if nearest < 0:
		return
	_wait = 1.0 / boosts.raised(1.0 / float(_row["every"]), "fire_rate")
	var direction := (swarm.position_of(nearest) - at).normalized()
	rotation.y = atan2(direction.x, direction.y)
	fired.emit(at, swarm.damage_ray(at, direction, float(_row["range"]) + 1.0,
		boosts.raised(float(_row["damage"]), "damage"), 1.0, 1))
