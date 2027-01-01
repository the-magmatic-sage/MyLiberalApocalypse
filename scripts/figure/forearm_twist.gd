class_name ForearmTwist
extends SkeletonModifier3D
## Gives half of each hand's roll to a bone halfway down the forearm, so the wrist never looks wrung out.


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	for side: String in ["Left", "Right"]:
		var twist := skeleton.find_bone(side + "LowerArmTwist")
		if twist < 0:
			continue
		var lower := skeleton.find_bone(side + "LowerArm")
		var hand := skeleton.find_bone(side + "Hand")
		var along := skeleton.get_bone_rest(hand).origin.normalized()
		var turned := (skeleton.get_bone_global_pose(lower).basis.inverse() * skeleton.get_bone_global_pose(hand).basis).get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(twist, Quaternion.IDENTITY.slerp(roll(turned, along), 0.5))


## The part of a turn that goes round `axis`.
static func roll(turn: Quaternion, axis: Vector3) -> Quaternion:
	var part := axis * Vector3(turn.x, turn.y, turn.z).dot(axis)
	var out := Quaternion(part.x, part.y, part.z, turn.w)
	return out.normalized() if out.length_squared() > 0.000001 else Quaternion.IDENTITY
