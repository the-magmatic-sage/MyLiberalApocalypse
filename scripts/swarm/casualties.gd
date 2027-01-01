class_name Casualties
extends Node3D
## What a blow does to a zombie's body: blood, parts torn off, and the fall. Looks only, the swarm
## owns health and positions. With gore off, zombies fall whole and pop like toys.

signal popped(at: Vector3)

const CHEST := 1.25
const DROPS := 4
const DROPS_FATAL := 9

var fallen := Fallen.new()
var gore := Gore.new()


func _init() -> void:
	add_child(gore)
	fallen.popped.connect(_burst)
	fallen.spurted.connect(gore.spurt)
	fallen.settled.connect(gore.blot)


func _burst(at: Vector3) -> void:
	if Gore.wanted():
		gore.burst(at)
	else:
		popped.emit(at)


func clear() -> void:
	fallen.clear()
	gore.clear()


func step(delta: float, count: int, at: PackedVector2Array, lost: PackedInt32Array) -> void:
	fallen.lie = Gore.wanted()
	fallen.step(delta)
	gore.step(delta, count, at, lost)


## Blood for one hit. Returns the parts it tears off. `side` is how far to the zombie's left it landed.
func hit(at: Vector2, kick: Vector2, kind: Wounds.Kind, side: float, dies: bool, lost: int, rng: RandomNumberGenerator) -> int:
	if not Gore.wanted():
		return 0
	gore.splash(Vector3(at.x, Ground.height(at) + CHEST, at.y), kick.normalized(), DROPS_FATAL if dies else DROPS)
	return Wounds.cuts(kind, side, kick.length(), dies, lost, rng)


## Hands the body of row `i` to the ragdolls, or only the arm it just lost while it walks on.
func fell(i: int, place: Transform3D, seed_value: float, push: Vector2, moving: Vector2, motion: CrowdMotion,
		cuts: int, walks_on := false) -> void:
	fallen.add(place, motion.frame_of(i), seed_value, push, moving, cuts, motion.lost[i], walks_on)
	if walks_on:
		motion.lost[i] |= Wounds.all_below(cuts)
