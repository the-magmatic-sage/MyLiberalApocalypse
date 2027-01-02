class_name HeroLegs
## Sets a hero's feet where Footwork or a move of Act wants them, and keeps the hips in reach of them.

## Furthest the hips drop so that both feet reach the ground.
const MOST_DROP := 0.3


static func place(ik: FullBodyIK, feet: Footwork, act: Act, rest: Dictionary[String, Transform3D]) -> void:
	var inside := ik.skeleton.global_transform.affine_inverse()
	var whole := act.whole_body()
	for side in 2:
		var title := FullBodyIK.FEET[side]
		var ankle := inside * feet.feet[side].ankle
		ankle = Transform3D(ankle.basis.orthonormalized(), ankle.origin)
		var knee := ankle.origin * Vector3(1, 0, 1) + ankle.basis * Vector3(0, 0.6, 1.5)
		var moved := act.left if side == 0 else act.right
		if moved.w > 0.0:
			# The move has this foot. It hangs from the body, toes up when it is kicked high.
			var at := Vector3(moved.x, moved.y + rest[title].origin.y, moved.z)
			ankle = ankle.interpolate_with(whole * Transform3D(Basis(Vector3.RIGHT, -minf(moved.y, 1.0)), at), moved.w)
			knee = knee.lerp(whole * (at * Vector3(1, 0.5, 1) + Vector3(0, 0.8, 1.5)), moved.w)
		ik.targets[title].transform = ankle
		ik.poles[title].position = knee


## The hips sink as far as the lower foot on the ground needs, as on a slope or in a long stride.
static func reachable(at: Vector3, turned: Basis, ik: FullBodyIK, feet: Footwork, act: Act, rest: Dictionary[String, Transform3D]) -> float:
	var height := at.y
	for side in 2:
		if not feet.feet[side].planted or (act.left if side == 0 else act.right).w > 0.3:
			continue
		var leg := FullBodyIK.LIMBS[FullBodyIK.FEET[side]] as Array
		var hip := turned * (rest[leg[0]].origin - rest["Hips"].origin)
		var foot := ik.targets[FullBodyIK.FEET[side]].position
		var length := (rest[leg[0]].origin.distance_to(rest[leg[1]].origin) + rest[leg[1]].origin.distance_to(rest[FullBodyIK.FEET[side]].origin)) * 0.985
		var gap := Vector2(at.x + hip.x - foot.x, at.z + hip.z - foot.z).length_squared()
		height = minf(height, foot.y + sqrt(maxf(0.0, length * length - gap)) - hip.y)
	return maxf(height, at.y - MOST_DROP)
