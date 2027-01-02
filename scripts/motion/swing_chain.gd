class_name SwingChain
extends RefCounted
## Kinetic chain: a swing starts in the hips, and each part further out follows a little later.

const SWING_TIME := 0.4
const LATER := 0.09

var _windup := 0.0
var _windup_time := 1.0
var _swing := 0.0


func wind_up(seconds: float) -> void:
	_windup = seconds
	_windup_time = maxf(seconds, 0.01)


func swing() -> void:
	_windup = 0.0
	_swing = 1.0


func step(delta: float) -> void:
	_windup = maxf(0.0, _windup - delta)
	_swing = move_toward(_swing, 0.0, delta / SWING_TIME)


## How far he is wound up, 0 to 1.
func wound() -> float:
	return smoothstep(0.0, 0.6, 1.0 - _windup / _windup_time) if _windup > 0.0 else 0.0


## Turn of one link of the swing, -1 wound up to his right, then +1 across to his left.
## Link 0 is the hips and 4 the gun: each starts later than the one before.
func turn(link: int) -> float:
	var late := link * LATER
	if _windup > 0.0:
		return -0.75 * smoothstep(late * 0.6, 0.5 + late, 1.0 - _windup / _windup_time)
	if _swing <= 0.0:
		return 0.0
	var share := clampf(((1.0 - _swing) - late) / (1.0 - 4.0 * LATER), 0.0, 1.0)
	# From wound up, through the blow a third of the way in, and back to the aim.
	return lerpf(-0.75, 1.1, smoothstep(0.0, 0.35, share)) * (1.0 - smoothstep(0.45, 1.0, share))
