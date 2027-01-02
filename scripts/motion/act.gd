class_name Act
extends RefCounted
## Plays one whole-body move, such as a punch or a roll, from a few key poses. It only says where the
## body should be: HeroBody mixes that into the walk. A new move starts from the pose of the last one.
##
## A key is [seconds, channels]. A channel that a key leaves out is at rest there.
##   spin, tumble   the whole body turns round, and head over heels (radians)
##   face           0 to 1: turned to the way it is going instead of the aim
##   drop, hop      hips down, and body up (metres)
##   spine, head    bend forwards, turn left, tilt (radians)
##   hand           right hand from the shoulder, in arm lengths: left, up, forwards, then 0 to 1 how free it is
##   left, right    feet on the body's own ground: left, up, forwards, then 0 to 1 how free it is
##   even, strike   how it gets to this key: at an even pace, or faster and faster

const MOVES := {
	# Skills. The blow lands about 0.1 s in, because the damage is done when the button goes down.
	"slam": [
		[0.05, {"hop": 0.16, "spine": Vector3(-0.3, -0.25, 0), "head": Vector3(0.1, 0, 0), "hand": Vector4(-0.25, 0.9, 0.05, 1)}],
		[0.11, {"drop": 0.46, "spine": Vector3(1.0, 0.35, 0), "head": Vector3(-0.55, 0, 0), "hand": Vector4(0.28, -0.72, 0.6, 1),
			"left": Vector4(0.24, 0, 0.3, 1), "right": Vector4(-0.26, 0, -0.3, 1), "strike": true}],
		[0.34, {"drop": 0.43, "spine": Vector3(0.95, 0.3, 0), "head": Vector3(-0.65, 0, 0), "hand": Vector4(0.28, -0.72, 0.6, 1),
			"left": Vector4(0.24, 0, 0.3, 1), "right": Vector4(-0.26, 0, -0.3, 1)}],
		[0.72, {}]],
	# One turn. Called once for each kick, so a row of kicks runs on without a stop.
	"spin_kick": [
		[0.22, {"spin": TAU, "drop": 0.06, "spine": Vector3(0.12, 0, 0.5), "head": Vector3(0, 0.4, -0.2), "hand": Vector4(-0.75, 0.1, 0.4, 0.7),
			"left": Vector4(0.06, 0, 0, 1), "right": Vector4(-0.92, 1.0, 0.25, 1), "even": true}],
		[0.34, {"spin": TAU * 1.12, "drop": 0.14, "spine": Vector3(0.15, 0, 0.2), "left": Vector4(0.1, 0, 0, 1), "right": Vector4(-0.3, 0.1, 0.1, 1)}],
		[0.52, {"spin": TAU}]],
	"throw": [
		[0.05, {"spine": Vector3(-0.15, -0.6, 0), "hand": Vector4(-0.55, 0.65, -0.45, 1)}],
		[0.12, {"spine": Vector3(0.4, 0.6, 0), "hand": Vector4(0.15, 0.25, 0.95, 1), "drop": 0.08, "strike": true}],
		[0.24, {"spine": Vector3(0.45, 0.65, 0), "hand": Vector4(0.5, -0.35, 0.7, 1), "drop": 0.08}],
		[0.5, {}]],
	"point": [
		[0.1, {"spine": Vector3(0.1, 0.45, 0), "hand": Vector4(0.05, 0.22, 0.97, 1), "drop": 0.06, "strike": true}],
		[0.5, {"spine": Vector3(0.08, 0.42, 0), "hand": Vector4(0.05, 0.25, 0.97, 1), "drop": 0.05}],
		[0.58, {"spine": Vector3(0.12, 0.45, 0), "hand": Vector4(0.05, 0.1, 0.99, 1), "drop": 0.07}],
		[0.85, {}]],
	"eat": [
		[0.14, {"spine": Vector3(0.12, 0.1, 0), "head": Vector3(0.18, 0, 0), "hand": Vector4(0.4, 0.3, 0.52, 1)}],
		[0.26, {"head": Vector3(-0.1, 0, 0.1), "hand": Vector4(0.36, 0.24, 0.6, 1)}],
		[0.38, {"spine": Vector3(0.12, 0.1, 0), "head": Vector3(0.18, 0, 0), "hand": Vector4(0.4, 0.3, 0.52, 1)}],
		[0.52, {"head": Vector3(-0.15, 0, -0.1), "hand": Vector4(0.36, 0.24, 0.6, 1)}],
		[0.8, {}]],
	"drink": [
		[0.14, {"spine": Vector3(-0.1, 0, 0), "hand": Vector4(0.36, 0.3, 0.6, 1)}],
		[0.24, {"spine": Vector3(-0.28, 0, 0), "head": Vector3(-0.5, 0, 0), "hand": Vector4(0.34, 0.5, 0.52, 1)}],
		[0.46, {"spine": Vector3(-0.3, 0, 0), "head": Vector3(-0.58, 0, 0), "hand": Vector4(0.34, 0.54, 0.5, 1)}],
		[0.58, {"spine": Vector3(0.15, -0.2, 0), "head": Vector3(0.1, 0, 0), "hand": Vector4(-0.5, -0.3, 0.5, 0.8)}],
		[0.78, {}]],
	# A thing held up high, and one press of the thumb.
	"tap": [
		[0.1, {"spine": Vector3(-0.12, -0.15, 0), "head": Vector3(-0.15, -0.2, 0), "hand": Vector4(-0.2, 0.97, 0.15, 1), "strike": true}],
		[0.18, {"spine": Vector3(-0.1, -0.15, 0), "head": Vector3(-0.15, -0.2, 0), "hand": Vector4(-0.2, 0.88, 0.2, 1)}],
		[0.5, {"spine": Vector3(-0.12, -0.15, 0), "head": Vector3(-0.1, -0.15, 0), "hand": Vector4(-0.2, 0.96, 0.15, 1)}],
		[0.8, {}]],
	"shout": [
		[0.07, {"drop": 0.14, "spine": Vector3(0.45, 0, 0), "hand": Vector4(0.1, -0.3, 0.7, 1)}],
		[0.16, {"hop": 0.04, "spine": Vector3(-0.35, 0, 0), "head": Vector3(-0.35, 0, 0), "hand": Vector4(-0.8, 0.55, 0.15, 1), "strike": true}],
		[0.55, {"spine": Vector3(-0.3, 0, 0), "head": Vector3(-0.3, 0, 0), "hand": Vector4(-0.82, 0.5, 0.15, 1)}],
		[0.85, {}]],
	# Two knocks on his own head.
	"flex": [
		[0.1, {"spine": Vector3(-0.15, 0.1, 0), "head": Vector3(0.1, 0, 0), "hand": Vector4(0.2, 0.95, 0.35, 1)}],
		[0.17, {"spine": Vector3(-0.1, 0.1, 0), "head": Vector3(0.2, 0, 0), "hand": Vector4(0.3, 0.74, 0.25, 1), "drop": 0.03, "strike": true}],
		[0.28, {"spine": Vector3(-0.15, 0.1, 0), "head": Vector3(0.05, 0, 0), "hand": Vector4(0.2, 0.95, 0.35, 1)}],
		[0.35, {"spine": Vector3(-0.1, 0.1, 0), "head": Vector3(0.2, 0, 0), "hand": Vector4(0.3, 0.74, 0.25, 1), "drop": 0.03, "strike": true}],
		[0.5, {"spine": Vector3(-0.25, 0, 0), "head": Vector3(-0.2, 0, 0), "hand": Vector4(-0.75, 0.3, 0.2, 1)}],
		[0.8, {}]],
	# Braced behind the gun, and thrown back by it.
	"aim_shot": [
		[0.06, {"drop": 0.16, "spine": Vector3(0.2, 0, 0), "head": Vector3(0.05, 0, 0.1), "left": Vector4(0.2, 0, 0.4, 1), "right": Vector4(-0.22, 0, -0.35, 1)}],
		[0.12, {"drop": 0.1, "spine": Vector3(-0.35, -0.2, 0), "head": Vector3(0.2, 0, 0), "left": Vector4(0.2, 0, 0.4, 1), "right": Vector4(-0.22, 0, -0.45, 1), "strike": true}],
		[0.5, {}]],
	"pull": [
		[0.08, {"spine": Vector3(0.3, 0.45, 0), "hand": Vector4(0.1, 0.15, 0.98, 1)}],
		[0.2, {"drop": 0.14, "spine": Vector3(-0.3, -0.55, 0), "head": Vector3(0.15, 0.2, 0), "hand": Vector4(-0.45, -0.1, 0.1, 1), "left": Vector4(0.18, 0, 0.35, 1), "right": Vector4(-0.2, 0, -0.35, 1), "strike": true}],
		[0.42, {"drop": 0.14, "spine": Vector3(-0.3, -0.55, 0), "head": Vector3(0.15, 0.2, 0), "hand": Vector4(-0.45, -0.1, 0.1, 1), "left": Vector4(0.18, 0, 0.35, 1), "right": Vector4(-0.2, 0, -0.35, 1)}],
		[0.7, {}]],
	# A slow sweep from right to left with something hot at arm's length.
	"flambe": [
		[0.1, {"drop": 0.1, "spine": Vector3(0.2, -0.7, 0), "hand": Vector4(-0.6, -0.05, 0.78, 1)}],
		[0.8, {"drop": 0.12, "spine": Vector3(0.25, 0.7, 0), "hand": Vector4(0.35, 0.05, 0.92, 1)}],
		[1.1, {}]],
	# Dodges and rushes. They last as long as the dodge does, and a little more to get up.
	"charge": [
		[0.06, {"face": 0.85, "drop": 0.16, "spine": Vector3(0.6, 0.5, 0), "head": Vector3(-0.35, -0.3, 0), "left": Vector4(0.14, 0.12, 0.45, 1), "right": Vector4(-0.14, 0.3, -0.5, 1)}],
		[0.26, {"face": 0.85, "drop": 0.2, "spine": Vector3(0.7, 0.6, 0), "head": Vector3(-0.4, -0.35, 0), "left": Vector4(0.14, 0.02, 0.5, 1), "right": Vector4(-0.14, 0.25, -0.55, 1)}],
		[0.46, {}]],
	"roll": [
		[0.05, {"face": 1.0, "drop": 0.4, "tumble": 0.7, "spine": Vector3(1.0, 0, 0), "head": Vector3(0.5, 0, 0), "left": Vector4(0.12, 0.1, -0.1, 1), "right": Vector4(-0.12, 0.1, -0.2, 1)}],
		[0.27, {"face": 1.0, "drop": 0.45, "tumble": TAU - 0.5, "spine": Vector3(1.1, 0, 0), "head": Vector3(0.5, 0, 0), "left": Vector4(0.12, 0.16, 0.2, 1), "right": Vector4(-0.12, 0.16, 0.12, 1), "even": true}],
		[0.36, {"face": 0.7, "drop": 0.3, "tumble": TAU, "spine": Vector3(0.5, 0, 0), "left": Vector4(0.14, 0, 0.25, 1), "right": Vector4(-0.14, 0, -0.2, 1)}],
		[0.5, {"tumble": TAU}]],
	"flying_kick": [
		[0.06, {"face": 1.0, "hop": 0.16, "spine": Vector3(-0.3, -0.3, 0), "head": Vector3(0.25, 0, 0), "hand": Vector4(-0.7, -0.2, 0.3, 0.8), "left": Vector4(0.1, 0.45, -0.1, 1), "right": Vector4(-0.05, 0.75, 0.55, 1)}],
		[0.24, {"face": 1.0, "hop": 0.24, "spine": Vector3(-0.5, -0.5, 0), "head": Vector3(0.4, 0.2, 0), "hand": Vector4(-0.7, -0.3, -0.1, 0.8), "left": Vector4(0.1, 0.55, -0.05, 1), "right": Vector4(0, 0.95, 1.0, 1)}],
		[0.34, {"face": 0.8, "drop": 0.16, "left": Vector4(0.12, 0, -0.25, 1), "right": Vector4(-0.12, 0, 0.35, 1)}],
		[0.5, {}]],
	"twirl": [
		[0.28, {"spin": TAU, "spine": Vector3(0.1, 0, 0.12), "head": Vector3(0, 0.3, 0), "left": Vector4(0.06, 0.12, -0.05, 1), "right": Vector4(-0.1, 0.35, -0.2, 1), "even": true}],
		[0.44, {"spin": TAU}]],
	"stumble": [
		[0.08, {"spine": Vector3(0.35, 0.2, 0.35), "head": Vector3(-0.3, 0, -0.3), "hand": Vector4(-0.9, 0.45, 0.1, 1), "left": Vector4(0.3, 0.3, 0.25, 1), "right": Vector4(-0.2, 0.15, -0.45, 1)}],
		[0.24, {"spine": Vector3(0.45, -0.2, -0.3), "head": Vector3(-0.35, 0, 0.3), "hand": Vector4(-0.7, 0.8, -0.1, 1), "left": Vector4(0.2, 0.1, -0.4, 1), "right": Vector4(-0.35, 0.2, 0.35, 1)}],
		[0.5, {}]],
}
## Moves with a height of their own, which a dodge does not add to.
const LOW: Array[String] = ["roll", "charge", "flying_kick"]

