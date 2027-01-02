class_name Tailor
## Cuts tops and trousers from a hero's own body, so they fit anyone and bend with the same bones.
## Also presses hair flat under a hat.

const KINDS: Array[String] = ["track", "tropical", "tuxedo", "plaid", "gold", "ducks"]
## How far cloth stands off the body, and the least after smoothing.
const LOOSE := 0.017
const LEAST := 0.009
## Skin further than this inside a hem is left out.
const TUCKED := 0.03
## Chad's own measures. Patterns are drawn for him and scaled to everyone else.
const CHEST_TO_NECK := 0.19
const HIPS_UP := 0.97
const ARMS: Array[String] = ["UpperArm", "LowerArm", "LowerArmTwist", "Hand"]
## The skull that hair is pressed onto, around the middle of the head.
const SKULL := Vector3(0.095, 0.095, 0.114)
const HAT_LINE := 0.031

## Cutting takes a moment, so each garment is kept.
static var _cut: Dictionary[String, ArrayMesh] = {}


static func paint(row: Dictionary) -> ShaderMaterial:
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://shaders/cloth.gdshader")
	cloth.set_shader_parameter("kind", KINDS.find(row["cloth"]))
	for i in 3:
		cloth.set_shader_parameter(["main", "second", "third"][i], Color(row["colours"][i] as String))
	return cloth


## A top or trousers for this body, with the same skin.
static func cut(body: MeshInstance3D, skeleton: Skeleton3D, slot: String) -> ArrayMesh:
	var key := "%s %s" % [_key(body.mesh), slot]
	if not _cut.has(key):
		_cut[key] = _make(body, skeleton, slot)
	return _cut[key]


