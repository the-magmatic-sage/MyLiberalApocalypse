class_name CrowdJoints
extends Resource
## Where the 14 ragdoll joints are in every baked frame of the crowd. Made by tools/sculpt/pack_joints.gd.

## Women are the same skeleton a little smaller, and the shader picks the body with this sum.
const WOMAN_SCALE := 0.95
const WOMEN_SHARE := 0.5

@export var joints := PackedVector3Array()


## Joints of one frame, for the body that this seed has, in the model's own space.
func of(frame: int, seed_value: float) -> PackedVector3Array:
	var found := joints.slice(frame * Ragdoll.JOINTS, (frame + 1) * Ragdoll.JOINTS)
	if is_woman(seed_value):
		for j in found.size():
			found[j] *= WOMAN_SCALE
	return found


## Same sum as pick(seed, 10.0) in swarm.gdshader.
static func is_woman(seed_value: float) -> bool:
	return fposmod(sin(seed_value * 91.7 + 373.0) * 4375.85, 1.0) < WOMEN_SHARE
