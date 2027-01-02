class_name HeroBody
extends Figure
## A playable hero on screen (Chad by default), moved by full-body IK instead of recorded clips.
## Footwork places the feet, BodyWeight leans and hops, the chest stays on the aim, both hands stay
## on the gun. Knocked out, a Ragdoll takes over the same targets.

const SIZE := 1.06
const FULL_SPEED := 4.0
## Nobody runs this fast: it is a dodge or a rush, and a move that faces its way follows it.
const RUSH := 10.0
const MOST_HIP_TURN := 0.9
## Counter-rotation: the hips swing with the legs and the shoulders swing the other way.
const HIP_SWING := 0.16
const CHEST_SWING := 0.07
## Every hero is right-handed: the gun sits this far to the right of and above its sculpted place.
const RIGHT_SIDE := Vector3(-0.2, 0.03, 0)
## Shoulder to wrist.
const ARM := 0.6
## Seconds to bring a new gun up, and where it comes from: low by the hip, pointing down.
const DRAW_TIME := 0.3
const DRAW_FROM := Vector3(0.05, -0.34, -0.06)

## Any figure with humanoid bone names and a Weapon bone. Set it before adding to the scene.
var model := "res://assets/models/chad.glb"
var ik: FullBodyIK
var feet := Footwork.new()
var _grip: BoneAttachment3D
var _fist: BoneAttachment3D
var _rig: GunRig
var _pace := 0.0
var _hip_turn := 0.0
var _heading := Vector2(0, 1)
var _kick := 0.0
var _chain := SwingChain.new()
var _lift := 0.0
var _time := 0.0
var _facing := 0.0
## Overlapping action: the gun and the head are loose weights that trail the body.
var _gun_lag := Spring.new(190.0, 0.5)
var _head_lag := Spring.new(120.0, 0.55)
var _last_velocity := Vector2.ZERO
var _fall: HeroFall
var _push := Vector3.ZERO
## Turns a hand from its rest pose to pointing forward, so a gun can say where the knuckles go.
var _hands: Dictionary[String, Basis] = {}
var _rest: Dictionary[String, Transform3D] = {}
var _act := Act.new()
var _style := HeroStyle.USUAL
## 1 when a gun was just taken out, down to 0 when it is up.
var _draw := 0.0
## A blow twists the chest and head, and springs back.
var _jerk := Spring.new(170.0, 0.45)
var look: HeroLook
var face: HeroFace


func _ready() -> void:
	var figure: Node3D = load(model).instantiate()
	figure.scale = Vector3.ONE * SIZE
	add_child(figure)
	var skeleton: Skeleton3D = figure.find_children("*", "Skeleton3D", true, false)[0]
	for bone in skeleton.get_bone_count():
		_rest[skeleton.get_bone_name(bone)] = skeleton.get_bone_global_rest(bone)
	eyes = (_rest["Head"].origin.y + HeroLook.EYE_AT.y) * SIZE
	_grip = _holder(skeleton, "Weapon")
	_rig = _rig if _rig else GunRig.new("nail_gun")
	_grip.add_child(_rig)
	for hand in FullBodyIK.HANDS:
		var fingers := _rest[hand].origin - _rest[hand.replace("Hand", "LowerArm")].origin
		_hands[hand] = Basis.looking_at(fingers, Vector3.UP).inverse()
	_style = HeroStyle.of(model.get_file().trim_suffix(".glb"))
	feet.step_length = _style["stride"]
	feet.step_lift = _style["lift"]
	for side in 2:
		var foot := _rest[FullBodyIK.FEET[side]].origin
		foot.x += signf(foot.x) * float(_style["wide"])
		feet.feet[side].home = foot
		feet.feet[side].toe = _rest[FullBodyIK.FEET[side].replace("Foot", "Toes")].origin - foot
	var walker := get_parent() as CollisionObject3D
	if walker:
		feet.skip = [walker.get_rid()]
	_facing = global_rotation.y
	_fist = _holder(skeleton, "RightHand")
	arm(Melee.new(melee.id if melee else "hammer"))
	ik = FullBodyIK.attach(skeleton)
	ik.posing.connect(_pose)
	skeleton.add_child(ForearmTwist.new())
	var hero := model.get_file().trim_suffix(".glb")
	look = HeroLook.new(skeleton, model.trim_suffix(".glb"))
	face = HeroFace.new(skeleton, look, hero)
	add_child(face)
	if HeroCloth.CUTS.has(hero) and not look.fit:  # Loose cloth of the newer heroes hangs on bones: see Swinging.
		add_child(HeroCloth.new(skeleton, hero))


