class_name Shapes
## Box figures for heroes and companions without a real model yet, and the ring under every hero.


const PANTS := Color(0.2, 0.3, 0.55)
const GUN := Color(0.15, 0.15, 0.2)
## Where the head turns. Everything above it moves with the head.
const NECK := 1.42

static var _bare_head := false
static var _bare_back := false


## Only the body's mesh and the head's, with what would stick through a hat or a backpack left out.
static func hero_meshes(id: String, bare_head: bool, bare_back: bool) -> Array[Mesh]:
	_bare_head = bare_head
	_bare_back = bare_back
	var figure := hero(id)
	_bare_head = false
	_bare_back = false
	var shapes: Array[Mesh] = [figure.mesh, (figure.get_node("Head") as MeshInstance3D).mesh]
	figure.free()
	return shapes


## Placeholder heroes. Each has its own colour and head shape, to read from above.
static func hero(id: String) -> MeshInstance3D:
	var colour := Color(Db.row("characters", id)["colour"] as String)
	match id:
		"dot":
			var hair := Color(0.16, 0.09, 0.06)
			return _hero(colour, Color(0.78, 0.55, 0.38), 0.62, [
				[Vector3(0.5, 0.14, 0.5), Vector3(0, 1.84, 0), colour],
				[Vector3(0.4, 0.06, 0.26), Vector3(0, 1.8, 0.34), colour],
				[Vector3(0.18, 0.5, 0.18), Vector3(0, 1.5, -0.32), hair],
				[Vector3(0.5, 0.5, 0.3), Vector3(0, 1.05, -0.4), Color(0.72, 0.52, 0.32)],
			])
		"mark":
			var hair := Color(0.07, 0.07, 0.09)
			return _hero(colour, Color(0.6, 0.41, 0.28), 0.68, [
				[Vector3(0.5, 0.18, 0.5), Vector3(0, 1.86, -0.02), hair],
				[Vector3(0.62, 0.1, 0.14), Vector3(0, 1.96, 0), Color(0.9, 0.9, 0.95)],
				[Vector3(0.12, 0.24, 0.24), Vector3(-0.3, 1.64, 0), Color(0.9, 0.9, 0.95)],
				[Vector3(0.12, 0.24, 0.24), Vector3(0.3, 1.64, 0), Color(0.9, 0.9, 0.95)],
			])
		"roxy":
			var hair := Color(0.08, 0.06, 0.07)
			return _hero(Color(0.95, 0.94, 0.9), Color(0.42, 0.26, 0.17), 0.7, [
				[Vector3(0.5, 0.2, 0.5), Vector3(0, 1.84, -0.02), hair],
				[Vector3(0.26, 0.26, 0.26), Vector3(0, 2.02, -0.14), hair],
				[Vector3(0.52, 0.1, 0.52), Vector3(0, 1.74, 0), colour],
				[Vector3(0.74, 0.14, 0.54), Vector3(0, 0.78, 0), colour],
				[Vector3(0.1, 0.06, 0.5), Vector3(0.1, 1.72, -0.45), colour],
			])
		"aleika":
			var white := Color(0.97, 0.97, 0.95)
			return _hero(white, Color(0.84, 0.64, 0.48), 0.68, [
				[Vector3(0.5, 0.16, 0.5), Vector3(0, 1.8, -0.04), Color(0.13, 0.08, 0.06)],
				[Vector3(0.54, 0.4, 0.54), Vector3(0, 2.06, 0), white],
				[Vector3(0.52, 0.12, 0.3), Vector3(0, 1.36, 0.14), colour],
				[Vector3(0.6, 0.5, 0.06), Vector3(0, 0.7, 0.27), colour],
			])
		"red":
			return _hero(colour, Color(0.87, 0.68, 0.5), 0.76, [
				[Vector3(0.48, 0.1, 0.48), Vector3(0, 1.84, 0), Color(0.07, 0.07, 0.08)],
				[Vector3(0.12, 0.6, 0.06), Vector3(0, 1.05, 0.27), Color(0.12, 0.12, 0.16)],
				[Vector3(0.5, 0.55, 0.28), Vector3(0, 1.05, -0.38), Color(0.36, 0.4, 0.24)],
			])
	return _hero(colour, Color(0.95, 0.74, 0.58), 0.84, [
		[Vector3(0.56, 0.18, 0.62), Vector3(0, 1.86, 0.04), Color(1.0, 0.85, 0.1)],
	])


