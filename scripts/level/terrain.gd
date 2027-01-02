class_name Terrain
extends Node3D
## Draws the ground in one mesh, and paints a picture of the whole map from above that every outdoor
## shader reads: soft shadows, dark corners, worn paths and lamp light. The playing field stays flat.
## Roads, paving, brick paths and beds are not meshes but a second picture, in GroundPlan.

enum Kind { LAWN, DIRT, ASPHALT, SLABS, BRICKS, ROAD_PAINT, PLANNED }
## Pictures in details.png, left to right and top to bottom.
enum Detail { MANHOLE, DRAIN, TAR, OIL, SKID, LEAVES, PATCH, PAPERS }

const TEXTURES := "res://assets/ground/"
## Picture points per metre, and metres of picture outside the walls.
const DETAIL := 4
const MARGIN := 4.0
## Which way shadows fall, in metres per metre of height. The sun never moves here.
const SUN_FALL := Vector2(0.95, 0.5)
const HILL := 3.4
const DETAIL_LIFT := 0.012
const HILL_CELL := 2.5
const SHADE := 0
const CORNER := 1
const WORN := 2
const LAMP := 3

var half := 30.0
var plan: GroundPlan
## The picture as it is now, with everything standing, and without the things that can break.
var _shown: Image
var _full: Image
var _bare: Image
var _points := PackedByteArray()
var _wide := 0
var _reach := 0.0
var _picture: ImageTexture
var _tool := SurfaceTool.new()
var _material := ShaderMaterial.new()
var _hills := FastNoiseLite.new()
var _details := SurfaceTool.new()
var _has_details := false


func _init(half_size: float) -> void:
	half = half_size
	_reach = half + MARGIN
	_wide = int(_reach * 2.0) * DETAIL
	_points.resize(_wide * _wide * 4)
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_hills.seed = 2045
	_hills.frequency = 0.045
	_hills.fractal_octaves = 4
	_details.begin(Mesh.PRIMITIVE_TRIANGLES)
	plan = GroundPlan.new(_reach)
	_material.shader = load("res://shaders/ground.gdshader")
	dress(_material)


## Gives a shader the ground's pictures.
static func dress(material: ShaderMaterial) -> void:
	material.set_shader_parameter("surface", load(TEXTURES + "surface.png"))
	material.set_shader_parameter("relief", load(TEXTURES + "relief.png"))


## Switches the shared picture off, for places without a level.
static func clear_air() -> void:
	RenderingServer.global_shader_parameter_set("ground_scale", 0.0)
	RenderingServer.global_shader_parameter_set("noise_map", load(TEXTURES + "noise.png"))
	RenderingServer.global_shader_parameter_set("sun_fall", SUN_FALL)


func flat(area: Rect2, height: float, kind: Kind, colour: Color) -> void:
	_quad([Vector3(area.position.x, height, area.position.y), Vector3(area.end.x, height, area.position.y),
		Vector3(area.end.x, height, area.end.y), Vector3(area.position.x, height, area.end.y)],
		[Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], kind, colour)


## The ground of a whole place, drawn from the plan. `wet` is how much rain is still standing on hard ground,
## `stripe` how wide the mower goes, or 0 for a lawn nobody mows.
func lay_plan(lawn: Color, road: Color, slabs: Color, bricks: Color, wet: float, stripe: float) -> void:
	plan.fill(lawn)
	flat(Rect2(-half, -half, half * 2.0, half * 2.0), 0.0, Kind.PLANNED, Color.WHITE)
	for pair: Array in [["road", road], ["slabs", slabs], ["bricks", bricks]]:
		_material.set_shader_parameter(pair[0], pair[1])
	_material.set_shader_parameter("wet", wet)
	_material.set_shader_parameter("stripe", stripe)


## Where people leave the path: a line of bare earth along a curve through these points.
func trail(points: Array, width: float) -> void:
	var curve := Curve2D.new()
	for i in points.size():
		var way: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 5.0
		curve.add_point(points[i], -way, way)
	curve.bake_interval = 1.5
	var line := curve.get_baked_points()
	for i in line.size() - 1:
		var from := line[i]
		var to := line[i + 1]
		_paint(Rect2(from, Vector2.ZERO).expand(to).grow(width), func(at: Vector2, o: int) -> void:
			var gap := at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to))
			_raise(o + WORN, 1.0 - gap / width))


