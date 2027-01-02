class_name Mason
## Builds static scenery as one mesh of coloured boxes and cones, so a whole suburb is one draw call.

## What a colour is made of, kept in its alpha. Plain paint is 1. Read by shaders/scenery.gdshader.
const PLASTER := 0.95
const SIDING := 0.9
const STONE := 0.85
const SHINGLES := 0.8
const METAL := 0.75
const GLASS_LIT := 0.7
const GLASS := 0.65
const CLOTH := 0.6
const BARK := 0.55
const LEAF := 0.5
const WOOD := 0.45
const BRICK := 0.25
const WALLS := "res://assets/walls/"

## Tells the shader that a face is part of something round, where a UV2 above zero is half the size of a flat plate.
const CURVED := Vector2(-1, -1)

static var _paint: ShaderMaterial

var _solid := SurfaceTool.new()


func _init() -> void:
	_solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Every point needs the same fields as the first one, or it is dropped.
	_solid.set_uv(Vector2.ZERO)
	_solid.set_uv2(Vector2.ZERO)


## `at` is the middle of the bottom face. Each side also carries where its edges are, so the shader can round
## and wear them without a single extra triangle.
func box(at: Vector3, size: Vector3, colour: Color, turn := 0.0) -> void:
	var half := size * 0.5
	var basis := Basis(Vector3.UP, turn)
	var middle := at + Vector3(0, half.y, 0)
	for out: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:  # Nobody sees the underside.
		var along := Vector3.RIGHT if out.y > 0.0 else Vector3(out.z, 0, -out.x)
		var down := Vector3.BACK if out.y > 0.0 else Vector3.DOWN
		_face(middle + basis * (out * half), basis * along, basis * down, Vector2(absf(along.dot(half)), absf(down.dot(half))), colour)


## A window pane, a sign or any other flat plate, facing `out`. `at` is its middle.
func plate(at: Vector3, out: Vector3, size: Vector2, colour: Color) -> void:
	var along := Vector3(out.z, 0, -out.x).normalized() if absf(out.y) < 0.95 else Vector3.RIGHT
	_face(at, along, along.cross(out).normalized() if absf(out.y) < 0.95 else Vector3.BACK, size * 0.5, colour)


func _face(middle: Vector3, along: Vector3, down: Vector3, half: Vector2, colour: Color) -> void:
	_solid.set_normal(down.cross(along))
	_solid.set_color(colour)
	_solid.set_uv2(half)
	for corner: Vector2 in [Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		_solid.set_uv(corner * half)
		_solid.add_vertex(middle + along * corner.x * half.x + down * corner.y * half.y)
	_solid.set_uv2(Vector2.ZERO)
	_solid.set_uv(Vector2.ZERO)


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


## One smooth triangle: a normal for every corner.
func _bent(points: Array[Vector3], normals: Array[Vector3], colour: Color) -> void:
	_solid.set_color(colour)
	_solid.set_uv2(CURVED)
	for i in 3:
		_solid.set_normal(normals[i])
		_solid.add_vertex(points[i])
	_solid.set_uv2(Vector2.ZERO)


func _bent_quad(points: Array[Vector3], normals: Array[Vector3], colour: Color) -> void:
	_bent([points[0], points[1], points[2]], [normals[0], normals[1], normals[2]], colour)
	_bent([points[0], points[2], points[3]], [normals[0], normals[2], normals[3]], colour)


## A round column, cone or blob slice: radius at the bottom and at the top.
func column(at: Vector3, low: float, high: float, height: float, colour: Color, sides := 10, lid := true) -> void:
	var lean := (low - high) / maxf(height, 0.01)
	var up := Vector3(0, height, 0)
	for i in sides:
		var one := Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
		var two := Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
		var n1 := (one + Vector3.UP * lean).normalized()
		var n2 := (two + Vector3.UP * lean).normalized()
		_bent_quad([at + two * low, at + two * high + up, at + one * high + up, at + one * low], [n2, n2, n1, n1], colour)
		if lid and high > 0.01:
			tri(at + up, at + up + one * high, at + up + two * high, colour)


## Anything turned on a lathe: vases, domes, lamp shades. Each point is a radius and a height, from the bottom up.
func lathe(at: Vector3, outline: Array[Vector2], colour: Color, sides := 12) -> void:
	var out: Array[Vector2] = []
	for i in outline.size():
		var way := outline[mini(i + 1, outline.size() - 1)] - outline[maxi(i - 1, 0)]
		out.append(Vector2(way.y, -way.x).normalized())
	for r in outline.size() - 1:
		for i in sides:
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for p: Vector2i in [Vector2i(i + 1, r), Vector2i(i + 1, r + 1), Vector2i(i, r + 1), Vector2i(i, r)]:
				var round_it := Vector3(cos(TAU * p.x / sides), 0, sin(TAU * p.x / sides))
				points.append(at + round_it * outline[p.y].x + Vector3.UP * outline[p.y].y)
				normals.append(round_it * out[p.y].x + Vector3.UP * out[p.y].y)
			_bent_quad(points, normals, colour)


## A bent bar: lamp arms, handrails, arches, statues' sleeves. The thickness runs from `low` to `high`.
func tube(path: Array[Vector3], low: float, high: float, colour: Color, sides := 6) -> void:
	var rings: Array = []
	for i in path.size():
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3.BACK if absf(way.z) < 0.9 else Vector3.UP).normalized()
		rings.append([path[i], side, way.cross(side), lerpf(low, high, i / float(path.size() - 1))])
	for r in path.size() - 1:
		for i in sides:
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for p: Vector2i in [Vector2i(i, r), Vector2i(i, r + 1), Vector2i(i + 1, r + 1), Vector2i(i + 1, r)]:
				var ring: Array = rings[p.y]
				var n: Vector3 = ring[1] * cos(TAU * p.x / sides) + ring[2] * sin(TAU * p.x / sides)
				points.append(ring[0] + n * ring[3])
				normals.append(n)
			if (points[2] - points[0]).cross(points[1] - points[0]).dot(normals[0]) < 0.0:
				points.reverse()
				normals.reverse()
			_bent_quad(points, normals, colour)


