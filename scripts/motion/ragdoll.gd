class_name Ragdoll
extends RefCounted
## A falling body: 14 joints held together by sticks. It is an active ragdoll, so for the first
## moments its muscles fight to keep the pose it was hit in, then they give up.
## Our own small solver, because the web build has one thread and 90 physics bodies would fill it.

enum Joint { NECK, HEAD, L_SHOULDER, L_ELBOW, L_HAND, R_SHOULDER, R_ELBOW, R_HAND,
	L_HIP, L_KNEE, L_FOOT, R_HIP, R_KNEE, R_FOOT }

const JOINTS := 14
## Bones of a humanoid skeleton, in the order of Joint.
const BONES: Array[String] = ["Neck", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
	"RightUpperLeg", "RightLowerLeg", "RightFoot"]
## Pairs of joints that keep their distance. The limbs come last, so they end each tick exact.
const STICKS: Array[int] = [2, 5, 8, 11, 2, 8, 5, 11, 2, 11, 5, 8, 0, 2, 0, 5, 0, 8, 0, 11, 1, 2, 1, 5,
	0, 1, 2, 3, 3, 4, 5, 6, 6, 7, 8, 9, 9, 10, 11, 12, 12, 13]
## Kinetic chain: a hit moves the chest and head first, and the legs are dragged after them.
const SHARE: Array[float] = [1.0, 1.15, 1.0, 0.9, 0.75, 1.0, 0.9, 0.75, 0.75, 0.45, 0.2, 0.75, 0.45, 0.2]
const PARTS := 11
## Each part of the body runs between two joints. Parts 0 and 1, hips and chest, turn as solid blocks.
const PART_FROM: Array[int] = [8, 2, 0, 2, 3, 5, 6, 8, 9, 11, 12]
const PART_TO: Array[int] = [11, 5, 1, 3, 4, 6, 7, 9, 10, 12, 13]

const ROUNDS := 2
const THICK := 0.08
const GRAVITY := 20.0
## Hang time: gravity is this much weaker near the top of the flight.
const FLOAT := 0.45
const MUSCLE := 0.3
const MUSCLE_TIME := 0.45
const LIMP := 0.012
const DRAG := 0.985
const FRICTION := 0.55
## A piece that is torn off flies a little faster than the body, and its far end faster still, so it spins.
const TORN := Vector3(1.25, 1.0, 1.25)
const TORN_RISE := 2.0
const TORN_SPIN := 2.6

var at := PackedVector3Array()
var age := 0.0
var still := 0.0
var _before := PackedVector3Array()
var _start := PackedVector3Array()
var _lengths := PackedFloat32Array()
var _from_hips: Transform3D
var _from_chest: Transform3D
var _local := PackedVector3Array()
var _last_step := 1.0 / 60.0
## Parts that were torn off, as bits. Each gets a joint of its own where it used to hang.
var cut := 0
var _sticks := PackedInt32Array()
var _from := PackedInt32Array()
var _free := PackedByteArray()
var _turned: Array[Basis] = []


## `joints` in world space, in the order of Joint. `push` in metres per second. `cuts` are the
## parts to tear off. With `only_cuts` the rest of the body is not there.
func start(joints: PackedVector3Array, push: Vector3, carried := Vector3.ZERO, cuts := 0, only_cuts := false) -> void:
	at = joints.duplicate()
	cut = cuts
	_tear(push, only_cuts)
	_start = at.duplicate()
	_before = at.duplicate()
	age = 0.0
	still = 0.0
	_last_step = 1.0 / 60.0
	for j in at.size():
		_before[j] = at[j] - ((push * SHARE[j] if _free[j] == 0 else _throw(j, push)) + carried) * _last_step
	_lengths.resize(_sticks.size() / 2)
	for s in _lengths.size():
		_lengths[s] = at[_sticks[s * 2]].distance_to(at[_sticks[s * 2 + 1]])
	_from_hips = _hips(at).affine_inverse()
	_from_chest = _chest(at).affine_inverse()
	_local.resize(JOINTS)
	for j in JOINTS:
		_local[j] = _from_chest * at[j]


## Gives every torn part its own copy of the joint it hung from, and lets go of the old one.
func _tear(push: Vector3, only_cuts: bool) -> void:
	_sticks = PackedInt32Array(STICKS)
	_from = PackedInt32Array(PART_FROM)
	_free.resize(JOINTS)
	_free.fill(0)
	_turned.clear()
	if cut == 0:
		return
	for part in range(2, PARTS):
		_turned.append(Basis.IDENTITY)
		var end := PART_TO[part]
		if cut & (1 << part):
			var old := _from[part]
			var copy := at.size()
			at.append(at[old])
			_free.append(1)
			_from[part] = copy
			for s in range(_sticks.size() - 2, -1, -2):
				var a := _sticks[s]
				var b := _sticks[s + 1]
				if a == old and b == end:
					_sticks[s] = copy
				elif part == 2 and a == end:
					_sticks.remove_at(s)
					_sticks.remove_at(s)
			_free[end] = 1
		elif _free[PART_FROM[part]] == 1:
			_free[end] = 1
	if only_cuts:
		for s in range(_sticks.size() - 2, -1, -2):
			if _free[_sticks[s]] == 0 or _free[_sticks[s + 1]] == 0:
				_sticks.remove_at(s)
				_sticks.remove_at(s)


