class_name HeroFall
extends RefCounted
## A knocked-out hero. The ragdoll moves the same hips, spine and IK targets that the walk does.

## Ragdoll parts that place bones, and those whose far end a hand or foot follows.
const BONES: Dictionary[int, String] = {0: "Hips", 1: "UpperChest", 2: "Head"}
const ENDS: Dictionary[int, String] = {4: "LeftHand", 6: "RightHand", 8: "LeftFoot", 10: "RightFoot"}

var _ragdoll := Ragdoll.new()
var _from: Dictionary[String, Transform3D] = {}


func _init(ik: FullBodyIK, push: Vector3, carried: Vector3) -> void:
	var skeleton := ik.skeleton
	_ragdoll.start(Ragdoll.joints_of(skeleton), push, carried)
	for bone: String in BONES.values():
		_from[bone] = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	for end: String in ik.targets:
		_from[end] = ik.targets[end].global_transform


func pose(ik: FullBodyIK, delta: float) -> void:
	var skeleton := ik.skeleton
	_ragdoll.step(delta)
	var moves := _ragdoll.moves()
	var inside := skeleton.global_transform.affine_inverse()
	for part: int in BONES:
		var place := inside * moves[part] * _from[BONES[part]]
		skeleton.set_bone_global_pose(skeleton.find_bone(BONES[part]), Transform3D(place.basis.orthonormalized(), place.origin))
	for part: int in ENDS:
		var end: String = ENDS[part]
		var joint := Ragdoll.PART_TO[part]
		ik.targets[end].global_transform = Transform3D((moves[part] * _from[end]).basis, _ragdoll.at[joint])
		var bent := _ragdoll.at[Ragdoll.PART_FROM[part]]
		var line := (_ragdoll.at[Ragdoll.PART_FROM[part - 1]] + _ragdoll.at[joint]) * 0.5
		ik.poles[end].global_position = bent + (bent - line).normalized() * 0.5
