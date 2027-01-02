class_name Footwork
extends RefCounted
## Decides where two feet go. A foot on the ground is locked to its spot in the world until it lifts.
## Steps get longer with speed, reach for where the body will be, and follow the slope they land on.

enum Mode { STAND, WALK, AIR }

const SLOWEST := 0.4
## Furthest a planted foot may be from its place under the hip before it must step again.
const REACH := 0.62
const LIFT := 0.2
const HEEL := 0.65
## Standing still: how far off or how twisted a foot may be before it shuffles back under him.
const SETTLE_GAP := 0.13
const SETTLE_TURN := 0.6
const SETTLE_TIME := 0.16
const MOST_TWIST := 0.9
## How fast a jump between two poses fades out, per second.
const BLEND := 16.0


class Foot:
	## Place under the hip, and ankle to toe, both in the figure's own space.
	var home := Vector3.ZERO
	var toe := Vector3.ZERO
	var mode := Mode.STAND
	var planted := false
	var at := Vector3.ZERO  # Under the ankle, on the ground unless it is in the air
	var up := Vector3.UP
	var yaw := 0.0
	var from := Vector3.ZERO  # Where it lifted, seen from its place under the hip
	var start := 0.0
	var share := 1.0
	var pitch := 0.0
	var slip := Vector3.ZERO  # Inertialization: the old pose minus the new one, fading to nothing
	var ankle := Transform3D.IDENTITY

	func lift(begin: float, under: Vector3) -> void:
		from = at + slip - under
		slip = Vector3.ZERO
		start = begin
		share = 0.0
		planted = false


var feet: Array[Foot] = [Foot.new(), Foot.new()]
## Where the legs are in their cycle, from 0 to 1. The left foot lands at 0, the right at half.
var turn := 0.0
## How this body walks: length of a step and height of the foot, against the usual.
var step_length := 1.0
var step_lift := 1.0
var space: PhysicsDirectSpaceState3D
var skip: Array[RID] = []
var _started := false


static func stride(speed: float) -> float:
	return clampf(0.8 + 0.26 * speed, 0.9, 3.2)


## Share of a cycle that each foot is down. Under half means both leave the ground: a run.
static func contact(speed: float) -> float:
	return lerpf(0.62, 0.33, clampf((speed - 1.0) / 4.0, 0.0, 1.0))


## `place` is the figure in the world, `yaw` the world turn of its hips, `height` the hop.
func step(delta: float, place: Transform3D, yaw: float, velocity: Vector2, airborne: bool, height: float) -> void:
	var speed := velocity.length()
	var walking := speed > SLOWEST
	var mode := Mode.AIR if airborne else (Mode.WALK if walking else Mode.STAND)
	if mode == Mode.WALK and feet[0].mode == Mode.STAND:
		# Setting off, the foot that is further behind steps first. The other is mid-step, under him.
		var behind := 0.5 if (feet[0].at - feet[1].at).dot(Vector3(velocity.x, 0, velocity.y)) <= 0.0 else 0.0
		turn = contact(speed) * 0.5 + behind
	if walking and not airborne:
		turn = fposmod(turn + speed * delta / (stride(speed) * step_length), 1.0)
	var size := place.basis.get_scale().x
	var along := Vector3(velocity.x, 0, velocity.y) / maxf(speed, 0.001)
	for i in 2:
		var foot := feet[i]
		var home := place.origin + Basis(Vector3.UP, yaw) * Vector3(foot.home.x, 0, foot.home.z) * size
		if not _started:
			foot.yaw = yaw
			_plant(foot, home)
		var changed := mode != foot.mode
		foot.mode = mode
		match mode:
			Mode.AIR:
				var tuck := home + Vector3.UP * (height + 0.1) - along * (0.12 + 0.2 * i)
				if changed:
					foot.slip += foot.at - tuck
				foot.at = tuck
				foot.planted = false
				foot.pitch = lerpf(foot.pitch, 0.6, minf(1.0, delta * 14.0))
				foot.yaw = yaw
			Mode.WALK:
				_walk(foot, fposmod(turn + i * 0.5, 1.0), home, yaw, along, speed, changed)
			Mode.STAND:
				_stand(foot, feet[1 - i], delta, home, yaw)
		foot.slip *= exp(-BLEND * delta)
		foot.yaw = yaw + clampf(angle_difference(yaw, foot.yaw), -MOST_TWIST, MOST_TWIST)
		_place_ankle(foot, size)
	_started = true


