class_name Swinging
extends SpringBoneSimulator3D
## Lets things on small bones of their own swing, drag and fall back: tools on a belt, tails of hair, ties.
## Any bone chain whose first bone starts with "Phys_" is picked up by itself. Based on Engelbert's import script.

## How each kind moves: stiffness, drag, gravity, radius in metres.
const KINDS := {
	"Phys_Hammer": [0.70, 0.45, 1.00, 0.04], "Phys_ToolPouch": [1.40, 0.50, 0.90, 0.05], "Phys_Bag": [0.65, 0.40, 0.90, 0.07],
	"Phys_Ponytail": [0.35, 0.25, 0.65, 0.04], "Phys_HairBun": [1.40, 0.45, 0.40, 0.05], "Phys_Headband": [0.20, 0.18, 0.55, 0.025],
	"Phys_BeltTail": [0.25, 0.22, 0.85, 0.03], "Phys_GiSkirt": [0.45, 0.30, 0.70, 0.05], "Phys_Apron": [1.2, 0.45, 0.60, 0.04],
	"Phys_Neckerchief": [0.30, 0.25, 0.75, 0.02], "Phys_Hood": [0.65, 0.45, 0.50, 0.06], "Phys_Drawstring": [0.20, 0.20, 0.95, 0.015],
	"Phys_Tie": [0.25, 0.22, 0.95, 0.02], "Phys_Badge": [0.40, 0.30, 1.00, 0.02],
}
## Wide cloth in front of the legs. Running speed doesn't blow these back, or they would end up between the legs.
const STILL_AIR: Array[String] = ["Phys_Apron"]
const PLAIN := [0.35, 0.25, 0.75, 0.03]

var _body: Skeleton3D
## Each capsule, and the two bones of the body it lies between.
var _blocks: Dictionary[SpringBoneCollisionCapsule3D, PackedInt32Array] = {}


## Adds the springs to a skeleton, or nothing when it has no such bones.
## `collide` is what they bump into: [bone, bone, radius], on the skeleton of the `body`. See HeroFit.
static func attach(skeleton: Skeleton3D, body: Skeleton3D = null, collide: Array = []) -> Swinging:
	var chains := PackedInt32Array()
	for bone in skeleton.get_bone_count():
		var above := skeleton.get_bone_parent(bone)
		if skeleton.get_bone_name(bone).begins_with("Phys_") and (above < 0 or not skeleton.get_bone_name(above).begins_with("Phys_")):
			chains.append(bone)
	if chains.is_empty():
		return null
	var springs := Swinging.new()
	skeleton.add_child(springs)
	springs._body = body
	for row: Array in collide:
		var block := SpringBoneCollisionCapsule3D.new()
		var ends := PackedInt32Array([body.find_bone(row[0]), body.find_bone(row[1])])
		block.radius = row[2]
		block.height = body.get_bone_global_rest(ends[0]).origin.distance_to(body.get_bone_global_rest(ends[1]).origin) + block.radius * 2.0
		springs.add_child(block)
		springs._blocks[block] = ends
	if not collide.is_empty():
		body.skeleton_updated.connect(springs._follow)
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
		if STILL_AIR.any(func(start: String) -> bool: return skeleton.get_bone_name(chains[index]).begins_with(start)):
			springs.set_center_from(index, SpringBoneSimulator3D.CENTER_FROM_NODE)
			springs.set_center_node(index, springs.get_path_to(skeleton))
		springs.set_enable_all_child_collisions(index, not collide.is_empty())
	return springs


func kind(bone: String) -> Array:
	for start: String in KINDS:
		if bone.begins_with(start):
			return KINDS[start]
	return PLAIN


## Lays the capsules along the bones of the body as it stands now.
func _follow() -> void:
	var to_here := get_skeleton().global_transform.affine_inverse() * _body.global_transform
	for block in _blocks:
		var from := to_here * _body.get_bone_global_pose(_blocks[block][0]).origin
		var to := to_here * _body.get_bone_global_pose(_blocks[block][1]).origin
		if not from.is_equal_approx(to):
			block.transform = Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5)
