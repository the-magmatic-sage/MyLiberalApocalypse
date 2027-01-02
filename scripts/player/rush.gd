class_name Rush
extends RefCounted
## A short burst of movement in one direction: the dodge, and the skills that charge through a crowd.

var left := 0.0

var _along := Vector2.ZERO
var _speed := 0.0
## What it does to whoever it passes: damage, radius, knockback and how many pulses. Empty: nothing.
var _blow: Dictionary = {}
var _pulse := 0.0
var _every := 0.0


func start(along: Vector2, distance: float, time: float, blow := {}) -> void:
	_along = along.normalized()
	_speed = distance / time
	left = time
	_blow = blow
	_pulse = 0.0
	_every = time / float(blow.get("pulses", 1))


func is_on() -> bool:
	return left > 0.0


## Moves on by one tick. Returns the speed to move at.
func step(delta: float, hero: Player) -> Vector2:
	# The last step is shortened so the distance never depends on frame rate.
	var share := minf(1.0, left / delta)
	left -= delta
	_pulse -= delta
	if not _blow.is_empty() and _pulse <= 0.0:
		_pulse = _every
		hero.swarm.damage_arc(hero.flat(), _along, 360.0, hero.boosts.raised(float(_blow["radius"]), "area"),
			hero.rolled(float(_blow["damage"])), float(_blow["knockback"]))
	return _along * _speed * share
