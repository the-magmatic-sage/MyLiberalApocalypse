class_name CrowdMotion
extends RefCounted
## What gives the crowd weight, one row per zombie: leaning and flinching on a spring, blending
## between moves, and steps that stretch with speed. The shader does the bending.

## Lean in radians per metre a second, the kick from a change of speed, and from a hit.
const LEAN := 0.035
const LEAN_KICK := 0.1
const HIT_KICK := 0.7
const MOST_BEND := 0.75
const STIFF := 130.0
const DAMP := 12.0
## How fast an old pose fades after a change of move, per second.
const FADE := 5.5
## Ground speed at which each clip's steps are their natural length, in the order of Clip.
const NATURAL: Array[float] = [1.0, 1.3, 3.2, 1.0]
const SHORTEST := 0.72
const LONGEST := 1.3
## A limp: the most of a turn that one leg hurries and the other drags, and the share that limps.
const LIMP := 0.075
const LIMPING := 0.55
## How fast a body turns round, in radians a second.
const TURN := 9.0

## Lean of the body in world space, in radians.
var bend := PackedVector2Array()
var _bend_speed := PackedVector2Array()
var _last := PackedVector2Array()
## The frame a zombie was in when its move changed, and how much of it still shows, 1 to 0.
var from := PackedInt32Array()
var fade := PackedFloat32Array()
## Length of a step against its natural length.
var warp := PackedFloat32Array()
## Arms it has lost and fights on without, as bits of Wounds.
var lost := PackedInt32Array()
## How far the limp has moved the clip's place.
var drag := PackedFloat32Array()
var _clip := PackedInt32Array()
var _frame := PackedInt32Array()


func _init(most: int) -> void:
	for column: Variant in columns():
		column.resize(most)
	warp.fill(1.0)


func columns() -> Array:
	return [bend, _bend_speed, _last, from, fade, warp, lost, drag, _clip, _frame]


func reset(i: int) -> void:
	for column: Variant in [bend, _bend_speed, _last]:
		column[i] = Vector2.ZERO
	fade[i] = 0.0
	warp[i] = 1.0
	lost[i] = 0
	drag[i] = 0.0
	_clip[i] = CrowdLook.Clip.IDLE
	_frame[i] = 0


func hit(i: int, push: Vector2) -> void:
	_bend_speed[i] = (_bend_speed[i] + push * HIT_KICK).limit_length(9.0)


## The baked frame a zombie is showing now.
func frame_of(i: int) -> int:
	return _frame[i]


func step(delta: float, count: int, moving: PackedVector2Array, clip: PackedInt32Array, phase: PackedFloat32Array,
		seeds := PackedFloat32Array()) -> void:
	var dt := minf(delta, 1.0 / 30.0)
	var calm := 1.0 - DAMP * dt
	var drop := FADE * dt
	var ease_in := minf(1.0, 6.0 * dt)
	for i in count:
		var now := moving[i]
		var speed := _bend_speed[i] * calm + (now - _last[i]) * LEAN_KICK * 8.0 + (now * LEAN - bend[i]) * STIFF * dt
		_last[i] = now
		_bend_speed[i] = speed
		bend[i] = (bend[i] + speed * dt).limit_length(MOST_BEND)
		var move := clip[i]
		if move != _clip[i]:
			_clip[i] = move
			from[i] = _frame[i]
			fade[i] = 1.0
		elif fade[i] > 0.0:
			fade[i] = maxf(0.0, fade[i] - drop)
		var frames := CrowdLook.CLIPS[move]
		drag[i] = 0.0
		if move == CrowdLook.Clip.WALK and i < seeds.size():
			drag[i] = limp(seeds[i]) * sin(phase[i] * TAU)
		_frame[i] = int(frames.x) + posmod(int((phase[i] + drag[i]) * frames.y), int(frames.y))
		var wanted := 1.0
		if move == CrowdLook.Clip.WALK or move == CrowdLook.Clip.RUN:
			wanted = clampf(sqrt(now.length() / NATURAL[move]), SHORTEST, LONGEST)
		warp[i] += (wanted - warp[i]) * ease_in


## Some limp on the left leg, some on the right, some not at all.
static func limp(seed_value: float) -> float:
	var roll := fposmod(seed_value * 57.31, 1.0)
	return 0.0 if roll > LIMPING else LIMP * (1.0 if roll < LIMPING * 0.5 else -1.0)


## Turns round like a body, not like a compass needle.
static func face(facing: Vector2, wanted: Vector2, delta: float) -> Vector2:
	var turn := facing.angle_to(wanted)
	# Most are all but there already, so most cost no more than this.
	if absf(turn) < 0.02:
		return wanted.normalized()
	return facing.rotated(clampf(turn * minf(1.0, 12.0 * delta), -TURN * delta, TURN * delta)).normalized()


## Screen-right is clockwise from above, which is a positive angle in (x, z).
static func turn_right(facing: Vector2, wanted: Vector2, most: float) -> Vector2:
	var turn := facing.angle_to(wanted)
	if turn < -0.05:
		turn += TAU
	return facing.rotated(clampf(turn, 0.0, most)) * wanted.length()
