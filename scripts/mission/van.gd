class_name Van
extends Node3D
## The stolen camper van. Drops the hero off, leaves, and comes back at the end of the hold.

const PARKED := 47.0
const AWAY := 75.0

var here := true

var _speed := 0.0


func _init() -> void:
	var mason := Mason.new()
	var cream := Color("efe3c6")
	var teal := Color("4f9a98")
	mason.box(Vector3(0, 0.45, 0), Vector3(2.3, 1.0, 5.0), teal)
	mason.box(Vector3(0, 1.45, 0.3), Vector3(2.2, 1.1, 4.4), cream)
	mason.box(Vector3(0, 2.55, 0.3), Vector3(2.0, 0.3, 4.0), cream.darkened(0.08))
	mason.box(Vector3(0, 1.6, -1.92), Vector3(1.9, 0.75, 0.12), Color("2b3140"))
	for x: float in [-1.12, 1.12]:
		mason.box(Vector3(x, 1.65, 0.5), Vector3(0.08, 0.6, 2.8), Color("2b3140"))
		for z: float in [-1.6, 1.6]:
			mason.box(Vector3(x * 0.95, 0, z), Vector3(0.35, 0.85, 0.85), Color("22222a"))
	mason.box(Vector3(0, 2.85, 0.6), Vector3(1.5, 0.35, 1.8), Color("b5743f"))
	add_child(mason.finish())
	var lamps := Mason.new()
	for x: float in [-0.75, 0.75]:
		lamps.ball(Vector3(x, 0.95, -2.5), Vector3.ONE * 0.22, Color("fff0b0"), 7, 5)
	add_child(lamps.finish(true))
	position = Vector3(0, 0, PARKED)


func step(delta: float) -> void:
	var goal := PARKED if here else AWAY
	var gap := goal - position.z
	_speed = move_toward(_speed, clampf(gap * 1.5, -16.0, 16.0), delta * 20.0)
	position.z += _speed * delta


func jump(parked: bool) -> void:
	here = parked
	_speed = 0.0
	position.z = PARKED if parked else AWAY
