class_name Plants
extends RefCounted
## Grass, garden plants and fir trees, built from a few bent leaves each. Nothing is loaded: the shapes are made
## here, so they cost no download. Plants near each other become one mesh, all with one material.
## Nothing in LOW_ONES is taller than a knee or a hip, so the hero always stands out above them.

const TILE := 30.0
const LOW_ONES := ["grass", "grass_tall", "grass_dry", "grass_blue", "fern", "hosta", "agave", "daisies", "poppies", "roses"]
const FIRS := ["fir_small", "fir", "fir_tall"]
const KINDS := LOW_ONES + FIRS

static var _shapes: Dictionary[String, Array] = {}
static var _paint: ShaderMaterial

var _tiles: Dictionary[Vector2i, SurfaceTool] = {}


## Three versions of each plant, so a row of them does not look copied.
static func mesh(id: String, version := 0) -> Mesh:
	if not _shapes.has(id):
		var made := []
		for i in 3:
			made.append(_Bush.new(hash(id) + i).grow(id))
		_shapes[id] = made
	return _shapes[id][version % 3]


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://shaders/plants.gdshader")
	return _paint


func add(id: String, at: Vector3, turn := 0.0, size := 1.0) -> void:
	var tile := Vector2i((Vector2(at.x, at.z) / TILE).floor())
	if not _tiles.has(tile):
		_tiles[tile] = SurfaceTool.new()
	var version := absi(roundi(at.x * 7.0 + at.z * 13.0))
	_tiles[tile].append_from(mesh(id, version), 0, Transform3D(Basis(Vector3.UP, turn) * size, at))


func finish() -> Array[MeshInstance3D]:
	var views: Array[MeshInstance3D] = []
	for solid: SurfaceTool in _tiles.values():
		solid.set_material(paint())
		var view := MeshInstance3D.new()
		view.mesh = solid.commit()
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		views.append(view)
	return views


