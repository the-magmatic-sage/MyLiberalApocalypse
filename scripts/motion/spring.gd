class_name Spring
extends RefCounted
## A weight on a spring. It lags, overshoots and settles, which is what loose parts of a body do.

const LONGEST_STEP := 1.0 / 90.0

var value := Vector3.ZERO
var speed := Vector3.ZERO
var stiffness: float
var damping: float


## `bounce` is 0 for a dead stop and near 1 for a long wobble.
func _init(strength: float, bounce := 0.4) -> void:
	stiffness = strength
	damping = 2.0 * sqrt(strength) * (1.0 - bounce)


func step(delta: float, target := Vector3.ZERO) -> Vector3:
	var left := minf(delta, 0.1)
	while left > 0.0:
		var slice := minf(left, LONGEST_STEP)
		speed += ((target - value) * stiffness - speed * damping) * slice
		value += speed * slice
		left -= slice
	return value
