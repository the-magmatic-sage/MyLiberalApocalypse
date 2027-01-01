extends SceneTree
## Lets the crowd fall as ragdolls. Run after pack_crowd.gd:
##   godot --headless --path . -s tools/sculpt/pack_joints.gd
## Reads the zombie's skeleton and writes (1) where its 14 joints are in every baked frame, and
## (2) which two parts of the body each point of the crowd mesh belongs to, as CUSTOM0.

const RIG := "res://tools/rigs/zombie_rig.glb"
const MESH := "res://assets/models/crowd.res"
## Clip, and how much of it make_crowd.py baked, in the order of CrowdLook.CLIPS.
const CLIPS := [["Idle", 1.0], ["Walk", 1.0], ["Run", 0.5], ["Attack", 1.0]]
## First match wins. Parts are numbered as in Ragdoll.
const PART_OF := [["RightUpperArm", 5], ["RightLowerArm", 6], ["RightHand", 6], ["RArmDigit", 6],
	["LeftUpperArm", 3], ["LeftLowerArm", 4], ["LeftHand", 4], ["LArmDigit", 4],
	["LeftUpperLeg", 7], ["LeftLowerLeg", 8], ["LeftFoot", 8], ["LeftToes", 8],
	["RightUpperLeg", 9], ["RightLowerLeg", 10], ["RightFoot", 10], ["RightToes", 10],
	["Shoulder", 1], ["Chest", 1], ["Ribcage", 1], ["Neck", 1], ["Hips", 0], ["Spine", 0], ["Root", 0]]
const HEAD := 2
const SIGN_KINDS := [8, 9]
const HEAD_KINDS := [4, 5, 6, 7, 10, 11]


func _initialize() -> void:
	var rig: Node3D = load(RIG).instantiate()
	root.add_child(rig)
	await process_frame
	var skeleton: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = rig.find_children("*", "AnimationPlayer", true, false)[0]
	var skinned: MeshInstance3D = rig.find_children("*", "MeshInstance3D", true, false)[0]
	var joints := PackedVector3Array()
	for c in CLIPS.size():
		player.play(CLIPS[c][0])
		var frames := int(CrowdLook.CLIPS[c].y)
		for k in frames:
			player.seek(player.current_animation_length * float(CLIPS[c][1]) * k / frames, true)
			joints.append_array(Ragdoll.joints_of(skeleton))
	_write_mesh(skeleton, skinned, player)
	var look := CrowdJoints.new()
	look.joints = joints
	ResourceSaver.save(look, "res://assets/models/crowd_joints.res", ResourceSaver.FLAG_COMPRESS)
	print("packed ", joints.size() / Ragdoll.JOINTS, " frames of joints")
	quit()


func _write_mesh(skeleton: Skeleton3D, skinned: MeshInstance3D, player: AnimationPlayer) -> void:
	# Both meshes are compared in the first baked frame, where the crowd mesh was saved.
	player.play("Idle")
	player.seek(0.0, true)
	var source := skinned.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = source[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = source[Mesh.ARRAY_WEIGHTS]
	var rest: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var skin := skinned.skin
	var moves: Array[Transform3D] = []
	var parts := PackedInt32Array()
	for b in skin.get_bind_count():
		var bone := skin.get_bind_bone(b)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(b))
		moves.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(b))
		var part := HEAD
		for row: Array in PART_OF:
			if skeleton.get_bone_name(bone).contains(row[0]):
				part = row[1]
				break
		parts.append(part)
	var each := bones.size() / rest.size()
	var posed := PackedVector3Array()
	for i in rest.size():
		var at := Vector3.ZERO
		for k in each:
			at += moves[bones[i * each + k]] * rest[i] * weights[i * each + k]
		posed.append(at)
	var mesh: ArrayMesh = load(MESH)
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var kinds: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var custom := PackedFloat32Array()
	var worst := 0.0
	for p in points.size():
		var kind := int(kinds[p].x + 0.5)
		if kind in SIGN_KINDS or kind in HEAD_KINDS:
			custom.append_array([1.0 if kind in SIGN_KINDS else 2.0, 0.0, 0.0, 0.0])
			continue
		var best := 0
		for i in posed.size():
			if posed[i].distance_squared_to(points[p]) < posed[best].distance_squared_to(points[p]):
				best = i
		worst = maxf(worst, posed[best].distance_to(points[p]))
		var share := PackedFloat32Array()
		share.resize(Ragdoll.PARTS)
		for k in each:
			share[parts[bones[best * each + k]]] += weights[best * each + k]
		var first := 0
		for s in Ragdoll.PARTS:
			if share[s] > share[first]:
				first = s
		var second := 0 if first != 0 else 1
		for s in Ragdoll.PARTS:
			if s != first and share[s] > share[second]:
				second = s
		custom.append_array([first, second, share[second] / (share[first] + share[second]), 0.0])
	arrays[Mesh.ARRAY_CUSTOM0] = custom
	var packed := ArrayMesh.new()
	packed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	ResourceSaver.save(packed, MESH, ResourceSaver.FLAG_COMPRESS)
	print("furthest match between the rig and the crowd mesh: %.4f m" % worst)
