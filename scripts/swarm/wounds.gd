class_name Wounds
## Decides what a hit tears off. Shots are flat, so the side comes from how far off centre they
## pass and the height is luck. Parts are the eleven of Ragdoll, kept as bits.

enum Kind { SHOT, HEADSHOT, BLADE, BLUNT, BLAST }

const HEAD := 1 << 2
const L_ARM := 1 << 3
const L_FOREARM := 1 << 4
const R_ARM := 1 << 5
const R_FOREARM := 1 << 6
const L_LEG := 1 << 7
const L_SHIN := 1 << 8
const R_LEG := 1 << 9
const R_SHIN := 1 << 10
const LIMBS: Array[int] = [L_ARM, L_FOREARM, R_ARM, R_FOREARM, L_LEG, L_SHIN, R_LEG, R_SHIN]
const EVERYTHING := (1 << 11) - 1

## A shot further than this from the middle hits an arm or a leg, in metres.
const EDGE := 0.2
## Chances that a shot takes something: an arm off a zombie that lives, a limb or a head off one that
## does not, and a second piece when the blow is as strong as a shotgun's.
const ARM_OFF := 0.4
const LIMB_OFF := 0.75
const HEAD_OFF := 0.3
const LEG := 0.35
const HEAVY := 6.0
const SECOND := 0.6


## Which cuts a hit makes. `side` is how far to the zombie's left it landed, `gone` what it had lost.
static func cuts(kind: Kind, side: float, kick: float, dies: bool, gone: int, rng: RandomNumberGenerator) -> int:
	var left := side > 0.0
	var found := 0
	if not dies:
		# It fights on without an arm. Anything worse fells it.
		if kind in [Kind.SHOT, Kind.BLADE] and absf(side) > EDGE and rng.randf() < ARM_OFF:
			found = _arm(left, rng)
		return found & ~gone
	match kind:
		Kind.HEADSHOT:
			found = HEAD
		Kind.SHOT:
			if absf(side) <= EDGE:
				found = HEAD if rng.randf() < HEAD_OFF else 0
			elif rng.randf() < LIMB_OFF:
				found = _leg(left, rng) if rng.randf() < LEG else _arm(left, rng)
			if kick >= HEAVY and rng.randf() < SECOND:
				found |= LIMBS[rng.randi() % LIMBS.size()]
		Kind.BLADE:
			found = HEAD if rng.randf() < 0.5 else _arm(rng.randf() < 0.5, rng)
			if rng.randf() < 0.4:
				found |= _arm(rng.randf() < 0.5, rng)
		Kind.BLUNT:
			found = HEAD if rng.randf() < 0.25 else 0
		Kind.BLAST:
			for n in rng.randi_range(2, 4):
				found |= LIMBS[rng.randi() % LIMBS.size()]
			if rng.randf() < 0.35:
				found |= HEAD
	return found & ~gone


## How far from the middle a shot passes: above 0 on the zombie's own left. `beside` is the nearest
## point of the shot. From the side it is the arm that faces the gun.
static func side_of(beside: Vector2, direction: Vector2, facing: Vector2) -> float:
	var left := Vector2(facing.y, -facing.x)
	return beside.length() * (1.0 if left.dot(beside - direction * EDGE) > 0.0 else -1.0)


## These parts and everything that hangs from them.
static func all_below(parts: int) -> int:
	return parts | ((parts & (L_ARM | R_ARM | L_LEG | R_LEG)) << 1)


static func _arm(left: bool, rng: RandomNumberGenerator) -> int:
	return (L_ARM if left else R_ARM) << rng.randi() % 2


static func _leg(left: bool, rng: RandomNumberGenerator) -> int:
	return (L_LEG if left else R_LEG) << rng.randi() % 2