func _throw(j: int, push: Vector3) -> Vector3:
	var thrown := push * TORN + Vector3.UP * TORN_RISE
	if j < JOINTS:
		thrown += Vector3(-push.z, 0.0, push.x).limit_length(1.0) * TORN_SPIN * (1.0 if j % 2 else -1.0)
	return thrown


## Where the piece came off: one end on the body, or on the piece itself.
func stump(part: int, on_body: bool) -> Vector3:
	return at[PART_FROM[part] if on_body else _from[part]]


## Which way a stump points, out of the body or out of the piece.
func stump_out(part: int, on_body: bool) -> Vector3:
	if not on_body:
		return (at[_from[part]] - at[PART_TO[part]]).normalized()
	var root := PART_FROM[part]
	var behind := at[PART_FROM[part - 1]] if part in [4, 6, 8, 10] else middle()
	return (at[root] - behind).normalized()


func step(delta: float) -> void:
	if delta <= 0.0:
		return  # The next step would divide by it.
	delta = minf(delta, 0.05)
	age += delta
	var rise := (at[Joint.NECK].y - _before[Joint.NECK].y) / _last_step
	var ground := Ground.height(Vector2(at[0].x, at[0].z))
	var high := at[Joint.L_HIP].y - ground > 0.5
	var pull := GRAVITY * (FLOAT if high and absf(rise) < 1.6 else 1.0) * delta * delta
	var carry := DRAG * delta / _last_step
	_last_step = delta
	var moved := 0.0
	for j in at.size():
		var now := at[j]
		var travel := (now - _before[j]) * carry
		_before[j] = now
		travel.y -= pull
		at[j] = now + travel
	_flex()
	for round in ROUNDS:
		for s in _lengths.size():
			var a := _sticks[s * 2]
			var b := _sticks[s * 2 + 1]
			var gap := at[b] - at[a]
			var fix := gap * (0.5 - 0.5 * _lengths[s] / maxf(gap.length(), 0.001))
			at[a] += fix
			at[b] -= fix
	for j in at.size():
		var rolled_away := _free[j] == 1 and not Ground.flat
		var floor_at := (Ground.height(Vector2(at[j].x, at[j].z)) if rolled_away else ground) + THICK
		if at[j].y < floor_at:
			var spot := at[j]
			spot.y = floor_at
			var drag := (spot - _before[j]) * FRICTION
			_before[j] = Vector3(_before[j].x + drag.x, floor_at, _before[j].z + drag.z)
			at[j] = spot
		moved = maxf(moved, at[j].distance_squared_to(_before[j]))
	still = still + delta if moved < 0.00002 else 0.0


## Muscles: pull every joint towards the pose it had when hit, carried along by the chest.
func _flex() -> void:
	var strength := maxf(LIMP, MUSCLE * (1.0 - age / MUSCLE_TIME))
	var chest := _chest(at)
	for j in range(Joint.L_SHOULDER, JOINTS):
		if _free[j] == 0:
			at[j] = at[j].lerp(chest * _local[j], strength)


## How each part has moved since the start: multiply by a point of the starting pose, in world space.
func moves() -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var hips := _hips(at) * _from_hips
	var chest := _chest(at) * _from_chest
	result.append(hips)
	result.append(chest)
	for part in range(2, PARTS):
		var a := _from[part]
		var b := PART_TO[part]
		if _free[b] == 1:
			# Nothing holds this piece, so it turns from where it was the last time.
			var kept := _turned[part - 2]
			var facing := (kept * (_start[b] - _start[a])).normalized()
			kept = (Basis(Quaternion(facing, (at[b] - at[a]).normalized())) * kept).orthonormalized()
			_turned[part - 2] = kept
			result.append(Transform3D(kept, at[a] - kept * _start[a]))
			continue
		var held := hips.basis if part > 6 else chest.basis
		var was := (held * (_start[b] - _start[a])).normalized()
		var turned := Basis(Quaternion(was, (at[b] - at[a]).normalized())) * held
		result.append(Transform3D(turned, at[a] - turned * _start[a]))
	return result


func middle() -> Vector3:
	return (at[Joint.L_HIP] + at[Joint.R_HIP] + at[Joint.NECK]) / 3.0


static func _hips(joints: PackedVector3Array) -> Transform3D:
	return _block(joints[Joint.L_HIP], joints[Joint.R_HIP], joints[Joint.NECK])


static func _chest(joints: PackedVector3Array) -> Transform3D:
	var hips := (joints[Joint.L_HIP] + joints[Joint.R_HIP]) * 0.5
	var chest := _block(joints[Joint.L_SHOULDER], joints[Joint.R_SHOULDER], hips)
	return chest


## A solid block from its left side, its right side and a third point.
static func _block(left: Vector3, right: Vector3, third: Vector3) -> Transform3D:
	var middle_at := (left + right) * 0.5
	var x := (left - right).normalized()
	var z := x.cross(third - middle_at).normalized()
	return Transform3D(Basis(x, z.cross(x), z), middle_at)


## Joints of a skeleton, in world space. The head is taken a little above its bone.
static func joints_of(skeleton: Skeleton3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	for name in BONES:
		var bone := skeleton.find_bone(name)
		var pose := skeleton.get_bone_global_pose(bone)
		if name == "Head":
			pose.origin += pose.basis * skeleton.get_bone_global_rest(bone).basis.inverse() * Vector3(0, 0.16, 0)
		result.append(skeleton.global_transform * pose.origin)
	return result