func _holder(skeleton: Skeleton3D, bone: String) -> BoneAttachment3D:
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	skeleton.add_child(holder)
	return holder


func muzzle() -> Vector3:
	return _rig.muzzle()


func hold(rig: GunRig) -> void:
	if _rig and _grip:
		_grip.remove_child(_rig)
		_draw = 1.0
	_rig = rig
	if _grip:
		_grip.add_child(rig)


func kick() -> void:
	_kick = 1.0
	_draw = minf(_draw, 0.25)
	weight.shove(-Vector2(global_basis.z.x, global_basis.z.z) * 0.55)
	face.show_face(HeroFace.SHOOT, 0.3)


func arm(with: Melee) -> void:
	super(with)
	(_fist if _fist else self as Node).add_child(melee)
	if _fist:  # The hand bone's own way of pointing is taken out again, so the handle lies in the palm.
		melee.transform = Melee.wrist(Transform3D.IDENTITY, _hands["RightHand"]).affine_inverse()


func wind_up(seconds: float) -> void:
	super(seconds)
	_chain.wind_up(seconds)


func swing() -> void:
	super()
	_chain.swing()
	face.show_face(HeroFace.SHOUT, 0.45)


func dodge() -> void:
	super()
	_act.start(_style["dodge"])


func act(move: String) -> void:
	_act.start(move)


func flinch(push: Vector2) -> void:
	super(push)
	_jerk.speed += Vector3(4.0, [-7.0, 7.0].pick_random(), randf_range(-3.0, 3.0))
	weight.crouch.speed.y += 1.1


func fall(push: Vector2) -> void:
	super(push)
	_act.stop()
	_push = Vector3(push.x, 3.2, push.y)


func _pose(skeleton: Skeleton3D, delta: float) -> void:
	if fallen:
		if _fall == null:
			_fall = HeroFall.new(ik, _push, Vector3(velocity.x, 0, velocity.y) * 0.6)
		_fall.pose(ik, delta)
		var hand := ik.targets["RightHand"].transform
		var weapon := Transform3D(hand.basis.orthonormalized(), hand.origin) * _wrist("RightHand").affine_inverse()
		skeleton.set_bone_global_pose(skeleton.find_bone("Weapon"), weapon)
		return
	_time += delta
	_move_on(delta)
	weight.step(delta, velocity, 0.1 * _pace + 0.16 * _chain.wound())
	feet.space = get_world_3d().direct_space_state
	feet.step(delta, global_transform.scaled_local(Vector3.ONE * SIZE), global_rotation.y + _hip_turn, velocity, weight.airborne(), _height())
	var ground := 0.0 if weight.airborne() else 1.0
	var cycle := feet.turn * TAU
	# The leg that reaches forward pulls its hip with it. The left foot is furthest ahead at 0.
	var hip_swing := -cos(cycle) * HIP_SWING * float(_style["hips"]) * _pace * ground
	var lean := lean_basis(_local(Vector2(weight.lean.value.x, weight.lean.value.z)))
	# Standing, the weight goes from foot to foot. The hip of the leg that carries it is the higher one.
	var still := (1.0 - _pace) * ground
	var shift := sin(_time * 0.9 * float(_style["pace"])) * float(_style["sway"]) * still
	var hips := Basis(Vector3.UP, _hip_turn + hip_swing + _chain.turn(0) * 0.35) * Basis(Vector3.BACK, shift * 1.6)
	var at := _rest["Hips"].origin
	at.x += sin(cycle) * 0.035 * _pace * ground + shift
	at.y += sin(_time * 2.0 * float(_style["pace"])) * 0.006 - weight.crouch.value.y - _act.drop + _height() / SIZE
	at.y += (0.5 - 0.5 * cos(cycle * 2.0)) * 0.05 * float(_style["bounce"]) * _pace * ground
	at.y -= (0.5 + 0.5 * cos(_time * 13.0)) * float(_style["spring"]) * 2.0 * still
	var bend := lean * Vector3(0, at.y, 0)
	at += Vector3(bend.x, 0, bend.z) * 0.35
	var whole := _act.whole_body()
	HeroLegs.place(ik, feet, _act, _rest)
	at.y = HeroLegs.reachable(at, lean * hips, ik, feet, _act, _rest)
	var placed := whole * Transform3D(lean * hips, at)
	_place(skeleton, "Hips", placed.origin, placed.basis)
	# The spine gives back the hips' turn, so the chest keeps facing the aim.
	var back := (-_hip_turn - hip_swing * (1.0 + CHEST_SWING / HIP_SWING) - _chain.turn(0) * 0.35) / 3.0
	var gun_turn := _rig.spine().get_rotation_quaternion()
	var third := Basis(Quaternion.IDENTITY.slerp(gun_turn, 1.0 / 3.0))
	# A move, a blow or a slouch bends all three bones of the back alike.
	var bent := (_act.spine + _jerk.value + Vector3(_style["slouch"], 0, -shift * 1.6)) / 3.0
	var stage := 0
	for bone: String in ["Spine", "Chest", "UpperChest"]:
		stage += 1
		_turn(skeleton, bone, Basis(Vector3.UP, back + _chain.turn(stage) * 0.36) * Basis(Vector3.RIGHT, sin(_time * 2.0) * 0.01 - 0.03 * _kick + 0.3 * weight.crouch.value.y) * Basis.from_euler(bent) * third)
	var nod := _head_lag.value
	_turn(skeleton, "Head", Basis(gun_turn.inverse()) * gaze(delta, _rig.is_ready()) * Basis(Vector3.RIGHT, _rig.nod()) * Basis(Vector3.UP, -_chain.turn(2) * 0.7 + nod.y) * Basis(Vector3.RIGHT, nod.z - 0.8 * weight.crouch.value.y) * Basis(Vector3.BACK, nod.x) * Basis.from_euler(_act.head - _jerk.value * 0.5 + Vector3(float(_style["chin"]) - float(_style["slouch"]), 0, 0)))
	_hold_gun(skeleton)


