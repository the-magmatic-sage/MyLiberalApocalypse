class_name HeroBody
extends Node3D
## A playable hero on screen (Chad by default), moved by full-body IK instead of recorded clips.
## The feet step where the hero is going, the chest stays on the aim, both hands stay on the gun.

const SIZE := 1.06
## Ground covered by one full turn of the legs, in metres.
const STRIDE_LENGTH := 2.1
## Share of a turn that each foot spends on the ground. Under half means he runs.
const CONTACT := 0.35
const FULL_SPEED := 4.0
const LIFT := 0.24
const MOST_HIP_TURN := 0.9
const SWING_TIME := 0.35
## Every hero is right-handed: the gun sits this far to the right of its sculpted place.
const RIGHT_SIDE := Vector3(-0.2, 0, 0)
## Where each wrist holds the gun, from the gun's own middle: place, then the way the
## knuckles point, then the way the back of the hand faces.
const GRIPS: Dictionary[String, Array] = {
	"RightHand": [Vector3(-0.03, -0.1, -0.19), Vector3(0.3, 0.05, 1), Vector3(-1, 0.3, 0)],
	"LeftHand": [Vector3(0.07, -0.13, 0.09), Vector3(-0.45, 0.1, 1), Vector3(0.9, -0.5, 0)],
}

## Ground speed in metres per second, in world space.
var velocity := Vector2.ZERO
var dodging := false

## Any figure with humanoid bone names and a Weapon bone. Set both before adding to the scene.
var model := "res://assets/models/chad.glb"
var gun := "res://assets/models/nail_gun.glb"
var ik: FullBodyIK
var _grip: BoneAttachment3D
var _tip := Vector3.ZERO
var _stride := 0.0
var _pace := 0.0
var _hip_turn := 0.0
var _heading := Vector2(0, 1)
var _kick := 0.0
var _windup := 0.0
var _swing := 0.0
var _tuck := 0.0
var _time := 0.0
var _grips: Dictionary[String, Transform3D] = {}
var _rest: Dictionary[String, Transform3D] = {}
var look: HeroLook
var face: HeroFace


func _ready() -> void:
	var figure: Node3D = load(model).instantiate()
	figure.scale = Vector3.ONE * SIZE
	add_child(figure)
	var skeleton: Skeleton3D = figure.find_children("*", "Skeleton3D", true, false)[0]
	for bone in skeleton.get_bone_count():
		_rest[skeleton.get_bone_name(bone)] = skeleton.get_bone_global_rest(bone)
	_grip = BoneAttachment3D.new()
	_grip.bone_name = "Weapon"
	skeleton.add_child(_grip)
	var held: Node3D = load(gun).instantiate()
	_grip.add_child(held)
	for part: MeshInstance3D in held.find_children("*", "MeshInstance3D", true, false):
		_tip.z = maxf(_tip.z, part.get_aabb().end.z)
	for hand in GRIPS:
		var fingers := _rest[hand].origin - _rest[hand.replace("Hand", "LowerArm")].origin
		var turn := Basis.looking_at(GRIPS[hand][1], GRIPS[hand][2]) * Basis.looking_at(fingers, Vector3.UP).inverse()
		_grips[hand] = Transform3D(turn, GRIPS[hand][0])
	ik = FullBodyIK.attach(skeleton)
	ik.posing.connect(_pose)
	skeleton.add_child(ForearmTwist.new())
	var hero := model.get_file().trim_suffix(".glb")
	look = HeroLook.new(skeleton, model.trim_suffix(".glb"))
	face = HeroFace.new(skeleton, look, hero)
	add_child(face)
	if HeroCloth.CUTS.has(hero):
		add_child(HeroCloth.new(skeleton, hero))


## Where shots leave the gun, in world space.
func muzzle() -> Vector3:
	return _grip.global_transform * _tip


func kick() -> void:
	_kick = 1.0
	face.show_face(HeroFace.SHOOT, 0.3)


func wind_up(seconds: float) -> void:
	_windup = seconds


func swing() -> void:
	_windup = 0.0
	_swing = 1.0
	face.show_face(HeroFace.SHOUT, 0.45)


