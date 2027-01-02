class_name Swinging
extends SpringBoneSimulator3D
## Lets things on small bones of their own swing, drag and fall back: tools on a belt, tails of hair, ties.
## Any bone chain whose first bone starts with "Phys_" is picked up by itself. Based on Engelbert's import script.

## How each kind moves: stiffness, drag, gravity, radius in metres.
const KINDS := {
	"Phys_Hammer": [0.70, 0.45, 1.00, 0.04], "Phys_ToolPouch": [1.40, 0.50, 0.90, 0.05], "Phys_Bag": [0.65, 0.40, 0.90, 0.07],
	"Phys_Ponytail": [0.35, 0.25, 0.65, 0.04], "Phys_HairBun": [1.40, 0.45, 0.40, 0.05], "Phys_Headband": [0.20, 0.18, 0.55, 0.025],
	"Phys_BeltTail": [0.25, 0.22, 0.85, 0.03], "Phys_GiSkirt": [0.45, 0.30, 0.70, 0.05], "Phys_Apron": [0.35, 0.28, 0.90, 0.04],
	"Phys_Neckerchief": [0.30, 0.25, 0.75, 0.02], "Phys_Hood": [0.65, 0.45, 0.50, 0.06], "Phys_Drawstring": [0.20, 0.20, 0.95, 0.015],
	"Phys_Tie": [0.25, 0.22, 0.95, 0.02], "Phys_Badge": [0.40, 0.30, 1.00, 0.02],
}
const PLAIN := [0.35, 0.25, 0.75, 0.03]


## Adds the springs to a skeleton, or nothing when it has no such bones.
## `legs` are the two thighs to bump into: middle, radius and height, from the skeleton's own origin.
static func attach(skeleton: Skeleton3D, legs: Array = []) -> Swinging:
	var chains := PackedInt32Array()
	for bone in skeleton.get_bone_count():
		var above := skeleton.get_bone_parent(bone)
		if skeleton.get_bone_name(bone).begins_with("Phys_") and (above < 0 or not skeleton.get_bone_name(above).begins_with("Phys_")):
			chains.append(bone)
	if chains.is_empty():
		return null
	var springs := Swinging.new()
	skeleton.add_child(springs)
	for leg: Array in legs:
		var block := SpringBoneCollisionCapsule3D.new()
		block.radius = leg[1]
		block.height = leg[2]
		springs.add_child(block)
		block.position = leg[0]
	springs.setting_count = chains.size()
	for index in chains.size():
		var last := chains[index]
		while not skeleton.get_bone_children(last).is_empty():
			last = skeleton.get_bone_children(last)[0]
		var kind := springs.kind(skeleton.get_bone_name(chains[index]))
		springs.set_root_bone(index, chains[index])
		springs.set_end_bone(index, last)
		springs.set_stiffness(index, kind[0])
		springs.set_drag(index, kind[1])
		springs.set_gravity(index, kind[2])
		springs.set_radius(index, kind[3])
		springs.set_enable_all_child_collisions(index, not legs.is_empty())
	return springs


func kind(bone: String) -> Array:
	for start: String in KINDS:
		if bone.begins_with(start):
			return KINDS[start]
	return PLAIN
