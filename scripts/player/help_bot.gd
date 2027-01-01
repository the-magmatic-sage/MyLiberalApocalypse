class_name HelpBot
extends Node3D
## John's drone. Circles him and shoots the nearest zombie by itself.

signal fired(from: Vector2, to: Vector2)

var swarm: Swarm
var boosts: Boosts

var _row: Dictionary
var _wait := 0.0
var _turn := 0.0


func _init(row: Dictionary) -> void:
	_row = row


func _ready() -> void:
	# Ignores the player's turning, so it does not swing around with the mouse.
	top_level = true
	add_child(Shapes.bot())


func step(delta: float, owner_at: Vector2) -> void:
	_turn += delta * 2.0
	var at := owner_at + Vector2.from_angle(_turn) * 1.5
	position = Vector3(at.x, 1.9, at.y)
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
	fired.emit(at, swarm.damage_ray(at, direction, float(_row["range"]) + 1.0,
		boosts.raised(float(_row["damage"]), "damage"), 1.0, 1))
