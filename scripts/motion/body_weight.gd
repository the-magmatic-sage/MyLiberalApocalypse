class_name BodyWeight
extends RefCounted
## How a body carries its own weight: it leans with changes of speed, crouches before a jump,
## hangs at the top, and bends its knees to take the landing. Only for show: never moves the hero.

## Lean in radians per metre a second, and the extra push when the speed changes.
const LEAN := 0.028
const LEAN_KICK := 0.16
const MOST_LEAN := 0.42
## A dodge: a short crouch, then the time in the air and how high.
const CROUCH_TIME := 0.04
const AIR_TIME := 0.3
const HOP := 0.34
const ANTICIPATE := 3.4
const LAND := 5.2

## Which way the body leans, in world space: x and z, in radians.
var lean := Spring.new(150.0, 0.5)
## How far the knees are bent, in metres, as y.
var crouch := Spring.new(230.0, 0.45)
var height := 0.0
var _last := Vector2.ZERO
var _hop := -1.0


func airborne() -> bool:
	return _hop > CROUCH_TIME


func jump() -> void:
	_hop = 0.0
	crouch.speed.y += ANTICIPATE


## A hit, a shot or a shove, in world space.
func shove(push: Vector2) -> void:
	lean.speed += Vector3(push.x, 0, push.y)


func step(delta: float, velocity: Vector2, squat := 0.0) -> void:
	shove(((velocity - _last) * LEAN_KICK).limit_length(2.2))
	_last = velocity
	lean.step(delta, Vector3(velocity.x, 0, velocity.y).limit_length(9.0) * LEAN)
	lean.value = lean.value.limit_length(MOST_LEAN)
	crouch.step(delta, Vector3.UP * squat)
	crouch.value.y = clampf(crouch.value.y, -0.05, 0.38)
	if _hop < 0.0:
		return
	_hop += delta
	height = hang((_hop - CROUCH_TIME) / AIR_TIME) * HOP
	if _hop >= CROUCH_TIME + AIR_TIME:
		_hop = -1.0
		height = 0.0
		crouch.speed.y += LAND


## Up fast, a long float at the top, down fast. 0 at both ends, 1 in the middle.
static func hang(share: float) -> float:
	return 1.0 - pow(absf(clampf(share, 0.0, 1.0) * 2.0 - 1.0), 3.0)