func _hold_gun(skeleton: Skeleton3D) -> void:
	var lag := _gun_lag.value
	var tilt := Basis(Vector3.UP, lag.y + _chain.turn(4) * 0.2) * Basis(Vector3.RIGHT, lag.z)
	# The spine's turn is given back here, so the gun still points at the aim.
	melee.step(get_process_delta_time())
	var swinging := smoothstep(0.0, 1.0, melee.busy)
	var aside := maxf(swinging, _act.hand.w)
	_rig.hands_off = weight.airborne() or aside > 0.0
	var offset := _rig.gun_offset()
	var back := Basis(_rig.spine().get_rotation_quaternion().inverse())
	tilt = back * tilt * offset.basis
	# A new gun swings up from the hip, and a run rocks the gun a little.
	var low := _draw * _draw * (3.0 - 2.0 * _draw)
	tilt = tilt * Basis(Vector3.RIGHT, low * 1.1)
	var rock := Vector3(sin(feet.turn * TAU) * 0.014, sin(feet.turn * TAU * 2.0) * 0.012, 0) * _pace
	var held := _rest["Weapon"].origin - _rest["UpperChest"].origin + RIGHT_SIDE + offset.origin
	var gun := Transform3D(tilt.orthonormalized(), back * (held + Vector3(lag.x, lag.z, 0) * 0.15 + rock + DRAW_FROM * low))
	if aside > 0.0:
		gun = gun.interpolate_with(Melee.gun_aside(_rig.grip("LeftHand").origin), aside)
	skeleton.set_bone_pose_rotation(skeleton.find_bone("Weapon"), gun.basis.get_rotation_quaternion())
	skeleton.set_bone_pose_position(skeleton.find_bone("Weapon"), gun.origin)
	var weapon := skeleton.get_bone_global_pose(skeleton.find_bone("Weapon"))
	var chest := skeleton.get_bone_global_pose(skeleton.find_bone("UpperChest"))
	for hand in FullBodyIK.HANDS:
		ik.targets[hand].transform = weapon * _wrist(hand)
		var elbow := Vector3(0.6 if hand == "LeftHand" else -0.6, -0.75, -0.2)
		ik.poles[hand].position = chest * elbow
	var shoulder := chest.translated_local(_rest["RightUpperArm"].origin - _rest["UpperChest"].origin)
	if _act.hand.w > 0.0:
		var reach := Vector3(_act.hand.x, _act.hand.y, _act.hand.z)
		var up := Vector3.UP if absf(reach.normalized().y) < 0.9 else Vector3.BACK
		_free_hand(shoulder * Transform3D(Basis.looking_at(reach, up) * _hands["RightHand"], reach * ARM), _act.hand.w)
	if swinging > 0.0:
		_free_hand(shoulder * Melee.wrist(melee.hand(ARM), _hands["RightHand"]), swinging)
	_hold_up(chest)