class _Bush:
	const BLADE := [0.8, 0.95, 0.0]
	const LEAF := [0.25, 1.1, 0.0]
	const SPIKE := [1.0, 0.7, 0.0]

	var _solid := SurfaceTool.new()
	var _rng := RandomNumberGenerator.new()

	func _init(luck: int) -> void:
		_rng.seed = luck
		_solid.begin(Mesh.PRIMITIVE_TRIANGLES)

	func grow(id: String) -> Mesh:
		match id:
			"grass": _tuft(11, 0.34, 0.12, Color("3f6a35"), Color("93c062"))
			"grass_tall": _tuft(15, 0.62, 0.14, Color("38603a"), Color("88b85e"))
			"grass_dry": _tuft(12, 0.42, 0.12, Color("86682f"), Color("d9c684"))
			"grass_blue": _tuft(13, 0.46, 0.12, Color("34604f"), Color("78b08c"))
			"fern": _fern()
			"hosta":
				for i in 11:
					_leaf(Vector3.ZERO, i * 2.4, 0.46 if i < 6 else 0.34, 0.21, 0.5 if i < 6 else 1.05, 1.25, LEAF, Color("2f6340"), Color("7fb56c"), 0.3)
			"agave":
				for i in 14:
					_leaf(Vector3.ZERO, i * 2.4, lerpf(0.66, 0.5, i / 13.0), 0.15, lerpf(0.35, 1.3, i / 13.0), 0.25, SPIKE, Color("57796b"), Color("a9c4a0"), 0.0)
			"daisies": _flowers(6, 7, Color("f7f3e6"), Color("f2b632"), 0.085)
			"poppies": _flowers(5, 5, Color("f2b632"), Color("a5662b"), 0.095)
			"roses": _roses()
			"fir_small": _fir(1.4, 0.55, 4)
			"fir": _fir(3.8, 1.3, 6)
			"fir_tall": _fir(8.0, 2.1, 8)
		return _solid.commit()

	func _corner(at: Vector3, up: Vector3, colour: Color, sway: float) -> void:
		_solid.set_normal(up)
		_solid.set_color(Color(colour, sway))
		_solid.add_vertex(at)

	## One bent leaf. `rise` is the angle it leaves the ground at, `bend` how far it curls over, both in radians.
	func _leaf(root: Vector3, turn: float, length: float, width: float, rise: float, bend: float, outline: Array, low: Color, high: Color, sway := 1.0) -> void:
		var out := Vector3(sin(turn), 0, cos(turn))
		var side := Vector3(out.z, 0, -out.x) * width * 0.5
		var tone := _rng.randf_range(0.9, 1.1)
		var at := root
		var steps := outline.size()
		var rows := []
		for i in steps:
			var far := i / float(steps - 1)
			var angle := rise - bend * far
			var up := (Vector3.UP * cos(angle) - out * sin(angle) + Vector3.UP * 0.6).normalized()
			var colour := low.lerp(high, far) * tone
			rows.append([at, side * outline[i], up, colour, far * far * sway * length * 1.6])
			at += (out * cos(angle) + Vector3.UP * sin(angle)) * length / (steps - 1)
		for i in steps - 1:
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			_corner(a[0] - a[1], a[2], a[3], a[4])
			_corner(b[0] - b[1], b[2], b[3], b[4])
			_corner(a[0] + a[1], a[2], a[3], a[4])
			if outline[i + 1] > 0.0:
				_corner(a[0] + a[1], a[2], a[3], a[4])
				_corner(b[0] - b[1], b[2], b[3], b[4])
				_corner(b[0] + b[1], b[2], b[3], b[4])

	func _tuft(count: int, height: float, width: float, low: Color, high: Color) -> void:
		for i in count:
			var inner := i / float(count)
			var root := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (1.0 - inner) * height * 0.45
			_leaf(root, i * 2.4 + PI + _rng.randf_range(-0.3, 0.3), height * _rng.randf_range(0.85, 1.25), width * _rng.randf_range(0.8, 1.15),
				lerpf(0.85, 1.45, inner), _rng.randf_range(0.7, 1.3), BLADE, low, high)

	func _fern() -> void:
		for i in 7:
			var turn := i * TAU / 7.0 + _rng.randf_range(-0.2, 0.2)
			var out := Vector3(sin(turn), 0, cos(turn))
			_leaf(Vector3.ZERO, turn, 0.72, 0.05, 1.15, 1.5, SPIKE, Color("36613a"), Color("6fa354"), 0.25)
			for k in range(1, 6):
				var far := k / 5.0
				var at := out * 0.55 * far + Vector3.UP * (0.42 * sin(far * 2.3))
				for side: float in [-1.0, 1.0]:
					_leaf(at, turn + side * 1.05, 0.3 * (1.1 - far * 0.7), 0.17 * (1.15 - far * 0.6), 0.25, 0.7, [1.0, 0.0], Color("36683c"), Color("74ad58"), 0.25)

	func _flowers(count: int, petals: int, colour: Color, middle: Color, size: float) -> void:
		for i in 8:
			_leaf(Vector3.ZERO, i * 2.4, 0.3, 0.07, 1.0, 1.0, BLADE, Color("48702f"), Color("93b552"), 0.5)
		for i in count:
			var far := 0.0 if i == 0 else _rng.randf_range(0.14, 0.27)
			var high := _rng.randf_range(0.34, 0.5)
			var turn := i * 2.4
			var top := Vector3(sin(turn) * far, high, cos(turn) * far)
			_leaf(top * Vector3(0.3, 0, 0.3), turn, high * 1.05, 0.025, PI * 0.5 - far * 1.2, 0.0, [1.0, 1.0], Color("48702f"), Color("6d9440"), 0.5)
			for k in petals:
				_leaf(top, k * TAU / petals, size, TAU * size / petals * 1.15, 0.35, 0.5, [0.5, 0.95] if petals > 5 else [0.45, 1.1], colour.darkened(0.15), colour, 0.0)
			for k in 3:
				_leaf(top + Vector3.UP * 0.012, k * TAU / 3.0, size * 0.36, size * 0.6, 0.3, 0.3, [1.0, 0.0], middle, middle, 0.0)

	func _roses() -> void:
		for i in 13:
			_leaf(Vector3(0, 0.05 + 0.018 * i, 0), i * 2.4, _rng.randf_range(0.28, 0.4), 0.17, lerpf(0.2, 1.1, i / 12.0), 0.8, LEAF, Color("2f5a35"), Color("6a9a52"), 0.2)
		for i in 6:
			var turn := i * 2.4
			var top := Vector3(sin(turn) * 0.27, 0.4 + 0.07 * (i % 3), cos(turn) * 0.27) if i else Vector3(0, 0.58, 0)
			for ring in 2:
				for k in 5:
					_leaf(top + Vector3.UP * 0.025 * ring, k * TAU / 5.0 + ring * 0.6, 0.095 - ring * 0.035, 0.1 - ring * 0.03, 0.35 + ring * 0.6, -0.9, [0.6, 1.0], Color("a8487a"), Color("f0a3bd").darkened(ring * 0.12), 0.0)

	## Skirts of drooping branches, cut like stars, each a little smaller and lighter than the one below.
	func _fir(height: float, width: float, skirts: int) -> void:
		for k in 6:
			var a := Vector3(sin(k * TAU / 6.0), 0, cos(k * TAU / 6.0))
			var b := Vector3(sin((k + 1) * TAU / 6.0), 0, cos((k + 1) * TAU / 6.0))
			for point: Vector3 in [a * width * 0.13, Vector3.UP * height * 0.6, b * width * 0.13]:
				_corner(point, a, Color("5c4232").lightened(0.1 * (k % 2)), 0.0)
		for i in skirts:
			var far := i / float(skirts)
			var bottom := height * lerpf(0.14, 0.82, far)
			var top := minf(bottom + height * 0.3, height)
			var reach := width * lerpf(1.0, 0.24, pow(far, 0.85))
			var points := 9 if i < skirts / 2.0 else 7
			var turn := i * 0.9 + _rng.randf()
			var low := Color("28503f").lerp(Color("4b7f55"), far)
			var tip := Color("5f9468").lerp(Color("a5c987"), far)
			var sway := far * height * 0.09
			for k in points:
				var spread := TAU / points
				var long := reach * _rng.randf_range(0.88, 1.12)
				var middle := turn + k * spread
				var left := Vector3(sin(middle - spread * 0.5), 0, cos(middle - spread * 0.5)) * reach * 0.62 + Vector3.UP * (bottom + height * 0.035)
				var right := Vector3(sin(middle + spread * 0.5), 0, cos(middle + spread * 0.5)) * reach * 0.62 + Vector3.UP * (bottom + height * 0.035)
				var out := Vector3(sin(middle), 0, cos(middle))
				var end := out * long + Vector3.UP * (bottom - height * 0.02)
				var peak := Vector3.UP * top
				var ridge := out * reach * 0.5 + Vector3.UP * lerpf(bottom, top, 0.42)
				var face := (out + Vector3.UP * 0.9).normalized()
				var aside := out.rotated(Vector3.UP, 0.6)
				var other := out.rotated(Vector3.UP, -0.6)
				for shape: Array in [[peak, ridge, left, other], [peak, right, ridge, aside], [ridge, end, left, other], [ridge, right, end, aside]]:
					for n in 3:
						var point: Vector3 = shape[n]
						var colour := tip if point == end else (low.darkened(0.25) if point == peak else (low.lerp(tip, 0.45) if point == ridge else low))
						_corner(point, (face + shape[3] * 0.5).normalized(), colour, sway)
