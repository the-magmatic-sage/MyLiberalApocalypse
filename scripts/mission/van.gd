class_name Van
extends Node3D
## The stolen camper van. Drops the hero off, leaves, and comes back at the end of the hold.

const PARKED := 47.0
const AWAY := 75.0

var here := true

var _speed := 0.0


func _init() -> void:
	var view := MeshInstance3D.new()
	view.mesh = Props.mesh("camper")
	view.material_override = Props.paint("vehicles")
	view.rotation.y = PI
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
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