## Takes the right hand off the gun.
func _free_hand(wrist: Transform3D, share: float) -> void:
	var target := ik.targets["RightHand"]
	target.transform = target.transform.orthonormalized().interpolate_with(wrist.orthonormalized(), share)


## How high a dodge hops. Some stay down.
func _height() -> float:
	return weight.height * (0.12 if _act.now in Act.LOW else 1.0)


## Arms up, palms under the load. The gun waits out of sight.
func _hold_up(chest: Transform3D) -> void:
	_lift = move_toward(_lift, 1.0 if carrying else 0.0, get_process_delta_time() * 6.0)
	_rig.visible = _lift < 0.5
	if _lift <= 0.0:
		return
	var up := smoothstep(0.0, 1.0, _lift)
	for hand in FullBodyIK.HANDS:
		var side := 1.0 if hand == "LeftHand" else -1.0
		var palm := chest * Transform3D(Basis(Vector3.BACK, side * 1.5), Vector3(side * 0.34, 0.66, 0.12))
		ik.targets[hand].transform = ik.targets[hand].transform.orthonormalized().interpolate_with(palm.orthonormalized(), up)
		ik.poles[hand].position = ik.poles[hand].position.lerp(chest * Vector3(side * 1.1, 0.1, 0.2), up)


func _wrist(hand: String) -> Transform3D:
	var place := _rig.grip(hand)
	return Transform3D(place.basis * _hands[hand], place.origin)


func _move_on(delta: float) -> void:
	var speed := velocity.length()
	var local := _local(velocity)
	if speed > 0.2:
		_heading = _heading.slerp(local.normalized(), minf(1.0, delta * 14.0)) if _heading.dot(local) > -0.99 * speed else local / speed
	_pace = move_toward(_pace, clampf(speed / FULL_SPEED, 0.0, 1.0), delta * 7.0)
	# Going backwards he steps backwards: the hips turn to the line of travel, never past it.
	var line := _heading if _heading.y >= -0.05 else -_heading
	var wanted := clampf(atan2(line.x, line.y), -MOST_HIP_TURN, MOST_HIP_TURN) * _pace
	_hip_turn = lerpf(_hip_turn, wanted, minf(1.0, delta * 12.0))
	_act.step(delta)
	if speed > RUSH:
		_act.toward = atan2(local.x, local.y)
	_jerk.step(delta)
	_draw = move_toward(_draw, 0.0, delta / DRAW_TIME)
	_kick = move_toward(_kick, 0.0, delta * 12.0)
	_chain.step(delta)
	# Loose parts are left behind when the body speeds up or turns.
	var jolt := _local(velocity - _last_velocity).limit_length(6.0)
	var spin := clampf(angle_difference(_facing, global_rotation.y), -0.5, 0.5)
	_last_velocity = velocity
	_facing = global_rotation.y
	_gun_lag.speed += Vector3(-jolt.x * 0.25, -spin * 3.0, jolt.y * 0.22)
	_head_lag.speed += Vector3(jolt.x * 0.18, -spin * 2.0, -jolt.y * 0.2)
	_gun_lag.step(delta)
	_head_lag.step(delta)
	_gun_lag.value = _gun_lag.value.limit_length(0.3)
	_head_lag.value = _head_lag.value.limit_length(0.35)


func _place(skeleton: Skeleton3D, bone: String, at: Vector3, basis_now: Basis) -> void:
	skeleton.set_bone_global_pose(skeleton.find_bone(bone), Transform3D(basis_now, at))


func _turn(skeleton: Skeleton3D, bone: String, by: Basis) -> void:
	var index := skeleton.find_bone(bone)
	skeleton.set_bone_pose_rotation(index, by.get_rotation_quaternion())