var now := ""
var spin := 0.0
var tumble := 0.0
var face := 0.0
var drop := 0.0
var hop := 0.0
var spine := Vector3.ZERO
var head := Vector3.ZERO
var hand := Vector4.ZERO
var left := Vector4.ZERO
var right := Vector4.ZERO
## Which way the move goes, as the figure sees it: 0 is ahead. HeroBody keeps it on the line of travel.
var toward := 0.0
var _age := 0.0
var _first := {}


func start(move: String) -> void:
	if not MOVES.has(move):
		return
	_first = {"spin": wrapf(spin, -PI, PI), "tumble": wrapf(tumble, -PI, PI), "face": face, "drop": drop, "hop": hop,
		"spine": spine, "head": head, "hand": hand, "left": left, "right": right} if now != "" else {}
	now = move
	toward = 0.0
	_age = 0.0


func stop() -> void:
	now = ""
	_sample({}, {}, 0.0)


func step(delta: float) -> void:
	if now == "":
		return
	_age += delta
	var before := _first
	var began := 0.0
	for key: Array in MOVES[now]:
		if _age < float(key[0]):
			var share := (_age - began) / (float(key[0]) - began)
			if key[1].has("strike"):
				share *= share
			elif not key[1].has("even"):
				share = smoothstep(0.0, 1.0, share)
			_sample(before, key[1], share)
			return
		before = key[1]
		began = key[0]
	stop()