## A box whose four upright corners are round, with a soft rim on top. For planters, benches, signs and steps.
func rounded(at: Vector3, size: Vector3, radius: float, colour: Color, turn := 0.0, steps := 3) -> void:
	var basis := Basis(Vector3.UP, turn)
	var rim := minf(radius * 0.4, size.y * 0.3)
	var ring: Array[Vector3] = []
	var outs: Array[Vector3] = []
	for corner in 4:
		var way := Vector2([1, -1, -1, 1][corner], [1, 1, -1, -1][corner])
		for s in steps + 1:
			var out := Vector2.from_angle((corner + s / float(steps)) * PI / 2.0)
			var spot := way * (Vector2(size.x, size.z) * 0.5 - Vector2.ONE * radius) + out * radius
			ring.append(basis * Vector3(spot.x, 0, spot.y))
			outs.append(basis * Vector3(out.x, 0, out.y))
	var top := at + Vector3.UP * size.y
	for i in ring.size():
		var k := (i + 1) % ring.size()
		var side_a := at + ring[i]
		var side_b := at + ring[k]
		var wall := Vector3.UP * (size.y - rim)
		_bent_quad([side_b, side_b + wall, side_a + wall, side_a], [outs[k], outs[k], outs[i], outs[i]], colour)
		_bent_quad([side_b + wall, top + ring[k] - outs[k] * rim, top + ring[i] - outs[i] * rim, side_a + wall], [outs[k], Vector3.UP, Vector3.UP, outs[i]], colour)
		tri(top, top + ring[i] - outs[i] * rim, top + ring[k] - outs[k] * rim, colour)


## Half a disc standing on its flat side, facing `out`: the top of an arched window or door. `at` is the middle of that side.
func arch(at: Vector3, out: Vector3, radius: float, colour: Color, steps := 8) -> void:
	var along := Vector3(out.z, 0, -out.x).normalized()
	_solid.set_normal(out)
	_solid.set_color(colour)
	_solid.set_uv2(Vector2(radius, radius))
	for i in steps:
		for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(-PI + PI * i / steps), Vector2.from_angle(-PI + PI * (i + 1) / steps)]:
			_solid.set_uv(Vector2(corner.x, corner.y + 0.5) * radius)
			_solid.add_vertex(at + (along * corner.x - Vector3.UP * corner.y) * radius)
	_solid.set_uv(Vector2.ZERO)
	_solid.set_uv2(Vector2.ZERO)


## The stone ring around an arch, standing `deep` out of the wall.
func arch_rim(at: Vector3, out: Vector3, radius: float, wide: float, deep: float, colour: Color, steps := 8) -> void:
	var along := Vector3(out.z, 0, -out.x).normalized()
	for i in steps:
		var one := along * -cos(PI * i / steps) + Vector3.UP * sin(PI * i / steps)
		var two := along * -cos(PI * (i + 1) / steps) + Vector3.UP * sin(PI * (i + 1) / steps)
		var lift := out * deep
		quad(at + one * radius + lift, at + one * (radius + wide) + lift, at + two * (radius + wide) + lift, at + two * radius + lift, colour)
		_bent_quad([at + one * (radius + wide) + lift, at + one * (radius + wide), at + two * (radius + wide), at + two * (radius + wide) + lift], [one, one, two, two], colour)


## A smooth sheet through rows of points: cloth, curved roofs, hedges. It faces away from `inside`.
func sheet(rows: Array, inside: Vector3, colour: Color) -> void:
	var tall := rows.size()
	var wide: int = (rows[0] as Array).size()
	var normal := func(r: int, c: int) -> Vector3:
		var du: Vector3 = rows[r][mini(c + 1, wide - 1)] - rows[r][maxi(c - 1, 0)]
		var dv: Vector3 = rows[mini(r + 1, tall - 1)][c] - rows[maxi(r - 1, 0)][c]
		return du.cross(dv).normalized()
	var middle: Vector3 = rows[tall >> 1][wide >> 1]
	var way := 1.0 if (normal.call(tall >> 1, wide >> 1) as Vector3).dot(middle - inside) > 0.0 else -1.0
	for r in tall - 1:
		for c in wide - 1:
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for p: Vector2i in [Vector2i(c, r), Vector2i(c, r + 1), Vector2i(c + 1, r + 1), Vector2i(c + 1, r)]:
				points.append(rows[p.y][p.x])
				normals.append((normal.call(p.y, p.x) as Vector3) * way)
			if way < 0.0:
				points.reverse()
				normals.reverse()
			_bent_quad(points, normals, colour)