static func _make(body: MeshInstance3D, skeleton: Skeleton3D, slot: String) -> ArrayMesh:
	var source := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var faces: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = source[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = source[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / points.size()
	var names := _bone_names(body, skeleton)
	# The body is split where its picture is. Cloth has no picture, so corners in the same place become one.
	var weld := PackedInt32Array()
	var seen: Dictionary[Vector3i, int] = {}
	var at := PackedVector3Array()
	var first := PackedInt32Array()
	for i in points.size():
		var spot := Vector3i((points[i] * 5000.0).round())
		if not seen.has(spot):
			seen[spot] = at.size()
			at.append(points[i])
			first.append(i)
		weld.append(seen[spot])
	var near: Array[PackedInt32Array] = []
	near.resize(at.size())
	var normals := PackedVector3Array()
	normals.resize(at.size())
	for f in range(0, faces.size(), 3):
		var c: Array[int] = [weld[faces[f]], weld[faces[f + 1]], weld[faces[f + 2]]]
		var n := (at[c[2]] - at[c[0]]).cross(at[c[1]] - at[c[0]])
		for k in 3:
			normals[c[k]] += n
			near[c[k]].append(c[(k + 1) % 3])
	# Smoothed twice, so pockets, straps and muscles only hint through.
	var smooth := at.duplicate()
	for pass_number in 3:
		var old := smooth.duplicate()
		for i in at.size():
			if near[i].size() > 1:
				var sum := Vector3.ZERO
				for other in near[i]:
					sum += old[other]
				smooth[i] = old[i].lerp(sum / near[i].size(), 0.6)
	var fit := Measure.new(skeleton)
	var place: Array[Vector4] = []
	var keep := PackedFloat32Array()
	for i in at.size():
		var n := normals[i].normalized()
		smooth[i] += n * LOOSE
		smooth[i] += n * maxf(0.0, LEAST - (smooth[i] - at[i]).dot(n))
		var bone := names[_main_bone(source, first[i])]
		place.append(fit.place(smooth[i], bone))
		keep.append(fit.inside(at[i], bone, slot))
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	if per == 8:
		out.set_skin_weight_count(SurfaceTool.SKIN_8_WEIGHTS)
	for f in range(0, faces.size(), 3):
		var c: Array[int] = [weld[faces[f]], weld[faces[f + 1]], weld[faces[f + 2]]]
		if maxf(keep[c[0]], maxf(keep[c[1]], keep[c[2]])) <= 0.0:
			continue
		# Cut straight along the hem: the part of the triangle that is inside, as a fan.
		var ring: Array[Array] = []
		for k in 3:
			var a := c[k]
			var b := c[(k + 1) % 3]
			if keep[a] > 0.0:
				ring.append([a, a, 0.0])
			if (keep[a] > 0.0) != (keep[b] > 0.0):
				ring.append([a, b, keep[a] / (keep[a] - keep[b])])
		for k in range(1, ring.size() - 1):
			for corner: Array in [ring[0], ring[k], ring[k + 1]]:
				var a: int = corner[0]
				var b: int = corner[1]
				var share: float = corner[2]
				var whose := a if keep[a] > 0.0 else b
				# A cut edge may lie between a sleeve and the body, so the pattern comes from the inside corner.
				var mapped := place[a].lerp(place[b], share) if place[a].w == place[b].w else place[whose]
				out.set_uv(Vector2(mapped.x, mapped.y))
				out.set_uv2(Vector2(mapped.z, mapped.w))
				out.set_normal(normals[a].lerp(normals[b], share).normalized())
				out.set_bones(bones.slice(first[whose] * per, (first[whose] + 1) * per))
				out.set_weights(weights.slice(first[whose] * per, (first[whose] + 1) * per))
				out.add_vertex(smooth[a].lerp(smooth[b], share))
	out.index()
	return out.commit()


## The same body without the skin that `slots` cover, so nothing pokes through, and with its hair pressed
## under a hat if `middle` of the head is given. Face shapes, weights and pictures stay.
static func under(body: MeshInstance3D, skeleton: Skeleton3D, slots: Array, hat: bool, middle: Vector3) -> Mesh:
	if slots.is_empty() and not hat:
		return body.mesh
	var key := "%s under %s %s" % [_key(body.mesh), slots, hat]
	if _cut.has(key):
		return _cut[key]
	var names := _bone_names(body, skeleton)
	var fit := Measure.new(skeleton)
	var neck := skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin.y
	var old := body.mesh as ArrayMesh
	var copy := ArrayMesh.new()
	copy.blend_shape_mode = old.blend_shape_mode
	for shape in old.get_blend_shape_count():
		copy.add_blend_shape(old.get_blend_shape_name(shape))
	for surface in old.get_surface_count():
		var arrays := old.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var hidden := PackedByteArray()
		hidden.resize(points.size())
		for i in points.size():
			var bone := names[_main_bone(arrays, i)]
			for slot: String in slots:
				if fit.inside(points[i], bone, slot) > TUCKED:
					hidden[i] = 1
			if hat and points[i].y > neck:
				var from := points[i] - middle
				var above := smoothstep(HAT_LINE - 0.02, HAT_LINE + 0.02, from.y)
				var reach := (from / SKULL).length()
				if above > 0.0 and reach > 1.0:
					points[i] = points[i].lerp(middle + from / reach, above)
		arrays[Mesh.ARRAY_VERTEX] = points
		var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var left := PackedInt32Array()
		for f in range(0, faces.size(), 3):
			if hidden[faces[f]] + hidden[faces[f + 1]] + hidden[faces[f + 2]] < 3:
				left.append_array(faces.slice(f, f + 3))
		arrays[Mesh.ARRAY_INDEX] = left
		var many := old.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, old.surface_get_blend_shape_arrays(surface), {}, many)
		copy.surface_set_material(surface, old.surface_get_material(surface))
	_cut[key] = copy
	return copy


static func _key(mesh: Mesh) -> String:
	return mesh.resource_path if mesh.resource_path else str(mesh.get_instance_id())


static func _bone_names(body: MeshInstance3D, skeleton: Skeleton3D) -> PackedStringArray:
	var names := PackedStringArray()
	for bind in body.skin.get_bind_count():
		var named := String(body.skin.get_bind_name(bind))
		names.append(named if named else skeleton.get_bone_name(body.skin.get_bind_bone(bind)))
	return names


## The bone that moves this corner most.
static func _main_bone(arrays: Array, corner: int) -> int:
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per: int = weights.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var most := corner * per
	for slot in range(most + 1, most + per):
		if weights[slot] > weights[most]:
			most = slot
	return arrays[Mesh.ARRAY_BONES][most]


## Where the parts of one body are, taken from its bones at rest.
class Measure:
	var chest: Vector3
	var hips: Vector3
	var neck: Vector3
	var tall: float
	var low: float
	var arms: Dictionary[String, Array] = {}
	var legs: Dictionary[String, Array] = {}

	func _init(skeleton: Skeleton3D) -> void:
		var rest := func(bone: String) -> Vector3: return skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin
		chest = rest.call("UpperChest")
		hips = rest.call("Hips")
		neck = rest.call("Neck")
		tall = (neck.y - chest.y) / CHEST_TO_NECK
		low = hips.y / HIPS_UP
		for side: String in ["Left", "Right"]:
			arms[side] = [rest.call(side + "UpperArm"), rest.call(side + "LowerArm"), rest.call(side + "Hand")]
			legs[side] = [rest.call(side + "UpperLeg"), rest.call(side + "LowerLeg"), rest.call(side + "Foot")]

	## The place in the pattern: x, y, z, and 0 for the torso, 1 for a sleeve, 2 for a leg.
	func place(at: Vector3, bone: String) -> Vector4:
		if _on_arm(bone):
			var joints := arms["Left" if bone.begins_with("Left") else "Right"]
			var upper := bone.ends_with("UpperArm")
			var from: Vector3 = joints[0 if upper else 1]
			var way: Vector3 = (joints[1 if upper else 2] - from).normalized()
			var along := (at - from).dot(way)
			var off := (at - from) - way * along
			# Zero is the outside of the arm.
			var outside := Vector3.UP - way * way.y
			var round_arm := outside.normalized().signed_angle_to(off.normalized(), way) * 0.07
			return Vector4(round_arm, (along + (0.0 if upper else joints[0].distance_to(joints[1]))) / tall, 0, 1)
		if "Leg" in bone or "Foot" in bone or "Toes" in bone or at.y < hips.y - 0.04 * low:
			# From the middle of the leg, which may stand askew. 0.13 is the outside half on Chad.
			var joints := legs["Left" if at.x > 0.0 else "Right"]
			var middle := joints[0] as Vector3
			for i in 2:
				if at.y < joints[i].y:
					middle = joints[i].lerp(joints[i + 1], clampf((joints[i].y - at.y) / (joints[i].y - joints[i + 1].y), 0.0, 1.0))
			return Vector4(0.13 + (at.x - middle.x) * signf(at.x), at.y - hips.y, at.z - middle.z, 2) / Vector4(1, low, low, 1)
		return Vector4(at.x, at.y - chest.y, at.z, 0) / Vector4(tall, tall, tall, 1)

	## Above zero where the garment is, in metres from its hem.
	func inside(at: Vector3, bone: String, slot: String) -> float:
		if bone in ["Head", "Jaw", "LeftBrow", "RightBrow"]:
			return -0.1
		if slot == "legs":
			if _on_arm(bone) or "Foot" in bone or "Toes" in bone:
				return -0.05
			# Whatever hangs from the belt stays outside.
			return minf(minf(hips.y + 0.045 * low - at.y, at.y - 0.13 * low), (0.235 if bone == "Hips" else 0.285) * low - absf(at.x))
		if _on_arm(bone):
			var joints := arms["Left" if bone.begins_with("Left") else "Right"]
			return (joints[2] - at).dot((joints[2] - joints[1]).normalized()) - 0.005
		if "Leg" in bone:
			return minf(at.y - hips.y + 0.06 * low, 0.24 * low - absf(at.x))
		# A round neck, lower in front.
		var collar := Vector2(at.x - neck.x, at.z - neck.z - 0.01).length() - 0.085 * tall
		var throat := maxf(collar, neck.y - 0.01 - at.y - 0.5 * maxf(0.0, at.z))
		return minf(minf(throat, at.y - hips.y + 0.06 * low), (0.24 if at.y < hips.y + 0.1 else 9.0) - absf(at.x))

	func _on_arm(bone: String) -> bool:
		for name: String in ARMS:
			if bone.ends_with(name):
				return true
		return false
