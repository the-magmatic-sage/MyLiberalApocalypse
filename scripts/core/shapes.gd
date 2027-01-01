class_name Shapes
## Placeholder toy figures built from boxes. Real models replace these later.


static func zombie_mesh() -> ArrayMesh:
	var skin := Color(0.45, 0.72, 0.42)
	var shirt := Color(0.36, 0.33, 0.55)
	var parts := [
		[Vector3(0.55, 0.6, 0.35), Vector3(0, 0.85, 0), shirt],
		[Vector3(0.42, 0.42, 0.42), Vector3(0, 1.38, 0), skin],
		[Vector3(0.14, 0.14, 0.6), Vector3(-0.32, 1.0, 0.38), skin],
		[Vector3(0.14, 0.14, 0.6), Vector3(0.32, 1.0, 0.38), skin],
		[Vector3(0.2, 0.55, 0.22), Vector3(-0.15, 0.28, 0), Color(0.2, 0.2, 0.28)],
		[Vector3(0.2, 0.55, 0.22), Vector3(0.15, 0.28, 0), Color(0.2, 0.2, 0.28)],
	]
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/swarm.gdshader")
	return _merge(parts, material)


static func chad() -> MeshInstance3D:
	var orange := Color(1.0, 0.48, 0.08)
	var skin := Color(0.95, 0.74, 0.58)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	var figure := MeshInstance3D.new()
	figure.mesh = _merge([
		[Vector3(0.8, 0.75, 0.5), Vector3(0, 1.0, 0), orange],
		[Vector3(0.46, 0.42, 0.46), Vector3(0, 1.6, 0), skin],
		[Vector3(0.56, 0.18, 0.62), Vector3(0, 1.86, 0.04), Color(1.0, 0.85, 0.1)],
		[Vector3(0.18, 0.2, 1.0), Vector3(0.34, 1.05, 0.55), Color(0.15, 0.15, 0.2)],
		[Vector3(0.28, 0.65, 0.3), Vector3(-0.2, 0.32, 0), Color(0.2, 0.3, 0.55)],
		[Vector3(0.28, 0.65, 0.3), Vector3(0.2, 0.32, 0), Color(0.2, 0.3, 0.55)],
	], material)
	return figure


static func _merge(parts: Array, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		var box := BoxMesh.new()
		box.size = part[0]
		var arrays := box.get_mesh_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			tool.set_color(part[2])
			tool.set_normal(normals[index])
			tool.add_vertex(points[index] + part[1])
	tool.index()
	tool.set_material(material)
	return tool.commit()