static func companion(kind: String) -> MeshInstance3D:
	if kind == "temp":
		return _hero(Color(0.62, 0.66, 0.74), Color(0.85, 0.68, 0.54), 0.58, [
			[Vector3(0.48, 0.1, 0.48), Vector3(0, 1.84, 0), Color(0.5, 0.34, 0.2)],
			[Vector3(0.22, 0.28, 0.06), Vector3(0, 1.1, 0.27), Color(0.95, 0.95, 0.95)],
		], true)
	return _figure([
		[Vector3(0.42, 0.3, 0.42), Vector3.ZERO, Color(0.9, 0.9, 0.95)],
		[Vector3(0.46, 0.1, 0.46), Vector3.ZERO, Color(0.56, 0.48, 1.0)],
		[Vector3(0.9, 0.04, 0.12), Vector3(0, 0.22, 0), GUN],
	])


## A ring in the hero's colour. A fainter copy shows through the crowd, so nobody gets lost in it.
static func ring(colour: Color) -> Node3D:
	var holder := Node3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = 0.66
	shape.outer_radius = 0.78
	shape.rings = 32
	shape.ring_segments = 4
	for through: bool in [false, true]:
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color(colour, 0.45 if through else 1.0)
		paint.no_depth_test = through
		if through:
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var view := MeshInstance3D.new()
		view.mesh = shape
		view.material_override = paint
		view.scale.y = 0.1
		view.position.y = 0.03
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(view)
	return holder


## With a gun of its own only for companions: a hero's gun and arms move, so BoxBody makes them.
static func _hero(shirt: Color, skin: Color, width: float, extras: Array, armed := false) -> MeshInstance3D:
	var held := [
		[Vector3(0.18, 0.2, 1.0), Vector3(-0.3, 1.05, 0.55), GUN],
		[Vector3(0.16, 0.16, 0.5), Vector3(-width * 0.5 - 0.04, 1.08, 0.2), skin],  # Right arm, to the trigger
		[Vector3(0.16, 0.16, 0.85), Vector3(0.08, 1.08, 0.45), skin, -0.85],  # Left arm, across to the barrel
	]
	extras = extras.filter(func(part: Array) -> bool:
		var at: Vector3 = part[1]
		return not (_bare_head and at.y > 1.55) and not (_bare_back and at.z < -0.25 and at.y < 1.55))
	var parts := [
		[Vector3(width, 0.75, 0.5), Vector3(0, 1.0, 0), shirt],
		[Vector3(0.46, 0.42, 0.46), Vector3(0, 1.6, 0), skin],
		[Vector3(0.28, 0.65, 0.3), Vector3(-0.2, 0.32, 0), PANTS],
		[Vector3(0.28, 0.65, 0.3), Vector3(0.2, 0.32, 0), PANTS],
	] + extras + (held if armed else [])
	var above := func(part: Array) -> bool: return part[1].y > NECK
	var figure := _figure(parts.filter(func(part: Array) -> bool: return not above.call(part)))
	var head := _figure(parts.filter(above), Vector3(0, NECK, 0))
	head.name = "Head"
	figure.add_child(head)
	figure.set_meta("skin", skin)
	figure.set_meta("width", width)
	return figure


## Built around `middle`, and put back there.
static func _figure(parts: Array, middle := Vector3.ZERO) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	var figure := MeshInstance3D.new()
	figure.mesh = _merge(parts, material, middle)
	figure.position = middle
	return figure


static func _merge(parts: Array, material: Material, middle: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		var box := BoxMesh.new()
		box.size = part[0]
		var arrays := box.get_mesh_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var turn := Basis(Vector3.UP, part[3] if part.size() > 3 else 0.0)
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			tool.set_color(part[2])
			tool.set_normal(turn * normals[index])
			tool.add_vertex(turn * points[index] + part[1] - middle)
	tool.index()
	tool.set_material(material)
	return tool.commit()
