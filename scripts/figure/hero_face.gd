class_name HeroFace
extends Node
## Keeps a hero's face alive: blinks, glances, a habit of their own when idle, and a face for shooting, swinging and pain.
## Brows and jaw are bones. Eyelids, eyes and mouth are drawn by the shaders,
## except for heroes built in Blender, who have a real mouth (see tools/characters).

## One face. Brow heights and the mouth numbers run from -1 or 0 to 1. Left is the hero's left.
const NEUTRAL := {"left_brow": 0.0, "right_brow": 0.0, "frown": 0.0, "lid": 0.0, "squint": 0.0, "open": 0.0, "smile": 0.0, "smirk": 0.0, "look": Vector2.ZERO}
const SHOOT := {"frown": 0.6, "left_brow": -0.3, "right_brow": -0.3, "squint": 0.6, "smile": -0.15}
const SHOUT := {"frown": 0.9, "open": 1.0, "squint": 0.3, "smile": 0.1}
const PAIN := {"frown": 1.0, "left_brow": -0.4, "right_brow": -0.4, "lid": 0.85, "squint": 1.0, "open": 0.35, "smile": -0.6}
## What each hero does now and then while nothing happens: the face, and how long they hold it in seconds.
const HABITS := {
	"chad": [{"left_brow": 1.0, "right_brow": -0.25, "smirk": 0.9, "squint": 0.25}, 2.2],
	"dot": [{"look": Vector2(0.55, 0.0), "left_brow": 0.7, "right_brow": 0.7, "smile": 0.7}, 1.4],
	"mark": [{"open": 0.95, "lid": 0.9, "left_brow": 0.7, "right_brow": 0.7}, 1.9],
	"roxy": [{"smile": 1.0, "squint": 0.45, "left_brow": 0.3, "right_brow": 0.3, "open": 0.18}, 1.8],
	"aleika": [{"right_brow": 0.8, "left_brow": 0.35, "smile": 0.8, "look": Vector2(-0.4, 0.1)}, 1.5],
	"red": [{"frown": 0.55, "squint": 0.5, "look": Vector2(-0.55, 0.0), "smile": -0.3}, 1.6],
}
const BLINK := 0.16
## Faces change this fast, in full changes per second.
const SPEED := 7.0
const BROW_LIFT := 0.013
const JAW_DROP := 0.30

var now := NEUTRAL.duplicate()
var _skeleton: Skeleton3D
var _look: HeroLook
var _habit: Array
var _rest_lid := 0.1
var _held := {}
var _hold := 0.0
var _next_habit := 2.5
var _next_blink := 1.5
var _blink := 0.0
var _next_glance := 1.0
var _glance := Vector2.ZERO
var _bones: Dictionary[String, int] = {}


func _init(skeleton: Skeleton3D, look: HeroLook, hero: String) -> void:
	_skeleton = skeleton
	_look = look
	_habit = HABITS.get(hero, HABITS["chad"])
	_rest_lid = 0.0 if look.fit else HeroLook.LOOKS.get(hero, HeroLook.LOOKS["chad"])["lid"]
	for bone: String in ["Jaw", "LeftBrow", "RightBrow"]:
		_bones[bone] = skeleton.find_bone(bone)


func _ready() -> void:
	var above := get_parent().get_parent()
	if above is Player:
		above.hurt.connect(func() -> void: show_face(PAIN, 0.45))


## Pulls this face for so many seconds, then goes back to idle.
func show_face(face: Dictionary, seconds: float) -> void:
	_held = face
	_hold = seconds
	_next_habit = maxf(_next_habit, 3.0)


func habit() -> void:
	show_face(_habit[0], _habit[1])
	_next_habit = randf_range(5.0, 9.0)


func _process(delta: float) -> void:
	_hold -= delta
	_next_habit -= delta
	_next_blink -= delta
	_next_glance -= delta
	_blink = maxf(0.0, _blink - delta / BLINK)
	if _hold <= 0.0:
		_held = {}
		if _next_habit <= 0.0:
			habit()
	if _next_blink <= 0.0:
		_blink = 1.0
		_next_blink = randf_range(2.0, 5.5)
	if _next_glance <= 0.0:
		_glance = Vector2(randf_range(-0.22, 0.22), randf_range(-0.08, 0.08)) if randf() < 0.6 else Vector2.ZERO
		_next_glance = randf_range(0.6, 2.4)
	var step := 1.0 - exp(-delta * SPEED)
	for key: String in NEUTRAL:
		var wanted: Variant = _held.get(key, NEUTRAL[key])
		if key == "look" and not _held.has(key):
			wanted = _glance
		now[key] = lerp(now[key], wanted, minf(1.0, step * (2.5 if key == "look" else 1.0)))
	_show()


func _show() -> void:
	for side: String in ["Left", "Right"]:
		var bone := _bones[side + "Brow"]
		if bone < 0:
			continue
		var out := 1.0 if side == "Left" else -1.0
		var up: float = now["left_brow"] if side == "Left" else now["right_brow"]
		var frown: float = now["frown"]
		var moved := Vector3(-out * 0.003 * frown, BROW_LIFT * up - 0.004 * frown, 0.0)
		_skeleton.set_bone_pose_position(bone, _skeleton.get_bone_rest(bone).origin + moved)
		_skeleton.set_bone_pose_rotation(bone, Quaternion(Vector3.BACK, out * (0.16 * maxf(up, 0.0) + 0.20 * frown)))
	if _look.faces:  # built grinning: stern faces and shouts are mixed in
		var shout: float = now["open"]
		_look.faces.set("blend_shapes/shout", shout)
		_look.faces.set("blend_shapes/calm", clampf(maxf(now["frown"] * 1.3, -2.0 * now["smile"]), 0.0, 1.0) * (1.0 - shout))
	elif _bones["Jaw"] >= 0:
		_skeleton.set_bone_pose_rotation(_bones["Jaw"], Quaternion(Vector3.RIGHT, JAW_DROP * now["open"]))
	var shut := sin(_blink * PI)
	_look.eye.set_shader_parameter("lid", clampf(maxf(_rest_lid + now["lid"] - 0.12 * maxf(now["left_brow"], now["right_brow"]), shut), 0.0, 1.0))
	_look.eye.set_shader_parameter("lower_lid", now["squint"])
	_look.eye.set_shader_parameter("gaze", now["look"])
	_look.skin.set_shader_parameter("mouth_open", now["open"])
	_look.skin.set_shader_parameter("smile", now["smile"])
	_look.skin.set_shader_parameter("smirk", now["smirk"])
