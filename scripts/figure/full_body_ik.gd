class_name FullBodyIK
extends Node3D
## Full-body IK for any figure whose bones use Godot's humanoid names (Hips, LeftHand, ...).
## Move and turn `targets`; the arms and legs follow. Put poses on the other bones from `posing`,
## which runs before the limbs are solved. Positions are in the skeleton's own space.

signal posing(skeleton: Skeleton3D, delta: float)

const HANDS: Array[String] = ["LeftHand", "RightHand"]
const FEET: Array[String] = ["LeftFoot", "RightFoot"]
const LIMBS := {
	"LeftHand": ["LeftUpperArm", "LeftLowerArm"], "RightHand": ["RightUpperArm", "RightLowerArm"],
	"LeftFoot": ["LeftUpperLeg", "LeftLowerLeg"], "RightFoot": ["RightUpperLeg", "RightLowerLeg"],
}

## Where each hand and foot should go, by bone name.
var targets: Dictionary[String, Node3D] = {}
## Which way each elbow and knee points, by the same names.
var poles: Dictionary[String, Node3D] = {}
var skeleton: Skeleton3D


## Adds the solver to a figure. It starts in the figure's rest pose.
static func attach(to: Skeleton3D) -> FullBodyIK:
	var body := FullBodyIK.new()
	body.name = "FullBodyIK"
	body.skeleton = to
	to.add_child(body)
	body._build()
	return body


static func missing_bones(of: Skeleton3D) -> Array[String]:
	var missing: Array[String] = []
	for end: String in LIMBS:
		for bone: String in [end] + LIMBS[end]:
			if of.find_bone(bone) < 0:
				missing.append(bone)
	return missing


func _build() -> void:
	var before := Step.new()
	before.work = func(delta: float) -> void: posing.emit(skeleton, delta)
	skeleton.add_child(before)
	var solver := TwoBoneIK3D.new()
	skeleton.add_child(solver)
	solver.setting_count = LIMBS.size()
	var index := 0
	for end: String in LIMBS:
		var rest := _rest(end)
		var middle := _rest(LIMBS[end][1])
		targets[end] = _marker(end, Transform3D(Basis.IDENTITY, rest.origin))
		var out := Vector3(signf(rest.origin.x) * 0.3, -0.5, -0.5) if end in HANDS else Vector3(0, 0, 1.5)
		poles[end] = _marker(end + "Pole", Transform3D(Basis.IDENTITY, middle.origin + out))
		solver.set_root_bone_name(index, LIMBS[end][0])
		solver.set_middle_bone_name(index, LIMBS[end][1])
		solver.set_end_bone_name(index, end)
		solver.set_target_node(index, solver.get_path_to(targets[end]))
		solver.set_pole_node(index, solver.get_path_to(poles[end]))
		index += 1
	var after := Step.new()
	after.work = _turn_ends
	skeleton.add_child(after)


func _marker(title: String, place: Transform3D) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = title
	add_child(marker)
	marker.transform = place
	return marker


func _rest(bone: String) -> Transform3D:
	return skeleton.get_bone_global_rest(skeleton.find_bone(bone))


## The solver only places hands and feet, so turn them to match their targets here.
func _turn_ends(_delta: float) -> void:
	for end: String in targets:
		var bone := skeleton.find_bone(end)
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = targets[end].basis.orthonormalized() * _rest(end).basis
		skeleton.set_bone_global_pose(bone, pose)


class Step:
	extends SkeletonModifier3D
	## Runs a function at this place in the skeleton's order of work.
	var work: Callable

	func _process_modification_with_delta(delta: float) -> void:
		work.call(delta)
