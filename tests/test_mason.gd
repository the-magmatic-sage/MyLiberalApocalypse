extends RefCounted
## Mason: no point gets lost, round things face outwards, and every material has its picture.


func _count(mason: Mason) -> int:
	var arrays := (mason.finish().mesh as ArrayMesh).surface_get_arrays(0)
	return (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()


func test_every_kind_of_face_can_share_a_mesh(t: Node) -> void:
	# The first point decides which fields a mesh has. Later points with other fields would be dropped.
	for first in 2:
		var mason := Mason.new()
		if first == 0:
			mason.tri(Vector3.ZERO, Vector3.UP, Vector3.RIGHT, Color.WHITE)
		mason.box(Vector3.ZERO, Vector3.ONE, Color.WHITE)
		mason.arch(Vector3.ZERO, Vector3.BACK, 1.0, Color.WHITE, 8)
		mason.column(Vector3.ZERO, 1.0, 1.0, 1.0, Color.WHITE, 8, false)
		if first == 1:
			mason.tri(Vector3.ZERO, Vector3.UP, Vector3.RIGHT, Color.WHITE)
		var count := _count(mason)
		t.check(count == 3 + 30 + 24 + 48, "%d points, not 105" % count)


func test_round_things_face_outwards(t: Node) -> void:
	var shapes: Dictionary[String, Callable] = {
		"ball": func(m: Mason) -> void: m.ball(Vector3.ZERO, Vector3.ONE, Color.WHITE),
		"bush": func(m: Mason) -> void: m.bush(Vector3.ZERO, Vector3.ONE, Color.WHITE),
		"hedge": func(m: Mason) -> void: m.hedge(Rect2(-3, -0.5, 6, 1), 1.0, Color.WHITE),
		"barrel": func(m: Mason) -> void: m.barrel(Vector3(-1, 0, 0), Vector3(1, 0, 0), 1.0, 1.0, Color.WHITE),
		"rounded": func(m: Mason) -> void: m.rounded(Vector3(0, -0.5, 0), Vector3.ONE, 0.2, Color.WHITE),
		"lathe": func(m: Mason) -> void: m.lathe(Vector3.ZERO, [Vector2(1, -1), Vector2(1, 1)], Color.WHITE),
		"tube": func(m: Mason) -> void: m.tube([Vector3(0, -1, 0), Vector3(0, 1, 0)] as Array[Vector3], 0.5, 0.5, Color.WHITE),
	}
	for name_ in shapes:
		var mason := Mason.new()
		shapes[name_].call(mason)
		var arrays := (mason.finish().mesh as ArrayMesh).surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var wrong := 0
		for i in range(0, index.size(), 3):
			var a := points[index[i]]
			var b := points[index[i + 1]]
			var c := points[index[i + 2]]
			var face := (c - a).cross(b - a)
			# The winding must agree with the light, or the face turns dark.
			if face.length() > 0.0001 and face.dot(normals[index[i]] + normals[index[i + 1]] + normals[index[i + 2]]) < 0.0:
				wrong += 1
		t.check(wrong == 0, "%s has %d faces turned the wrong way" % [name_, wrong])
		var out := 0
		for i in points.size():
			out += 1 if normals[i].dot(points[i]) > -0.05 else 0
		t.check(out > points.size() * 0.9, "%s should face outwards" % name_)


func test_every_material_has_its_picture(t: Node) -> void:
	for name_: String in ["surface", "relief"]:
		var pictures: TextureLayered = load(Mason.WALLS + name_ + ".png")
		t.check(pictures.get_layers() == 10, "%s should be %s" % [pictures.get_layers(), 10])
		t.check(pictures.get_width() == 256, "%s should be %s" % [pictures.get_width(), 256])
	var seen := {}
	for code: float in [Mason.PLASTER, Mason.SIDING, Mason.STONE, Mason.SHINGLES, Mason.METAL, Mason.GLASS_LIT, Mason.GLASS, Mason.CLOTH, Mason.BARK, Mason.LEAF, Mason.WOOD, Mason.BRICK]:
		# The colour is stored in 8 bits, and the shader reads steps of 0.05 back from it.
		var stored := roundi(roundi(code * 255.0) / 255.0 * 20.0)
		t.check(absf(stored * 0.05 - code) < 0.001, "%s is not a step of 0.05" % code)
		seen[stored] = true
	t.check(seen.size() == 12, "%s should be %s" % [seen.size(), 12])
