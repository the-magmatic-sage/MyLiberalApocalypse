class_name Fallen
extends RefCounted
## Zombies that were just knocked out: a few active ragdolls that tumble, then pop apart.
## They are drawn by the crowd's own draw call. The shader moves each part of the body with the
## transforms in `moves`, one row per body.

signal popped(at: Vector3)

const MOST := 8
## Seconds from the blow to the pop, at most, and after the body has come to rest.
const LIFE := 1.5
const REST := 0.12
## A shot nudges and a heavy swing launches. Metres per second, sideways and up.
const PUSH := 0.62
const MOST_PUSH := 9.0
const RISE := 2.2
const RISE_PER_PUSH := 0.35
const TEXELS := Ragdoll.PARTS * 3

var moves: ImageTexture
var seeds := PackedFloat32Array()
var frames := PackedInt32Array()
var _bodies: Array[Ragdoll] = []
var _awake := PackedByteArray()
var _joints: CrowdJoints = load("res://assets/models/crowd_joints.res")
var _table := PackedFloat32Array()
var _image: Image
var _places: Array[Transform3D] = []


func _init() -> void:
	seeds.resize(MOST)
	frames.resize(MOST)
	_awake.resize(MOST)
	_table.resize(MOST * TEXELS * 4)
	for i in MOST:
		_bodies.append(Ragdoll.new())
		_places.append(Transform3D.IDENTITY)
	_image = Image.create_empty(TEXELS, MOST, false, Image.FORMAT_RGBAF)
	moves = ImageTexture.create_from_image(_image)


func is_awake(slot: int) -> bool:
	return _awake[slot] == 1


func count() -> int:
	return _awake.count(1)


func clear() -> void:
	_awake.fill(0)


## `place` is where the zombie stood, `push` the blow that felled it, `moving` its own speed.
func add(place: Transform3D, frame: int, seed_value: float, push: Vector2, moving: Vector2) -> void:
	var slot := _awake.find(0)
	if slot < 0:
		# All busy: the one that has lain longest pops early.
		slot = 0
		for i in MOST:
			if _bodies[i].age > _bodies[slot].age:
				slot = i
		popped.emit(_bodies[slot].middle())
	var joints := _joints.of(frame, seed_value)
	for j in joints.size():
		joints[j] = place * joints[j]
	var blow := (push * PUSH).limit_length(MOST_PUSH)
	_bodies[slot].start(joints, Vector3(blow.x, RISE + blow.length() * RISE_PER_PUSH, blow.y), Vector3(moving.x, 0, moving.y) * 0.5)
	_places[slot] = place
	seeds[slot] = seed_value
	frames[slot] = frame
	_awake[slot] = 1


func step(delta: float) -> void:
	var any := false
	for slot in MOST:
		if _awake[slot] == 0:
			continue
		any = true
		var body := _bodies[slot]
		body.step(delta)
		if body.age > LIFE or body.still > REST:
			_awake[slot] = 0
			popped.emit(body.middle())
			continue
		_write(slot, body.moves())
	if any:
		_image.set_data(TEXELS, MOST, false, Image.FORMAT_RGBAF, _table.to_byte_array())
		moves.update(_image)


## Three texels per part: the rows of the matrix that takes the standing model to the fallen one.
func _write(slot: int, parts: Array[Transform3D]) -> void:
	var o := slot * TEXELS * 4
	for part in parts:
		var t := part * _places[slot]
		for row in 3:
			_table[o] = t.basis.x[row]
			_table[o + 1] = t.basis.y[row]
			_table[o + 2] = t.basis.z[row]
			_table[o + 3] = t.origin[row]
			o += 4
