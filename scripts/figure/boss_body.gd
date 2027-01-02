class_name BossBody
extends Node3D
## A sculpted boss on screen, moved by full-body IK. The boss says how fast it walks, where its hands go and
## how it holds itself; the steps, the sway and the way from one pose to the next are made here.

## Where the hands rest, seen from the chest, for a body of Chad's size: left and right, then how they turn.
const RELAXED := {"LeftHand": Vector3(0.46, -0.42, 0.14), "RightHand": Vector3(-0.46, -0.42, 0.14)}

## Ground speed in metres per second.
var speed := 0.0
## 0 to 1: sitting on the ground.
var sitting := 0.0
## Forward lean and turn of the upper body, in radians.
var lean := 0.0
var twist := 0.0
## How fast poses change, in shares per second.
var haste := 7.0
## Shakes the head: an argument.
var arguing := 0.0
var ik: FullBodyIK
var skeleton: Skeleton3D

var _rest: Dictionary[String, Transform3D] = {}
var _goal: Dictionary[String, Transform3D] = {}
var _now: Dictionary[String, Transform3D] = {}
var _paint := ShaderMaterial.new()
var _stride := 1.0
var _size := 1.0
var _turn := 0.0
var _pace := 0.0
var _sink := 0.0
var _lean := 0.0
var _twist := 0.0
var _age := 0.0
var _flash := 0.0
var _held: Dictionary[String, Node3D] = {}


func _init(model: String, hair := Color.WHITE, glow := Color.WHITE) -> void:
	var figure: Node3D = (load("res://assets/models/%s.glb" % model) as PackedScene).instantiate()
	add_child(figure)
	skeleton = figure.find_children("*", "Skeleton3D", true, false)[0]
	for bone in skeleton.get_bone_count():
		_rest[skeleton.get_bone_name(bone)] = skeleton.get_bone_global_rest(bone)
	_stride = (_rest["LeftUpperLeg"].origin.y) * 1.15
	_size = _rest["UpperChest"].origin.y / 1.36
	var view: MeshInstance3D = figure.find_children("*", "MeshInstance3D", true, false)[0]
	var old := view.mesh.surface_get_material(0) as StandardMaterial3D
	_paint.shader = load("res://shaders/boss.gdshader")
	_paint.set_shader_parameter("colour_map", old.albedo_texture)
	_paint.set_shader_parameter("normal_map", old.normal_texture)
	_paint.set_shader_parameter("hair", hair)
	_paint.set_shader_parameter("glow", glow)
	view.material_override = _paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
	for hand in FullBodyIK.HANDS:
		reach(hand, RELAXED[hand] * _size)
		_now[hand] = _goal[hand]


func _ready() -> void:
	ik = FullBodyIK.attach(skeleton)
	ik.posing.connect(_pose)
	for hand in _held:
		ik.targets[hand].add_child(_held[hand])


## Sends a hand somewhere, seen from the chest in metres, turned by these angles.
func reach(hand: String, to: Vector3, turned := Vector3.ZERO) -> void:
	_goal[hand] = Transform3D(Basis.from_euler(turned), to)


func relax() -> void:
	for hand in FullBodyIK.HANDS:
		reach(hand, RELAXED[hand] * _size)


## Something this hand holds. It turns with the hand's pose. Call it before the body is in the scene.
func give(hand: String, thing: Node3D) -> void:
	_held[hand] = thing


func flash() -> void:
	_flash = 1.0


func shine(share: float, colour := Color(0.4, 0.8, 1.0)) -> void:
	_paint.set_shader_parameter("shielded", share)
	_paint.set_shader_parameter("shield", colour)


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 9.0)
	_paint.set_shader_parameter("flash", _flash)


func _pose(bones: Skeleton3D, delta: float) -> void:
	_age += delta
	_pace = move_toward(_pace, clampf(speed / 2.0, 0.0, 1.0), delta * 5.0)
	_turn = fposmod(_turn + delta * speed / (_stride * 1.1) * TAU * 0.5, TAU)
	_sink = move_toward(_sink, sitting, delta * 4.0)
	_lean = lerpf(_lean, lean, minf(1.0, delta * haste))
	_twist = lerpf(_twist, twist, minf(1.0, delta * haste))
	var sunk := smoothstep(0.0, 1.0, _sink)
	# The heavy part: the hips drop onto each step and swing towards the leg that carries.
	var hips := _rest["Hips"].origin
	var tall := hips.y
	hips.y += (-0.05 + 0.05 * cos(_turn * 2.0)) * _size * _pace + 0.008 * sin(_age * 1.9) * _size
	hips.x += 0.06 * _size * sin(_turn) * _pace
	hips.y = lerpf(hips.y, tall * 0.28, sunk)
	hips.z -= 0.1 * _size * sunk
	_set_global(bones, "Hips", Transform3D(Basis(Vector3.UP, 0.14 * sin(_turn) * _pace + _twist * 0.2), hips))
	var bend := (_lean + 0.1 * _pace) / 3.0
	for bone: String in ["Spine", "Chest", "UpperChest"]:
		_set_turn(bones, bone, Basis(Vector3.UP, _twist * 0.3 - 0.09 * sin(_turn) * _pace) * Basis(Vector3.RIGHT, bend + 0.012 * sin(_age * 1.9)))
	_set_turn(bones, "Head", Basis(Vector3.UP, -_twist * 0.6 + arguing * 0.45 * sin(_age * 17.0)) * Basis(Vector3.RIGHT, -bend * 1.6))
	for side in 2:
		var foot := FullBodyIK.FEET[side]
		var at := _rest[foot].origin
		var step := _turn + side * PI
		at.z += -cos(step) * _stride * 0.36 * _pace
		at.y += maxf(0.0, sin(step)) * 0.2 * _size * _pace
		at = at.lerp(Vector3(at.x * 1.7, _rest[foot].origin.y, 0.72 * tall), sunk)
		ik.targets[foot].transform = Transform3D(Basis(Vector3.RIGHT, -0.9 * sunk + 0.35 * maxf(0.0, cos(step)) * _pace * (1.0 if sin(step) > 0.0 else 0.0)), at)
		ik.poles[foot].position = Vector3(at.x * (1.0 + 1.5 * sunk), tall * (0.6 + 0.8 * sunk), tall * 1.4)
	var chest := bones.get_bone_global_pose(bones.find_bone("UpperChest"))
	for hand in FullBodyIK.HANDS:
		_now[hand] = _now[hand].interpolate_with(_goal[hand], minf(1.0, delta * haste))
		var swing := Vector3(0, 0, 0.16 * _size * sin(_turn + (0.0 if hand == "LeftHand" else PI)) * _pace)
		ik.targets[hand].transform = chest * _now[hand].translated(swing)
		var out := 1.0 if hand == "LeftHand" else -1.0
		ik.poles[hand].position = chest * (Vector3(out * 1.0, -0.5, -0.5) * _size)


func _set_global(bones: Skeleton3D, bone: String, to: Transform3D) -> void:
	bones.set_bone_global_pose(bones.find_bone(bone), to)


func _set_turn(bones: Skeleton3D, bone: String, by: Basis) -> void:
	bones.set_bone_pose_rotation(bones.find_bone(bone), by.get_rotation_quaternion())
