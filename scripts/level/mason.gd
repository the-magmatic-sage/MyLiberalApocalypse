class_name Mason
## Builds static scenery as one mesh of coloured boxes and cones, so a whole suburb is one draw call.

## What a colour is made of, kept in its alpha. Plain paint is 1. Read by shaders/scenery.gdshader.
const METAL := 0.75
const LEAF := 0.5
const BRICK := 0.25

static var _paint: ShaderMaterial

var _solid := SurfaceTool.new()


func _init() -> void:
	_solid.begin(Mesh.PRIMITIVE_TRIANGLES)


## `at` is the middle of the bottom face.
func box(at: Vector3, size: Vector3, colour: Color, turn := 0.0) -> void:
	var half := size * 0.5
	var basis := Basis(Vector3.UP, turn)
	var middle := at + Vector3(0, half.y, 0)
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			if axis == 1 and side < 0.0:
				continue  # Nobody sees the underside.
			var out := Vector3.ZERO
			out[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := out.cross(u)
			var centre := out * half
			quad(middle + basis * (centre + (-u - v) * half), middle + basis * (centre + (-u + v) * half),
				middle + basis * (centre + (u + v) * half), middle + basis * (centre + (u - v) * half), colour)


## Four corners, clockwise seen from the front.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	tri(a, b, c, colour)
	tri(a, c, d, colour)


func tri(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	_solid.set_normal((c - a).cross(b - a).normalized())
	for point in [a, b, c]:
		_solid.set_color(colour)
		_solid.add_vertex(point)


## A roof with four slopes over a rectangle on the ground plan.
func roof(area: Rect2, bottom: float, height: float, colour: Color) -> void:
	var a := Vector3(area.position.x, bottom, area.position.y)
	var b := Vector3(area.end.x, bottom, area.position.y)
	var c := Vector3(area.end.x, bottom, area.end.y)
	var d := Vector3(area.position.x, bottom, area.end.y)
	var middle := area.get_center()
	var run := maxf(0.0, absf(area.size.x - area.size.y) * 0.5)
	var along := Vector3(run, 0, 0) if area.size.x > area.size.y else Vector3(0, 0, run)
	var top := Vector3(middle.x, bottom + height, middle.y)
	var one := top - along
	var two := top + along
	if area.size.x > area.size.y:
		quad(a, b, two, one, colour)
		quad(c, d, one, two, colour.darkened(0.12))
		tri(b, c, two, colour.darkened(0.06))
		tri(d, a, one, colour.darkened(0.06))
	else:
		tri(a, b, one, colour)
		tri(c, d, two, colour.darkened(0.12))
		quad(b, c, two, one, colour.darkened(0.06))
		quad(d, a, one, two, colour.darkened(0.06))


## A round column, cone or blob slice: radius at the bottom and at the top.
func column(at: Vector3, low: float, high: float, height: float, colour: Color, sides := 10, lid := true) -> void:
	for i in sides:
		var one := Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
		var two := Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
		var up := Vector3(0, height, 0)
		quad(at + two * low, at + two * high + up, at + one * high + up, at + one * low, colour)
		if lid and high > 0.01:
			tri(at + up, at + up + one * high, at + up + two * high, colour)


## A faceted ball.
func ball(at: Vector3, size: Vector3, colour: Color, sides := 9, rows := 5) -> void:
	for r in rows:
		for i in sides:
			var corners: Array[Vector3] = []
			for p: Vector2i in [Vector2i(i + 1, r), Vector2i(i + 1, r + 1), Vector2i(i, r + 1), Vector2i(i, r)]:
				var up := PI * p.y / rows - PI / 2
				var round_it := TAU * p.x / sides
				corners.append(at + Vector3(cos(round_it) * cos(up), sin(up), sin(round_it) * cos(up)) * size)
			if r > 0:
				tri(corners[0], corners[2], corners[3], colour)
			if r < rows - 1:
				tri(corners[0], corners[1], corners[2], colour)


## With `glow` it ignores the light and shines. Over 1 it blooms.
func finish(glowing := false, glow := 1.0) -> MeshInstance3D:
	_solid.index()
	if glowing:
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(glow, glow, glow)
		_solid.set_material(material)
	else:
		if _paint == null:
			_paint = ShaderMaterial.new()
			_paint.shader = load("res://shaders/scenery.gdshader")
			Terrain.dress(_paint)
		_solid.set_material(_paint)
	var view := MeshInstance3D.new()
	view.mesh = _solid.commit()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view