## A flat picture on the ground: a manhole, a drain, a stain.
func detail(what: Detail, at: Vector2, size: float, turn := 0.0, colour := Color.WHITE) -> void:
	_has_details = true
	var cell := Vector2(what % 4, floori(what / 4.0))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		var spot := at + ((corner - Vector2(0.5, 0.5)) * size).rotated(turn)
		_details.set_color(colour)
		_details.set_uv((cell + corner) / Vector2(4, 2))
		_details.set_normal(Vector3.UP)
		_details.add_vertex(Vector3(spot.x, DETAIL_LIFT, spot.y))


## Low hills outside the walls. The road south of the gate stays level.
func lay_hills(out: float, colour: Color) -> void:
	var cells := int(ceilf((half + out) / HILL_CELL))
	for y in range(-cells, cells):
		for x in range(-cells, cells):
			var area := Rect2(x * HILL_CELL, y * HILL_CELL, HILL_CELL, HILL_CELL)
			if Rect2(-half, -half, half * 2, half * 2).encloses(area):
				continue
			var corners: Array[Vector3] = []
			var ways: Array[Vector3] = []
			for at: Vector2 in [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]:
				corners.append(Vector3(at.x, relief(at) - 0.05, at.y))
				ways.append(Vector3(relief(at - Vector2(0.5, 0)) - relief(at + Vector2(0.5, 0)), 1.0,
					relief(at - Vector2(0, 0.5)) - relief(at + Vector2(0, 0.5))).normalized())
			_quad(corners, ways, Kind.DIRT, colour)


## Height of the ground. Zero everywhere anyone can walk.
func relief(at: Vector2) -> float:
	var out := maxf(absf(at.x), absf(at.y)) - half - 1.0
	if out <= 0.0:
		return 0.0
	var road := smoothstep(6.0, 15.0, absf(at.x)) if at.y > 0.0 else 1.0
	return smoothstep(0.0, 12.0, out) * road * HILL * (0.55 + 0.9 * _hills.get_noise_2d(at.x, at.y))


func set_pond(at: Vector2, radius: float) -> void:
	_material.set_shader_parameter("pond", at)
	_material.set_shader_parameter("pond_radius", radius)


## The soft shadow and dark corner of a block. Its edge blurs with the distance from the block.
func shade_box(area: Rect2, height: float) -> void:
	var fall := SUN_FALL * height
	var length := SUN_FALL.length()
	_paint(area.merge(Rect2(area.position + fall, area.size)).grow(1.0), func(at: Vector2, o: int) -> void:
		var gap := (at - area.get_center()).abs() - area.size * 0.5
		var away := gap.max(Vector2.ZERO).length() + minf(maxf(gap.x, gap.y), 0.0)
		# Inside the box swept along the sun's direction: two straight sides and two slanted ones.
		var side := maxf(maxf(area.position.x - at.x, at.x - area.end.x - fall.x), maxf(area.position.y - at.y, at.y - area.end.y - fall.y))
		var one := (at - Vector2(area.end.x, area.position.y)).cross(SUN_FALL) / length
		var two := (Vector2(area.position.x, area.end.y) - at).cross(SUN_FALL) / length
		side = maxf(side, maxf(one, two))
		var blur := 0.16 + 0.16 * clampf(away / length, 0.0, height)
		_raise(o + SHADE, 0.5 - side / (blur * 2.0))
		_raise(o + CORNER, (1.0 - away / 0.9) ** 2 if away < 0.9 else 0.0))