func _pose(skeleton: Skeleton3D, delta: float) -> void:
	_time += delta
	_move_on(delta)
	var turn := _stride * TAU
	var bob := absf(sin(turn)) * 0.04 * _pace
	var crouch := 0.1 * _pace + 0.28 * _tuck
	var hips := _rest["Hips"].origin + Vector3(0, bob - crouch + sin(_time * 2.0) * 0.006, 0)
	var lean := Basis(Vector3(_heading.y, 0, -_heading.x), 0.16 * _pace + 0.5 * _tuck)
	_place(skeleton, "Hips", hips, lean * Basis(Vector3.UP, _hip_turn))
	# A right-handed swing: wind up to his right, then sweep across to his left.
	# The spine gives back the hips' turn, so the chest keeps facing the aim.
	var wind := -0.7 if _windup > 0.0 else sin(_swing * PI) * 1.1
	var back := Basis(Vector3.UP, (wind - _hip_turn) / 3.0) * Basis(Vector3.RIGHT, sin(_time * 2.0) * 0.01)
	for bone: String in ["Spine", "Chest", "UpperChest"]:
		_turn(skeleton, bone, back)
	_turn(skeleton, "Head", Basis(Vector3.UP, -wind * 0.7) * Basis(Vector3.RIGHT, -0.1 * _pace))
	var tilt := Basis(Vector3.RIGHT, -0.13 * _kick + sin(turn * 2.0) * 0.02 * _pace)
	skeleton.set_bone_pose_rotation(skeleton.find_bone("Weapon"), tilt.get_rotation_quaternion())
	var held := _rest["Weapon"].origin - _rest["UpperChest"].origin + RIGHT_SIDE + Vector3(0, 0.01, -0.09) * _kick
	skeleton.set_bone_pose_position(skeleton.find_bone("Weapon"), held)
	var weapon := skeleton.get_bone_global_pose(skeleton.find_bone("Weapon"))
	var chest := skeleton.get_bone_global_pose(skeleton.find_bone("UpperChest"))
	for hand in FullBodyIK.HANDS:
		ik.targets[hand].transform = weapon * _grips[hand]
		var elbow := Vector3(0.75 if hand == "LeftHand" else -0.75, -0.45, -0.15)
		ik.poles[hand].position = chest * elbow
	_step(0, turn)
	_step(1, turn + PI)


func _move_on(delta: float) -> void:
	var speed := velocity.length()
	var local := velocity.rotated(global_rotation.y)
	if speed > 0.2:
		_heading = _heading.slerp(local.normalized(), minf(1.0, delta * 14.0)) if _heading.dot(local) > -0.99 * speed else local / speed
	_pace = move_toward(_pace, clampf(speed / FULL_SPEED, 0.0, 1.0), delta * 7.0)
	_stride = fposmod(_stride + speed * delta / STRIDE_LENGTH, 1.0)
	# Going backwards he steps backwards: the hips turn to the line of travel, never past it.
	var line := _heading if _heading.y >= -0.05 else -_heading
	var wanted := clampf(atan2(line.x, line.y), -MOST_HIP_TURN, MOST_HIP_TURN) * _pace
	_hip_turn = lerpf(_hip_turn, wanted, minf(1.0, delta * 12.0))
	_kick = move_toward(_kick, 0.0, delta * 12.0)
	_windup = maxf(0.0, _windup - delta)
	_swing = move_toward(_swing, 0.0, delta / SWING_TIME)
	_tuck = move_toward(_tuck, 1.0 if dodging else 0.0, delta * 9.0)


## On the ground the foot slides back exactly as fast as the hero moves; then it swings forward.
func _step(side: int, turn: float) -> void:
	var foot := FullBodyIK.FEET[side]
	var around := fposmod(turn / TAU, 1.0)
	var air := maxf(0.0, (around - CONTACT) / (1.0 - CONTACT))
	var along := -cos(air * PI) if air > 0.0 else 1.0 - 2.0 * around / CONTACT
	var reach := along * STRIDE_LENGTH * CONTACT * 0.5 * _pace
	var height := sin(air * PI) * LIFT * _pace
	var hips := Basis(Vector3.UP, _hip_turn)
	var place := hips * _rest[foot].origin
	place += Vector3(_heading.x, 0, _heading.y) * reach + Vector3.UP * height
	var pitch := sin(air * PI) * 0.5 * _pace
	ik.targets[foot].transform = Transform3D(hips * Basis(Vector3.RIGHT, pitch), place)
	ik.poles[foot].position = place * Vector3(1, 0, 1) + hips * Vector3(0, 0.6, 1.5)


func _place(skeleton: Skeleton3D, bone: String, at: Vector3, basis_now: Basis) -> void:
	skeleton.set_bone_global_pose(skeleton.find_bone(bone), Transform3D(basis_now, at))


func _turn(skeleton: Skeleton3D, bone: String, by: Basis) -> void:
	var index := skeleton.find_bone(bone)
	skeleton.set_bone_pose_rotation(index, by.get_rotation_quaternion())
