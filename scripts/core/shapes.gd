class_name Shapes
## The figures on screen: the sculpted zombie, and Gus as placeholder boxes.


static func zombie_mesh() -> Mesh:
	var scene: Node = (load("res://assets/models/follower.glb") as PackedScene).instantiate()
	var model := scene.find_children("*", "MeshInstance3D")[0] as MeshInstance3D
	var mesh := model.mesh
	scene.free()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/swarm.gdshader")
	material.set_shader_parameter("colour_map", load("res://assets/models/follower_colour.png"))
	material.set_shader_parameter("normal_map", load("res://assets/models/follower_normal.png"))
	mesh.surface_set_material(0, material)
	return mesh


static func gus() -> MeshInstance3D:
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
