class_name BoxBody
extends Figure
## A hero without a real model yet. One solid piece, so it can only lean, hop, squash and topple.

const BOB := 0.07
const ROLL := 0.07

var _box: MeshInstance3D
var _turn := 0.0
var _windup := 0.0
var _wind := Spring.new(260.0, 0.3)


func _init(id: String) -> void:
	_box = Shapes.hero(id)
	add_child(_box)


func muzzle() -> Vector3:
	return _box.global_transform * Shapes.MUZZLE


func kick() -> void:
	weight.shove(-Vector2(global_basis.z.x, global_basis.z.z) * 0.5)


func wind_up(seconds: float) -> void:
	_windup = seconds


## Right-handed: from the hero's right, across to the left.
func swing() -> void:
	_windup = 0.0
	_wind.speed.y = 26.0


func fall(push: Vector2) -> void:
	super(push)
	var drop := create_tween()
	drop.tween_property(_box, "rotation", Vector3(-PI * 0.5, 0, 0), 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	drop.parallel().tween_property(_box, "position", Vector3(0, 0.25, 0), 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if fallen:
		return
	_windup = maxf(0.0, _windup - delta)
	weight.step(delta, velocity, 0.12 if _windup > 0.0 else 0.0)
	_wind.step(delta, Vector3.UP * (-0.7 if _windup > 0.0 else 0.0))
	var speed := velocity.length()
	var pace := 0.0 if weight.airborne() else clampf(speed / 4.0, 0.0, 1.0)
	_turn = fposmod(_turn + speed * delta / Footwork.stride(speed), 1.0)
	var lean := lean_basis(_local(Vector2(weight.lean.value.x, weight.lean.value.z)))
	var squash := 1.0 - weight.crouch.value.y
	_box.basis = lean * Basis(Vector3.UP, _wind.value.y) * Basis(Vector3.BACK, sin(_turn * TAU) * ROLL * pace)
	_box.basis = _box.basis.scaled_local(Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash)))
	_box.position.y = weight.height + absf(sin(_turn * TAU)) * BOB * pace