## Half a barrel lying from `a` to `b`: wall copings, mailboxes, canopies, rolled mattresses.
func barrel(a: Vector3, b: Vector3, half: float, rise: float, colour: Color, steps := 6) -> void:
	var side := (b - a).cross(Vector3.UP).normalized() * half
	var rows := []
	for end: Vector3 in [a, b]:
		var row := []
		for i in steps + 1:
			row.append(end + side * cos(PI * i / steps) + Vector3.UP * rise * sin(PI * i / steps))
		rows.append(row)
	sheet(rows, (a + b) * 0.5, colour)
	for i in range(1, steps):
		tri(rows[0][0], rows[0][i + 1], rows[0][i], colour)
		tri(rows[1][0], rows[1][i], rows[1][i + 1], colour)


## A clipped hedge: round on top and at its ends, and never quite straight.
func hedge(area: Rect2, height: float, colour: Color) -> void:
	var wide := area.size.x > area.size.y
	var long := maxf(area.size.x, area.size.y)
	var half := minf(area.size.x, area.size.y) * 0.5
	var middle := Vector3(area.get_center().x, 0, area.get_center().y)
	var count := maxi(4, roundi(long / 0.6))
	var rows := []
	for i in count + 1:
		var at := (i / float(count) - 0.5) * long
		var close := clampf((long * 0.5 - absf(at)) / 0.5, 0.0, 1.0)
		var size := 0.45 + 0.55 * sqrt(1.0 - (1.0 - close) ** 2)
		var row := []
		for k in 7:
			var out: Vector2 = [Vector2(-1.0, 0), Vector2(-1.1, 0.5), Vector2(-0.9, 0.85), Vector2(0, 1.06), Vector2(0.9, 0.85), Vector2(1.1, 0.5), Vector2(1.0, 0)][k]
			var bump := 1.0 + 0.16 * wobble(area.position.x * 3.1 + area.position.y * 7.7 + i * 13.0 + k)
			var across := out.x * half * size * bump
			var up := out.y * height * lerpf(0.78, 1.0, size) * bump
			row.append(middle + (Vector3(at, up, across) if wide else Vector3(across, up, at)))
		rows.append(row)
	sheet(rows, middle, colour)
	for end: Array in [rows[0], rows[-1]]:
		for k in range(1, 6):
			tri(end[0], end[k], end[k + 1], colour)


## A lumpy crown of leaves, different for every place it stands.
func bush(at: Vector3, size: Vector3, colour: Color, sides := 10, rows := 6) -> void:
	var rings := []
	for r in rows + 1:
		var ring := []
		var up := PI * r / rows - PI / 2
		for i in sides + 1:
			var out := Vector3(cos(TAU * i / sides) * cos(up), sin(up), sin(TAU * i / sides) * cos(up))
			# The two tips stay single points.
			var lump := 0.0 if r in [0, rows] else 0.3 * wobble(at.x * 5.3 + at.z * 9.1 + (i % sides) * 3.0 + r * 17.0)
			ring.append(at + out * size * (1.0 + lump))
		rings.append(ring)
	sheet(rings, at, colour)


## From -0.5 to 0.5, always the same for the same number.
static func wobble(number: float) -> float:
	return fposmod(sin(number * 12.9898) * 43758.5453, 1.0) - 0.5


## A smooth ball.
func ball(at: Vector3, size: Vector3, colour: Color, sides := 9, rows := 5) -> void:
	for r in rows:
		for i in sides:
			var corners: Array[Vector3] = []
			var n: Array[Vector3] = []
			for p: Vector2i in [Vector2i(i + 1, r), Vector2i(i + 1, r + 1), Vector2i(i, r + 1), Vector2i(i, r)]:
				var up := PI * p.y / rows - PI / 2
				var round_it := TAU * p.x / sides
				var out := Vector3(cos(round_it) * cos(up), sin(up), sin(round_it) * cos(up))
				corners.append(at + out * size)
				n.append((out / size).normalized())
			if r > 0:
				_bent([corners[0], corners[2], corners[3]], [n[0], n[2], n[3]], colour)
			if r < rows - 1:
				_bent([corners[0], corners[1], corners[2]], [n[0], n[1], n[2]], colour)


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
			_paint.set_shader_parameter("surface", load(WALLS + "surface.png"))
			_paint.set_shader_parameter("relief", load(WALLS + "relief.png"))
		_solid.set_material(_paint)
	var view := MeshInstance3D.new()
	view.mesh = _solid.commit()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view