## The same for something round: a tree's crown, a post. `bottom` lifts it off the ground.
func shade_round(at: Vector2, radius: float, height: float, bottom := 0.0) -> void:
	var from := at + SUN_FALL * bottom
	var to := at + SUN_FALL * height
	var area := Rect2(from, Vector2.ZERO).expand(to).grow(radius + 0.8)
	_paint(area.expand(at), func(spot: Vector2, o: int) -> void:
		var along := clampf((spot - from).dot(to - from) / maxf((to - from).length_squared(), 0.01), 0.0, 1.0)
		var blur := 0.16 + 0.16 * lerpf(bottom, height, along)
		_raise(o + SHADE, 0.5 - (spot.distance_to(from.lerp(to, along)) - radius) / (blur * 2.0))
		if bottom == 0.0:
			_raise(o + CORNER, (1.0 - maxf(0.0, spot.distance_to(at) - radius) / 0.6) * 0.8))


## Feet wear the lawn down beside a path.
func wear(area: Rect2) -> void:
	_paint(area.grow(1.5), func(at: Vector2, o: int) -> void:
		var gap := ((at - area.get_center()).abs() - area.size * 0.5).max(Vector2.ZERO).length()
		_raise(o + WORN, 1.0 - gap / 1.5))


func light(at: Vector2, radius: float, strength: float) -> void:
	_paint(Rect2(at, Vector2.ZERO).grow(radius), func(spot: Vector2, o: int) -> void:
		_raise(o + LAMP, (1.0 - spot.distance_to(at) / radius) ** 2 * strength if spot.distance_to(at) < radius else 0.0))


## Call when everything that never breaks is painted. What is painted after this can be taken away.
func seal() -> void:
	_bare = Image.create_from_data(_wide, _wide, false, Image.FORMAT_RGBA8, _points)


func finish() -> void:
	_full = Image.create_from_data(_wide, _wide, false, Image.FORMAT_RGBA8, _points)
	_shown = _full.duplicate()
	_picture = ImageTexture.create_from_image(_shown)
	clear_air()
	RenderingServer.global_shader_parameter_set("ground_map", _picture)
	RenderingServer.global_shader_parameter_set("ground_scale", 1.0 / (_reach * 2.0))
	_material.set_shader_parameter("plan", ImageTexture.create_from_image(plan.outlines()))
	_material.set_shader_parameter("lawn", ImageTexture.create_from_image(plan.colours()))
	_tool.index()
	_tool.set_material(_material)
	_show(_tool.commit())
	if _has_details:
		var paint := ShaderMaterial.new()
		paint.shader = load("res://shaders/ground_details.gdshader")
		paint.set_shader_parameter("pictures", load(TEXTURES + "details.png"))
		_details.index()
		_details.set_material(paint)
		_show(_details.commit())


func _show(mesh: Mesh) -> void:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The pond's second camera looks up from below and must not see the ground.
	view.layers = Pond.GROUND_LAYER
	add_child(view)


## Shows or hides the shadow of something that can break.
func set_shaded(area: Rect2, height: float, standing: bool) -> void:
	if _shown == null:
		return
	var box := _pixels(area.merge(Rect2(area.position + SUN_FALL * height, area.size)).grow(1.0))
	_shown.blit_rect(_full if standing else _bare, box, box.position)
	_picture.update(_shown)


## How dark one spot of the picture is, from 0 to 1. For tests.
func painted(at: Vector2, channel := SHADE) -> float:
	var spot := Vector2i(((at + Vector2.ONE * _reach) * DETAIL).floor())
	return _shown.get_pixelv(spot)[channel]


func _pixels(area: Rect2) -> Rect2i:
	var from := Vector2i(((area.position + Vector2.ONE * _reach) * DETAIL).floor())
	var to := Vector2i(((area.end + Vector2.ONE * _reach) * DETAIL).ceil())
	return Rect2i(from, to - from).intersection(Rect2i(0, 0, _wide, _wide))


func _paint(area: Rect2, with: Callable) -> void:
	var box := _pixels(area)
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			with.call(Vector2(x + 0.5, y + 0.5) / DETAIL - Vector2.ONE * _reach, (y * _wide + x) * 4)


func _raise(o: int, value: float) -> void:
	_points[o] = maxi(_points[o], int(clampf(value, 0.0, 1.0) * 255.0))


func _quad(corners: Array[Vector3], ways: Array[Vector3], kind: Kind, colour: Color) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_color(colour)
		_tool.set_uv2(Vector2(kind, 0))
		_tool.set_normal(ways[i])
		_tool.add_vertex(corners[i])
