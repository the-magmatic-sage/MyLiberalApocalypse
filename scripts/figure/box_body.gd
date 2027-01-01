class_name BoxBody
extends Figure
## A hero without a real model yet. One solid piece, so it can only lean, hop, squash and topple.
## Only the head, the arms and the gun move on their own.

const BOB := 0.07
const ROLL := 0.07
## Where the gun hangs, and the shoulders. Figures face +z, so their right is -x.
const GUN_AT := Vector3(-0.22, 1.2, 0.36)
const SHOULDER := 1.27
## During a heavy swing the gun hangs by the left hip.
const ASIDE := Transform3D(Basis(Vector3(0.73, 0, -0.68), Vector3(0.44, 0.76, 0.47), Vector3(0.52, -0.65, 0.56)), Vector3(0.28, 0.95, 0.24))
const ARM := 0.62

var id := ""
var _box: MeshInstance3D
var _head: Node3D
var _rig: GunRig
var _gun := Node3D.new()
var _arms: Dictionary[String, MeshInstance3D] = {}
var _turn := 0.0
var _windup := 0.0
var _wind := Spring.new(260.0, 0.3)


func _init(hero: String) -> void:
	id = hero
	_box = Shapes.hero(id)
	add_child(_box)
	_head = _box.get_node("Head")
	_gun.position = GUN_AT
	_box.add_child(_gun)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = _box.get_meta("skin")
	for hand in FullBodyIK.HANDS:
		var arm := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(0.15, 0.15, 1.0)
		shape.material = paint
		arm.mesh = shape
		_arms[hand] = arm
		_box.add_child(arm)


func hold(rig: GunRig) -> void:
	if _rig:
		_gun.remove_child(_rig)
	_rig = rig
	_gun.add_child(rig)


func arm(with: Melee) -> void:
	super(with)
	_box.add_child(melee)


func muzzle() -> Vector3:
	return _rig.muzzle()


func kick() -> void:
	weight.shove(-Vector2(global_basis.z.x, global_basis.z.z) * 0.5)


func wind_up(seconds: float) -> void:
	super(seconds)
	_windup = seconds


## Right-handed: from the hero's right, across to the left.
func swing() -> void:
	super()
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
	melee.step(delta)
	var aside := smoothstep(0.0, 1.0, melee.busy)
	_rig.hands_off = weight.airborne() or aside > 0.0
	var offset := _rig.gun_offset()
	_gun.transform = Transform3D(offset.basis, GUN_AT + offset.origin).orthonormalized().interpolate_with(ASIDE.orthonormalized(), aside)
	_head.basis = gaze(delta, _rig.is_ready())
	_reach()


## Each arm is one box from the shoulder to the wrist.
func _reach() -> void:
	var wide := float(_box.get_meta("width")) * 0.5 + 0.02
	for hand in _arms:
		var from := Vector3(wide if hand == "LeftHand" else -wide, SHOULDER, 0.02)
		var wrist := _gun.transform * _rig.grip(hand)
		if hand == "RightHand" and melee.busy > 0.0:
			melee.transform = Transform3D(Basis.IDENTITY, from) * melee.hand(ARM)
			wrist = wrist.interpolate_with(Melee.wrist(melee.transform), smoothstep(0.0, 1.0, melee.busy))
		# The palm is a little in front of the wrist.
		var along := wrist.origin - wrist.basis.z * 0.06 - from
		_arms[hand].transform = Transform3D(Basis.looking_at(along).scaled_local(Vector3(1, 1, along.length())), from + along * 0.5)