func _walk(foot: Foot, around: float, home: Vector3, yaw: float, along: Vector3, speed: float, changed: bool) -> void:
	var length := stride(speed) * step_length
	var down := contact(speed)
	# Only steps in the direction he faces roll from heel to toe.
	var rolls := maxf(0.0, along.dot(Basis(Vector3.UP, yaw).z)) * clampf(speed / 3.0, 0.4, 1.0)
	if around < down:
		var gap := Vector2(foot.at.x - home.x, foot.at.z - home.z).length()
		if not foot.planted or gap > REACH:
			var before := foot.at + foot.slip
			_plant(foot, home + along * length * (down * 0.5 - around))
			foot.yaw = yaw
			foot.slip = before - foot.at
		foot.pitch = smoothstep(0.5, 1.0, around / down) * HEEL * rolls
		return
	var air := (around - down) / (1.0 - down)
	if foot.planted or changed:
		foot.lift(air, home)
	foot.share = clampf((air - foot.start) / maxf(1.0 - foot.start, 0.01), 0.0, 1.0)
	# Stride warping: reach ahead of the hip by half of what this speed covers with the foot down.
	_swing(foot, home, along * length * down * 0.5, LIFT * step_lift * clampf(speed / 3.0, 0.35, 1.3))
	foot.pitch = lerpf(HEEL, -0.3, smoothstep(0.0, 0.8, foot.share)) * rolls
	foot.yaw = lerp_angle(foot.yaw, yaw, foot.share)


func _stand(foot: Foot, other: Foot, delta: float, home: Vector3, yaw: float) -> void:
	foot.pitch = lerpf(foot.pitch, 0.0, minf(1.0, delta * 14.0))
	if foot.planted:
		var gap := Vector2(foot.at.x - home.x, foot.at.z - home.z).length()
		if (gap < SETTLE_GAP and absf(angle_difference(foot.yaw, yaw)) < SETTLE_TURN) or not other.planted:
			return
		foot.lift(0.0, home)
	elif foot.share >= 1.0:
		foot.lift(0.0, home)
	foot.share = minf(1.0, foot.share + delta / SETTLE_TIME)
	_swing(foot, home, Vector3.ZERO, LIFT * 0.4)
	foot.yaw = lerp_angle(foot.yaw, yaw, foot.share)
	if foot.share >= 1.0:
		_plant(foot, home)


func _swing(foot: Foot, home: Vector3, reach: Vector3, lift: float) -> void:
	var spot := home + foot.from.lerp(reach, smoothstep(0.0, 1.0, foot.share))
	var ground := Ground.probe(space, spot, skip)
	foot.at = spot
	foot.at.y = maxf(lerpf(spot.y, ground[0].y, foot.share), ground[0].y) + sin(foot.share * PI) * lift
	foot.up = foot.up.lerp(ground[1], foot.share).normalized()


func _plant(foot: Foot, at: Vector3) -> void:
	var ground := Ground.probe(space, at, skip)
	foot.at = ground[0]
	foot.up = ground[1]
	foot.planted = true
	foot.share = 1.0


## Turns the spot on the ground into an ankle: flat on the slope, and rolling over the toes.
func _place_ankle(foot: Foot, size: float) -> void:
	var flat := Ground.tilt(foot.up) * Basis(Vector3.UP, foot.yaw)
	var rolled := flat * Basis(Vector3.RIGHT, foot.pitch)
	var toe := foot.toe * size
	var lifted := flat * toe - rolled * toe if foot.pitch > 0.0 else Vector3.ZERO
	foot.ankle = Transform3D(rolled, foot.at + foot.slip + foot.up * foot.home.y * size + lifted)
