class_name Fallen
extends RefCounted
## Zombies that were just knocked out, as a few active ragdolls, and pieces shot off living ones.
## They are drawn by the crowd's own draw call. The shader moves each part of the body with the
## transforms in `moves`, one row per body. With `lie` they stay on the ground for a while, without it
## they pop apart like toys.

signal popped(at: Vector3)
## Blood leaves a wound here, in this direction. `strength` runs from 1 to 0 as it dries up.
signal spurted(at: Vector3, out: Vector3, strength: float)
## A body or a piece has come to rest.
signal settled(at: Vector3, size: float)

enum State { FREE, MOVING, LYING }

const MOST := 24
## Only this many may move at once, because each one costs time. Lying still is free.
const MOST_MOVING := 8
## Seconds from the blow to the pop, at most, and after the body has come to rest.
const LIFE := 1.5
const REST := 0.12
const LIE := 7.0
const SINK := 0.8
const SINK_DEPTH := 0.7
## Seconds that a wound spurts, and between two spurts.
const SPURT := 0.9
const BEAT := 0.07
## A shot nudges and a heavy swing launches. Metres per second, sideways and up.
const PUSH := 0.62
const MOST_PUSH := 9.0
const RISE := 2.2
const RISE_PER_PUSH := 0.35
const TEXELS := Ragdoll.PARTS * 3

var lie := false
var moves: ImageTexture
var seeds := PackedFloat32Array()
var frames := PackedInt32Array()
## Parts that are not there, and parts that were torn off, as bits of Wounds.
var gone := PackedInt32Array()
var cuts := PackedInt32Array()
var _bodies: Array[Ragdoll] = []
var _state := PackedByteArray()
var _since := PackedFloat32Array()
var _joints: CrowdJoints = load("res://assets/models/crowd_joints.res")
var _table := PackedFloat32Array()
var _image: Image
var _places: Array[Transform3D] = []


func _init() -> void:
	for column: Variant in [seeds, frames, gone, cuts, _state, _since]:
		column.resize(MOST)
	_table.resize(MOST * TEXELS * 4)
	for i in MOST:
		_bodies.append(Ragdoll.new())
		_places.append(Transform3D.IDENTITY)
	_image = Image.create_empty(TEXELS, MOST, false, Image.FORMAT_RGBAF)
	moves = ImageTexture.create_from_image(_image)


func is_awake(slot: int) -> bool:
	return _state[slot] != State.FREE


func count() -> int:
	return MOST - _state.count(State.FREE)


func clear() -> void:
	_state.fill(State.FREE)


## `place` is where the zombie stood, `push` the blow that felled it, `moving` its own speed.
## `torn` comes off now and `missing` was gone before. With `only_torn` the rest walks on.
func add(place: Transform3D, frame: int, seed_value: float, push: Vector2, moving: Vector2,
		torn := 0, missing := 0, only_torn := false) -> void:
	var slot := _make_room()
	var joints := _joints.of(frame, seed_value)
	for j in joints.size():
		joints[j] = place * joints[j]
	var blow := (push * PUSH).limit_length(MOST_PUSH)
	_bodies[slot].start(joints, Vector3(blow.x, RISE + blow.length() * RISE_PER_PUSH, blow.y),
		Vector3(moving.x, 0, moving.y) * 0.5, torn, only_torn)
	_places[slot] = place
	seeds[slot] = seed_value
	frames[slot] = frame
	cuts[slot] = torn
	gone[slot] = Wounds.EVERYTHING & ~Wounds.all_below(torn) if only_torn else missing
	_state[slot] = State.MOVING
	_since[slot] = 0.0
	_write(slot, _bodies[slot].moves())


func step(delta: float) -> void:
	var any := false
	for slot in MOST:
		if _state[slot] == State.FREE:
			continue
		var body := _bodies[slot]
		if _state[slot] == State.LYING:
			_since[slot] += delta
			var sunk := (_since[slot] - LIE) / SINK
			if sunk >= 1.0:
				_state[slot] = State.FREE
			elif sunk > 0.0:
				any = true
				_write(slot, body.moves(), sunk * sunk * SINK_DEPTH)
			continue
		any = true
		body.step(delta)
		if body.age > LIFE or body.still > REST:
			if lie:
				_settle(slot)
			else:
				_state[slot] = State.FREE
				popped.emit(body.middle())
				continue
		elif lie and body.cut and body.age < SPURT and int(body.age / BEAT) != int((body.age - delta) / BEAT):
			_bleed(slot)
		_write(slot, body.moves())
	if any:
		_image.set_data(TEXELS, MOST, false, Image.FORMAT_RGBAF, _table.to_byte_array())
		moves.update(_image)


## A free slot. When too many move at once the oldest of them bursts, and when none is free the one
## that has lain longest goes.
func _make_room() -> int:
	var moving := -1
	var lying := -1
	var busy := 0
	for i in MOST:
		if _state[i] == State.MOVING:
			busy += 1
			if moving < 0 or _bodies[i].age > _bodies[moving].age:
				moving = i
		elif _state[i] == State.LYING and (lying < 0 or _since[i] > _since[lying]):
			lying = i
	if busy >= MOST_MOVING:
		popped.emit(_centre(moving))
		_state[moving] = State.FREE
		return moving
	var free := _state.find(State.FREE)
	return free if free >= 0 else lying


func _settle(slot: int) -> void:
	_state[slot] = State.LYING
	_since[slot] = 0.0
	settled.emit(_centre(slot), 1.0 if gone[slot] & 1 == 0 else 0.45)


## The middle of the body, or of the piece when that is all there is.
func _centre(slot: int) -> Vector3:
	if gone[slot] & 1 == 0:
		return _bodies[slot].middle()
	for part in range(2, Ragdoll.PARTS):
		if cuts[slot] & (1 << part):
			return _bodies[slot].stump(part, false)
	return _bodies[slot].middle()


func _bleed(slot: int) -> void:
	var body := _bodies[slot]
	var strength := 1.0 - body.age / SPURT
	for part in range(2, Ragdoll.PARTS):
		if cuts[slot] & (1 << part):
			spurted.emit(body.stump(part, false), body.stump_out(part, false), strength * 0.5)
			if gone[slot] & 1 == 0:
				spurted.emit(body.stump(part, true), body.stump_out(part, true), strength)


## Three texels per part: the rows of the matrix that takes the standing model to the fallen one.
func _write(slot: int, parts: Array[Transform3D], sunk := 0.0) -> void:
	var o := slot * TEXELS * 4
	for part in parts:
		var t := part * _places[slot]
		t.origin.y -= sunk
		for row in 3:
			_table[o] = t.basis.x[row]
			_table[o + 1] = t.basis.y[row]
			_table[o + 2] = t.basis.z[row]
			_table[o + 3] = t.origin[row]
			o += 4