func _sample(a: Dictionary, b: Dictionary, share: float) -> void:
	for channel: String in ["spin", "tumble", "face", "drop", "hop"]:
		set(channel, lerpf(a.get(channel, 0.0), b.get(channel, 0.0), share))
	for channel: String in ["spine", "head"]:
		set(channel, (a.get(channel, Vector3.ZERO) as Vector3).lerp(b.get(channel, Vector3.ZERO), share))
	for channel: String in ["hand", "left", "right"]:
		# A hand that is let go stays where it was while it blends back.
		var from: Vector4 = a.get(channel, Vector4.ZERO)
		var to: Vector4 = b.get(channel, Vector4.ZERO)
		if from.w == 0.0:
			from = Vector4(to.x, to.y, to.z, 0.0)
		elif to.w == 0.0:
			to = Vector4(from.x, from.y, from.z, 0.0)
		set(channel, from.lerp(to, share))


## Turns the whole body, standing at the origin, about a point at hip height.
func whole_body() -> Transform3D:
	var turned := Basis(Vector3.UP, spin + face * toward) * Basis(Vector3.RIGHT, tumble)
	var middle := Vector3(0, 0.5, 0)
	return Transform3D(turned, middle - turned * middle + Vector3.UP * hop) if tumble != 0.0 else Transform3D(turned, Vector3.UP * hop)
