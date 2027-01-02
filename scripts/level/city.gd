class_name City
extends RefCounted
## A box of city pieces for the places that come after the suburb: buildings, street things, roof things and rubble.
## All of it is made in code with Mason, so there is nothing to download and it costs two draw calls per 30 m tile.
## Every piece faces the camera (south) at 0 degrees and east at 90, like Clutter. The side that looks away from the
## camera is left out, because the game's camera only ever looks north; set `all_round` for a film shot from behind.
##
## How to place buildings: whatever stands south or beside the play space stays at two floors or less, or it fills the
## screen. Tall ones go north. Towers are never damaged and never come in matching pairs; only low shops fall apart.

const TILE := 30.0
const FLOOR := 3.2
## Width, height and depth in metres. For buildings with floors the height is that of their usual number.
const BUILDINGS := {
	"shop": Vector3(8, 5.0, 10), "diner": Vector3(14, 4.2, 8), "gas_station": Vector3(14, 5.0, 12), "shed": Vector3(20, 6.6, 14),
	"corner": Vector3(12, 10.8, 12), "walkup": Vector3(8, 14.0, 12), "flats": Vector3(16, 20.2, 12),
	"office": Vector3(16, 27.0, 14), "tower": Vector3(18, 68.0, 18), "ruin": Vector3(9, 3.4, 9), "rooftop": Vector3(24, 1.0, 20),
}
const FLOORS := {"corner": 3, "walkup": 4, "flats": 6, "office": 8, "tower": 18}
## Things in the street, on roofs and on the ground. Height 0 means it is walked over.
const PIECES := {
	"street_lamp": Vector3(0.4, 5.2, 0.4), "traffic_light": Vector3(0.4, 4.9, 0.4), "bus_stop": Vector3(4.0, 2.7, 1.6), "subway": Vector3(3.0, 2.9, 5.0),
	"food_cart": Vector3(2.4, 2.6, 1.3), "news_box": Vector3(0.6, 1.2, 0.5), "bench": Vector3(1.9, 0.9, 0.7), "tree_box": Vector3(1.5, 4.2, 1.5),
	"bollard": Vector3(0.36, 0.95, 0.36), "billboard": Vector3(7.0, 6.4, 1.0), "water_tower": Vector3(5.0, 12.5, 5.0), "awning_stall": Vector3(3.2, 2.5, 1.8),
	"water_tank": Vector3(3.2, 5.6, 3.2), "air_unit": Vector3(2.0, 1.3, 1.3), "skylight": Vector3(2.6, 0.9, 1.8), "stair_hut": Vector3(2.8, 2.7, 3.2), "vent": Vector3(0.7, 1.3, 0.7), "aerial": Vector3(0.5, 4.2, 0.5),
	"rubble_heap": Vector3(4.0, 1.3, 3.0), "broken_wall": Vector3(4.0, 1.9, 0.7), "slabs": Vector3(3.0, 0.0, 2.4), "brick_spill": Vector3(2.4, 0.0, 1.8), "fallen_sign": Vector3(3.4, 0.0, 1.6),
}
const LOOKS := {
	"brick": {"wall": Color("a8624a", 0.25), "trim": Color("e6d6b4"), "accent": Color("3d7f82")},
	"plum": {"wall": Color("7d5568", 0.25), "trim": Color("e9dcc4"), "accent": Color("c98a2e")},
	"ochre": {"wall": Color("c79a5b", 0.25), "trim": Color("f0e6cf"), "accent": Color("7a4a78")},
	"cream": {"wall": Color("dccba4"), "trim": Color("f5eedd"), "accent": Color("b06a3c")},
	"teal": {"wall": Color("7fa7a3"), "trim": Color("efe7d2"), "accent": Color("6a4a70")},
	"stone": {"wall": Color("a9a59c"), "trim": Color("d9d3c4"), "accent": Color("3d7f82")},
}
## Invented names. No real shop, brand or street.
const SIGNS := {
	"shop": ["FRIED STUFF", "BOOTS & REGRETS", "PAWN OF THE DEAD", "HATS, PROBABLY"], "diner": ["EAT QUIETLY"], "gas_station": ["GAS-ISH"], "shed": ["BIG BOX BOX CO."],
	"corner": ["CORNER STORE", "THE OTHER CORNER"], "walkup": ["NO VACANCY", "OAT MILK ONLY"], "billboard": ["OBEY COMFORTABLY", "RENT YOUR HOME BACK"],
	"water_tower": ["HOWDY"], "subway": ["DOWN"], "food_cart": ["HOT DOG (1)"], "fallen_sign": ["OPEN 24/6"], "bus_stop": ["SOON"],
}
const GLASS := Color("2f4658", 0.75)
const IRON := Color("34333d", 0.75)
const STEEL := Color("a3adb3", 0.75)
const TAR := Color("5d5a63")
const CONCRETE := Color("b3aca0")
const WOOD := Color("9a6c43")

static var _letters: Dictionary[String, Array] = {}

var all_round := false
## Where the ground should be lit: place, radius and strength, for Terrain.light.
var lamps: Array[Array] = []

var _stone: Mason
var _light: Mason
## Per tile: what the light falls on, what shines, and whether anything in it does.
var _tiles: Dictionary[Vector2i, Array] = {}
var _tile: Array
var _rng := RandomNumberGenerator.new()
var _place := Transform3D()
var _look: Dictionary = LOOKS["brick"]
var _sign := ""


## The ground a piece covers, along the map's axes. Turn it in steps of 90 degrees for an exact fit.
static func area(kind: String, at: Vector2, degrees: float) -> Rect2:
	var size: Vector3 = BUILDINGS[kind] if BUILDINGS.has(kind) else PIECES[kind]
	var c := absf(cos(deg_to_rad(degrees)))
	var s := absf(sin(deg_to_rad(degrees)))
	var whole := Vector2(size.x * c + size.z * s, size.x * s + size.z * c)
	return Rect2(at - whole * 0.5, whole)


## `look` is one of LOOKS. `floors` and `words` replace the usual ones, and `height` lifts it, onto a roof for example.
func add(kind: String, at: Vector2, degrees := 0.0, look := "brick", floors := 0, words := "", height := 0.0) -> void:
	assert(BUILDINGS.has(kind) or PIECES.has(kind), "no city piece called %s" % kind)
	var tile := Vector2i((at / TILE).floor())
	if not _tiles.has(tile):
		_tiles[tile] = [Mason.new(), Mason.new(), false]
	_tile = _tiles[tile]
	_stone = _tile[0]
	_light = _tile[1]
	_rng.seed = hash([kind, at.round(), look])
	_look = LOOKS[look]
	var usual: Array = SIGNS.get(kind, [""])
	_sign = words if words else usual[_rng.randi() % usual.size()]
	_place = Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), Vector3(at.x, height, at.y))
	if FLOORS.has(kind):
		call("_" + kind, floors if floors else FLOORS[kind])
	else:
		call("_" + kind)


func finish() -> Array[MeshInstance3D]:
	var views: Array[MeshInstance3D] = []
	for tile: Array in _tiles.values():
		views.append((tile[0] as Mason).finish())
		if tile[2]:
			views.append((tile[1] as Mason).finish(true, Level.LIT))
	return views


# Shapes. Everything below is in the piece's own space: x to its right, z to its front.

func _tri(a: Vector3, b: Vector3, c: Vector3, colour: Color, glowing := false) -> void:
	if glowing:
		_tile[2] = true
	(_light if glowing else _stone).tri(_place * a, _place * b, _place * c, colour)


## Flat shape through these points, turned towards `out`.
func _face(points: Array, out: Vector3, colour: Color, glowing := false) -> void:
	if _hidden(out):
		return
	var first: Vector3 = points[0]
	var turned := (points[2] as Vector3 - first).cross(points[1] as Vector3 - first).dot(out) < 0.0
	for i in range(1, points.size() - 1):
		if turned:
			_tri(points[0], points[i + 1], points[i], colour, glowing)
		else:
			_tri(points[0], points[i], points[i + 1], colour, glowing)


func _hidden(out: Vector3) -> bool:
	return not all_round and (_place.basis * out).z < -0.95


## `at` is the middle of the bottom. `tilt` leans it, for rubble and braces.
func _box(at: Vector3, size: Vector3, colour: Color, tilt := Basis(), glowing := false) -> void:
	var h := size * 0.5
	var middle := at + Vector3(0, h.y, 0)
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			if axis == 1 and side < 0.0 and tilt == Basis():
				continue
			var out := Vector3.ZERO
			out[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var c := out * h
			_face([middle + tilt * (c - u - v), middle + tilt * (c + u - v), middle + tilt * (c + u + v), middle + tilt * (c - u + v)], tilt * out, colour, glowing)


func _rod(a: Vector3, b: Vector3, thick: float, colour: Color) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(side, along, side.cross(along))
	_box((a + b) * 0.5 - Vector3(0, a.distance_to(b) * 0.5, 0), Vector3(thick, a.distance_to(b), thick), colour, basis)


func _column(at: Vector3, low: float, high: float, height: float, colour: Color, sides := 8) -> void:
	_stone.column(_place * at, low, high, height, colour, sides)


func _leaves(at: Vector3, size: Vector3) -> void:
	var turned := (_place.basis * size).abs()
	_stone.ball(_place * at, turned, Color(Color("587a3e").lightened(_rng.randf_range(0.0, 0.12)), Mason.LEAF), 7, 4)


# Walls. Side 0 is the front, 1 the right, 2 the left, 3 the back. u runs along the wall, y up, `off` away from it.

func _out(side: int) -> Vector3:
	return [Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD][side]


func _on(side: int, size: Vector2, u: float, y: float, off: float) -> Vector3:
	var out := _out(side)
	var along := Vector3.UP.cross(out)
	return out * ((size.y if side in [0, 3] else size.x) * 0.5 + off) + along * u + Vector3(0, y, 0)


func _panel(side: int, size: Vector2, u: float, y: float, wide: float, high: float, off: float, colour: Color, glowing := false) -> void:
	_face([_on(side, size, u - wide * 0.5, y, off), _on(side, size, u + wide * 0.5, y, off),
		_on(side, size, u + wide * 0.5, y + high, off), _on(side, size, u - wide * 0.5, y + high, off)], _out(side), colour, glowing)


func _ledge(side: int, size: Vector2, u: float, y: float, wide: float, high: float, deep: float, colour: Color) -> void:
	if _hidden(_out(side)):
		return
	var whole := Vector3(wide, high, deep) if side in [0, 3] else Vector3(deep, high, wide)
	_box(_on(side, size, u, y, deep * 0.5 - 0.01), whole, colour)


func _window(side: int, size: Vector2, u: float, y: float, wide: float, high: float, lit: bool, sill := true) -> void:
	_panel(side, size, u, y - 0.1, wide + 0.26, high + 0.28, 0.03, _look["trim"])
	_panel(side, size, u, y, wide, high, 0.06, Level.GLOW.darkened(_rng.randf() * 0.25) if lit else GLASS.lightened(_rng.randf() * 0.12), lit)
	_panel(side, size, u, y + high * 0.52, wide, 0.07, 0.08, _look["trim"])
	if sill:
		_ledge(side, size, u, y - 0.18, wide + 0.4, 0.12, 0.2, _look["trim"])


## Rows of windows on the three sides that can be seen.
func _windows(size: Vector2, from: float, floors: int, spacing: float, wide: float, high: float, sides := [0, 1, 2]) -> void:
	for side: int in sides:
		var length := size.x if side in [0, 3] else size.y
		var count := int((length - 0.8) / spacing)
		for row in floors:
			for i in count:
				_window(side, size, (i - (count - 1) * 0.5) * spacing, from + row * FLOOR, wide, high, _rng.randf() < 0.3)


## A flat roof with a wall round it, patched tar and a stone cap.
func _top(size: Vector2, y: float, edge: float, cap: Color) -> void:
	_box(Vector3(0, y - 0.3, 0), Vector3(size.x, 0.3, size.y), TAR)
	for i in 3:
		var spot := Vector2(_rng.randf_range(-0.3, 0.3) * size.x, _rng.randf_range(-0.3, 0.3) * size.y)
		_flat(spot, Vector2(_rng.randf_range(1.0, 2.4), _rng.randf_range(0.8, 2.0)), y + 0.03 + i * 0.01, TAR.darkened(0.16) if i % 2 else TAR.lightened(0.12))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0, y - 0.02, side * (size.y * 0.5 - 0.15)), Vector3(size.x, edge, 0.3), _look["wall"])
		_box(Vector3(side * (size.x * 0.5 - 0.15), y - 0.02, 0), Vector3(0.3, edge, size.y - 0.6), _look["wall"])
		_box(Vector3(0, y + edge - 0.02, side * (size.y * 0.5 - 0.12)), Vector3(size.x + 0.2, 0.14, 0.46), cap)
		_box(Vector3(side * (size.x * 0.5 - 0.12), y + edge - 0.02, 0), Vector3(0.46, 0.14, size.y - 0.7), cap)


## Mason's shader browns everything close to the ground. This is the colour that comes out right down there.
func _low(colour: Color) -> Color:
	return Color(minf(colour.r / 0.8, 1.0), minf(colour.g / 0.755, 1.0), minf(colour.b / 0.73, 1.0), colour.a)


func _flat(at: Vector2, size: Vector2, y: float, colour: Color) -> void:
	var h := size * 0.5
	_face([Vector3(at.x - h.x, y, at.y - h.y), Vector3(at.x + h.x, y, at.y - h.y), Vector3(at.x + h.x, y, at.y + h.y), Vector3(at.x - h.x, y, at.y + h.y)], Vector3.UP, colour)


## Puts another piece of the kit on this one.
func _mount(kind: String, at: Vector3, degrees := 0.0) -> void:
	var was := _place
	var words := _sign
	_place = was * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	_sign = (SIGNS[kind] as Array)[0] if SIGNS.has(kind) else ""
	call("_" + kind)
	_place = was
	_sign = words


## Striped cloth over a shop front.
func _awning(side: int, size: Vector2, u: float, y: float, wide: float, deep := 1.1) -> void:
	var count := maxi(3, roundi(wide / 0.5))
	var step := wide / count
	for i in count:
		var left := u - wide * 0.5 + i * step
		var colour: Color = _look["trim"] if i % 2 else _look["accent"]
		var a := _on(side, size, left, y, 0.02)
		var b := _on(side, size, left + step, y, 0.02)
		var c := _on(side, size, left + step, y - 0.5, deep)
		var d := _on(side, size, left, y - 0.5, deep)
		_face([a, b, c, d], Vector3.UP, colour)
		_face([d, c, (c + d) * 0.5 - Vector3(0, 0.26, 0)], _out(side), colour.darkened(0.12))


## Words made of triangles, so a sign costs no picture and no draw call. `fit` is the widest it may be.
func _words(text: String, middle: Vector3, out: Vector3, high: float, fit: float, colour: Color, glowing := false) -> void:
	if _hidden(out):
		return
	if not _letters.has(text):
		var mesh := TextMesh.new()
		mesh.font = load("res://assets/fonts/barlow_condensed_bold.woff2")
		mesh.text = text
		mesh.depth = 0.0
		mesh.font_size = 64
		mesh.pixel_size = 1.0 / 64.0
		mesh.curve_step = 5.0
		var shape := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = shape[Mesh.ARRAY_INDEX]
		var list := PackedVector3Array()
		if order.is_empty():
			list = points
		else:
			for i in order:
				list.append(points[i])
		_letters[text] = [list, mesh.get_aabb()]
	var box: AABB = _letters[text][1]
	var scale := minf(high / 0.72, fit / maxf(box.size.x, 0.01))
	var along := Vector3.RIGHT if out.y > 0.99 else Vector3.UP.cross(out).normalized()
	var up := out.cross(along)
	var centre := box.get_center()
	var list: PackedVector3Array = _letters[text][0]
	for i in range(0, list.size(), 3):
		var p: Array[Vector3] = []
		for k in 3:
			var from := (list[i + k] - centre) * scale
			p.append(middle + along * from.x + up * from.y)
		_tri(p[0], p[1], p[2], colour, glowing)


## A board with words on it.
func _board(side: int, size: Vector2, u: float, y: float, wide: float, high: float, colour: Color) -> void:
	_ledge(side, size, u, y, wide, high, 0.2, colour)
	_words(_sign, _on(side, size, u, y + high * 0.5, 0.22), _out(side), high * 0.62, wide - 0.5, _look["trim"])


## Shop windows, a door and a kick board on one side.
func _front(side: int, size: Vector2, wide: float, high: float) -> void:
	_panel(side, size, 0, 0, wide + 0.5, high + 0.3, 0.03, _look["accent"].darkened(0.15))
	var door := 1.3
	var pane := (wide - door - 0.6) * 0.5
	for way: float in [-1.0, 1.0]:
		var u := way * (door * 0.5 + 0.2 + pane * 0.5)
		var lit := _rng.randf() < 0.6
		_panel(side, size, u, 0.6, pane, high - 0.6, 0.06, Level.GLOW.darkened(0.2) if lit else GLASS, lit)
		_panel(side, size, u, 0.6, 0.08, high - 0.6, 0.08, _look["trim"])
		_ledge(side, size, u, 0, pane + 0.1, 0.6, 0.14, _look["accent"])
		if lit:
			_glow(_on(side, size, u, 0, 1.2), 2.8, 0.6)
	_panel(side, size, 0, 0.05, door, high - 0.1, 0.06, _look["accent"].darkened(0.35))
	_panel(side, size, 0, 1.1, door - 0.4, high - 1.5, 0.08, GLASS)


func _glow(at: Vector3, radius: float, strength: float) -> void:
	var there := _place * at
	lamps.append([Vector2(there.x, there.z), radius, strength])


# Buildings.

## One floor behind a tall front, as on any old main street in Texas.
func _shop() -> void:
	var size := Vector2(8, 9.4)
	_box(Vector3(0, 0, -0.3), Vector3(8, 3.9, 9.4), _look["wall"])
	_place = _place.translated_local(Vector3(0, 0, -0.3))
	_top(size, 3.9, 0.45, _look["trim"])
	_box(Vector3(0, 3.7, 4.55), Vector3(8, 0.9, 0.34), _look["wall"])
	_box(Vector3(0, 4.6, 4.55), Vector3(4.6, 0.4, 0.34), _look["wall"])
	_box(Vector3(0, 5.0, 4.6), Vector3(4.9, 0.14, 0.5), _look["trim"])
	for way: float in [-1.0, 1.0]:
		_box(Vector3(way * 3.2, 4.6, 4.6), Vector3(1.75, 0.14, 0.5), _look["trim"])
	_front(0, size, 6.6, 2.5)
	_awning(0, size, 0, 3.2, 7.4)
	_board(0, size, 0, 3.55, 6.2, 0.95, _look["accent"].darkened(0.3))
	for side: int in [1, 2]:
		_window(side, size, 1.6, 1.2, 1.3, 1.5, _rng.randf() < 0.4)
		_window(side, size, -1.8, 1.2, 1.3, 1.5, false)
	_mount("air_unit", Vector3(-1.8, 3.9, -1.5), 90)
	_mount("vent", Vector3(2.2, 3.9, -2.6))
	_mount("skylight", Vector3(1.4, 3.9, 1.2))


## A long steel diner with a rounded end at each side.
func _diner() -> void:
	var size := Vector2(10, 7)
	_box(Vector3.ZERO, Vector3(10, 3.2, 7), _look["trim"])
	for way: float in [-1.0, 1.0]:
		_column(Vector3(way * 5.0, 0, 0), 2.0, 2.0, 1.1, _look["accent"], 14)
		_column(Vector3(way * 5.0, 1.1, 0), 1.9, 1.9, 1.2, GLASS, 14)
		_column(Vector3(way * 5.0, 2.3, 0), 2.0, 2.0, 0.9, _look["trim"], 14)
	for side in 3:
		var length := size.x if side == 0 else size.y
		_panel(side, size, 0, 0, length, 1.05, 0.04, _look["accent"])
		for i in 2:
			_ledge(side, size, 0, 0.35 + i * 0.35, length, 0.08, 0.09, STEEL)
		for i in int(length / 1.4):
			_panel(side, size, (i - (int(length / 1.4) - 1) * 0.5) * 1.4, 1.2, 1.2, 1.05, 0.05, Level.GLOW.darkened(0.12), true)
	_ledge(0, size, 0, 0, 1.9, 2.6, 0.9, _look["accent"])
	_panel(0, size, 0, 0.1, 1.2, 2.2, 0.93, GLASS)
	_box(Vector3(0, 3.1, 0), Vector3(10.6, 0.25, 7.6), STEEL)
	_box(Vector3(0, 3.35, 0), Vector3(9.4, 0.3, 6.4), _look["accent"].lightened(0.1))
	for i in 7:
		_box(Vector3(-4.2 + i * 1.4, 3.64, 0), Vector3(0.14, 0.06, 6.2), STEEL)
	_box(Vector3(0, 3.3, 3.45), Vector3(6.0, 1.05, 0.24), _look["accent"].darkened(0.3))
	_words(_sign, Vector3(0, 3.83, 3.6), Vector3.BACK, 0.68, 5.4, Level.GLOW, true)
	_mount("air_unit", Vector3(-2.8, 3.66, -1.6))
	_mount("vent", Vector3(3.0, 3.66, -1.8))
	_glow(Vector3(0, 0, 5.0), 5.0, 0.8)


func _gas_station() -> void:
	# The kiosk.
	var was := _place
	_place = was * Transform3D(Basis(), Vector3(0, 0, -4))
	var size := Vector2(10, 4)
	_box(Vector3.ZERO, Vector3(10, 3.1, 4), _look["wall"])
	_top(size, 3.1, 0.3, _look["accent"])
	_front(0, size, 7.4, 2.3)
	_mount("air_unit", Vector3(3.0, 3.1, -0.3))
	_place = was
	# The canopy, with two pumps under it. It is seen from above, so its top carries the name as well.
	for way: float in [-1.0, 1.0]:
		_box(Vector3(way * 3.6, 0, 2.4), Vector3(0.45, 4.2, 0.45), _look["trim"])
		_box(Vector3(way * 3.6, 0, 2.4), Vector3(1.3, 0.16, 3.4), CONCRETE)
		for z: float in [1.35, 3.45]:
			_box(Vector3(way * 3.6, 0.16, z), Vector3(0.8, 1.55, 0.5), _look["accent"])
			_box(Vector3(way * 3.6, 1.71, z), Vector3(0.9, 0.18, 0.6), _look["trim"])
			_box(Vector3(way * 3.6, 1.05, z + 0.02), Vector3(0.56, 0.4, 0.52), GLASS)
	_box(Vector3(0, 4.1, 2.4), Vector3(13, 0.65, 6.6), _look["accent"])
	_box(Vector3(0, 4.28, 2.4), Vector3(13.06, 0.28, 6.66), _look["trim"])
	_box(Vector3(0, 4.75, 2.4), Vector3(12.4, 0.05, 6.0), _look["trim"].darkened(0.14))
	_words(_sign, Vector3(0, 4.83, 2.5), Vector3(0, 1, 0.02).normalized(), 2.2, 9.0, _look["accent"].darkened(0.2))
	_glow(Vector3(0, 0, 2.4), 6.0, 0.9)


## Ribbed steel with a low gable, a row of doors and a loading dock.
func _shed() -> void:
	var size := Vector2(20, 13)
	var wall := Color(Color(_look["wall"], 1.0).lightened(0.12), Mason.METAL)
	_place = _place.translated_local(Vector3(0, 0, -0.5))
	_box(Vector3.ZERO, Vector3(20, 0.9, 13), CONCRETE)
	_box(Vector3(0, 0.9, 0), Vector3(20, 4.1, 13), wall)
	for side in 3:
		var length := size.x if side == 0 else size.y
		for i in int(length / 1.0):
			_panel(side, size, i - length * 0.5 + 0.5, 0.9, 0.34, 4.1, 0.03, wall.darkened(0.14))
	# Two long slopes, with a seam every metre and a few plates that were replaced or rusted.
	for way: float in [-1.0, 1.0]:
		var out := Vector3(0, 7.0, way * 1.6).normalized()
		for i in 10:
			var x := -10.4 + i * 2.08
			var tone := wall.darkened(0.1)
			var luck := _rng.randf()
			if luck < 0.1:
				tone = Color(Color("9c7458"), Mason.METAL)
			elif luck < 0.25:
				tone = wall.lightened(0.2)
			_face([Vector3(x, 4.9, way * 7.0), Vector3(x + 2.08, 4.9, way * 7.0), Vector3(x + 2.08, 6.5, 0), Vector3(x, 6.5, 0)], out, tone)
			_face([Vector3(x - 0.06, 4.94, way * 7.0), Vector3(x + 0.06, 4.94, way * 7.0), Vector3(x + 0.06, 6.54, 0), Vector3(x - 0.06, 6.54, 0)], out, wall.lightened(0.3))
			if i in [2, 7]:
				_face([Vector3(x + 0.5, 5.28, way * 5.5), Vector3(x + 1.6, 5.28, way * 5.5), Vector3(x + 1.6, 6.1, way * 2.0), Vector3(x + 0.5, 6.1, way * 2.0)], out, Color("a9c6c4", 0.75))
		_face([Vector3(way * 10.0, 4.9, -6.5), Vector3(way * 10.0, 4.9, 6.5), Vector3(way * 10.0, 6.4, 0)], Vector3(way, 0, 0), wall)
		_face([Vector3(way * 10.4, 4.7, 7.0), Vector3(way * 10.4, 4.98, 7.0), Vector3(way * 10.4, 6.58, 0), Vector3(way * 10.4, 6.3, 0)], Vector3(way, 0, 0), _look["trim"])
		_face([Vector3(way * 10.4, 4.7, -7.0), Vector3(way * 10.4, 4.98, -7.0), Vector3(way * 10.4, 6.58, 0), Vector3(way * 10.4, 6.3, 0)], Vector3(way, 0, 0), _look["trim"])
	_box(Vector3(0, 6.46, 0), Vector3(20.8, 0.14, 0.5), wall.lightened(0.1))
	_box(Vector3(0, 4.72, 7.0), Vector3(20.8, 0.24, 0.1), _look["trim"])
	for i in 3:
		var u := -6.6 + i * 6.6
		_panel(0, size, u, 0.9, 3.9, 3.0, 0.05, Color("2c2b33"))
		for k in 5:
			_panel(0, size, u, 0.95 + k * 0.56, 3.5, 0.5, 0.08, Color("c9c2b2", 0.75).darkened(0.07 * (k % 2)))
		for way: float in [-1.0, 1.0]:
			_ledge(0, size, u + way * 1.5, 0.2, 0.3, 0.6, 0.24, Color("26252c"))
		for k in 6:
			_panel(0, size, u - 1.67 + k * 0.67, 0.72, 0.36, 0.18, 0.05, Color("f2b632"))
	# The name stands on the edge of the roof, where the camera can read it.
	_box(Vector3(0, 4.95, 6.75), Vector3(9.4, 1.5, 0.2), _look["accent"].darkened(0.25))
	_words(_sign, Vector3(0, 5.7, 6.87), Vector3.BACK, 1.05, 8.6, _look["trim"])
	for x: float in [-5.0, 0.0, 5.0]:
		_column(Vector3(x, 6.45, 0), 0.45, 0.45, 0.35, STEEL, 8)
		_column(Vector3(x, 6.8, 0), 0.62, 0.1, 0.3, STEEL, 8)


## Brick block with a cut corner, where the door is. The corner is at the front right.
func _corner(floors: int) -> void:
	var size := Vector2(12, 12)
	var cut := 2.6
	var top := 1.0 + floors * FLOOR
	var plan := [Vector2(-6, -6), Vector2(6, -6), Vector2(6, 6 - cut), Vector2(6 - cut, 6), Vector2(-6, 6)]
	var ring := func(grow: float, y: float, high: float, colour: Color) -> void:
		var k := 1.0 + grow / 6.0
		var lid := []
		for i in 5:
			var a: Vector2 = plan[i] * k
			var b: Vector2 = plan[(i + 1) % 5] * k
			var out := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
			_face([Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(b.x, y + high, b.y), Vector3(a.x, y + high, a.y)], out, colour)
			lid.append(Vector3(a.x, y + high, a.y))
		_face(lid, Vector3.UP, colour)
	ring.call(0.0, 0.0, top, _look["wall"])
	ring.call(0.12, 0.0, 0.5, CONCRETE.darkened(0.2))
	ring.call(0.16, 3.75, 0.22, _look["trim"])
	ring.call(0.12, top - FLOOR - 0.35, 0.14, _look["trim"])
	# The top edge: a brick wall under a wide cap, and the tar inside it.
	ring.call(0.3, top - 0.1, 0.3, _look["trim"])
	ring.call(0.0, top + 0.2, 0.4, _look["wall"])
	ring.call(0.1, top + 0.6, 0.12, _look["trim"])
	ring.call(-0.5, top + 0.72, 0.02, TAR)
	for side in 3:
		for row in floors - 1:
			for i in 3:
				var u := (i - 1) * 2.9
				u += -1.3 if side == 0 else (1.3 if side == 1 else 0.0)
				if side < 2 and absf(u) > 4.0:
					u = signf(u) * 4.3
				_window(side, size, u, 4.7 + row * FLOOR, 1.25, 1.75, _rng.randf() < 0.3)
	# The shop goes round the corner.
	for side: int in [0, 1]:
		var middle := -1.3 if side == 0 else 1.3
		_panel(side, size, middle, 0.4, 8.4, 2.8, 0.14, _look["accent"].darkened(0.2))
		for i in 3:
			var lit := _rng.randf() < 0.6
			_panel(side, size, middle - 2.75 + i * 2.75, 0.95, 2.4, 1.9, 0.17, Level.GLOW.darkened(0.2) if lit else GLASS, lit)
		_awning(side, size, middle, 3.55, 8.4, 1.2)
		_glow(_on(side, size, middle, 0, 1.4), 3.6, 0.6)
	var out := Vector3(1, 0, 1).normalized()
	var along := Vector3.UP.cross(out)
	var middle := Vector3(6 - cut * 0.5, 0, 6 - cut * 0.5)
	for part: Array in [[2.0, 0.4, 2.9, 0.14, _look["trim"]], [1.5, 0.4, 2.5, 0.17, _look["accent"].darkened(0.35)], [0.95, 1.2, 1.5, 0.2, GLASS]]:
		var a: Vector3 = middle + out * part[3] + Vector3(0, part[1], 0)
		_face([a - along * part[0] * 0.5, a + along * part[0] * 0.5, a + along * part[0] * 0.5 + Vector3(0, part[2], 0), a - along * part[0] * 0.5 + Vector3(0, part[2], 0)], out, part[4])
	# A sign that stands out from the corner, one letter or word per face.
	var high := FLOOR * (floors - 1) - 0.9
	_box(middle + out * 0.7 + Vector3(0, 4.3, 0), Vector3(1.9, minf(high, 2.1), 0.3), _look["accent"].darkened(0.3), Basis(Vector3.UP, PI / 4))
	var lines := _sign.split(" ")
	for i in lines.size():
		_words(lines[i], middle + out * 0.88 + Vector3(0, 4.3 + minf(high, 2.1) * (1.0 - (i + 0.5) / lines.size()), 0), out, 0.55, 1.6, Level.GLOW, true)
	_mount("water_tank", Vector3(-2.6, top + 0.74, -2.4))
	_mount("air_unit", Vector3(1.8, top + 0.74, -2.8))
	_mount("vent", Vector3(-3.4, top + 0.74, 3.0))
	for i in 7:  # ivy, from the ground up
		_leaves(Vector3(-6.05, 0.5 + i * 0.95, 3.6 + sin(i * 1.7) * 0.8), Vector3(0.28, 0.75, 0.9 - i * 0.07))


## A narrow New York house: steps to the door, iron stairs down the front and a heavy cornice.
func _walkup(floors: int) -> void:
	var size := Vector2(8, 10.6)
	var top := 1.2 + floors * FLOOR
	_place = _place.translated_local(Vector3(0, 0, -0.7))
	_box(Vector3.ZERO, Vector3(8, top, 10.6), _look["wall"])
	_top(size, top, 0.6, _look["trim"])
	_ledge(0, size, 0, 0, 8.1, 1.2, 0.12, _look["trim"].darkened(0.3))
	_ledge(0, size, 0, 4.1, 8.1, 0.16, 0.16, _look["trim"])
	# Cornice on brackets.
	_ledge(0, size, 0, top - 0.5, 8.3, 0.4, 0.45, _look["accent"])
	_ledge(0, size, 0, top - 0.1, 8.5, 0.16, 0.7, _look["accent"].lightened(0.12))
	for i in 6:
		_ledge(0, size, -3.5 + i * 1.4, top - 0.95, 0.24, 0.5, 0.32, _look["accent"].darkened(0.15))
	for row in floors:
		for i in 3:
			if row == 0 and i == 0:
				continue
			var u := -2.5 + i * 2.5
			_window(0, size, u, 1.9 + row * FLOOR, 1.2, 1.7, _rng.randf() < 0.35)
			_panel(0, size, u, 3.75 + row * FLOOR, 1.7, 0.24, 0.05, _look["trim"])
		for side: int in [1, 2]:
			for u: float in [-3.0, 0.0, 3.0]:
				if _rng.randf() < 0.75:
					_window(side, size, u, 1.9 + row * FLOOR, 1.0, 1.5, _rng.randf() < 0.3)
	# Steps and door.
	_panel(0, size, -2.5, 1.2, 1.6, 2.7, 0.04, _look["trim"])
	_panel(0, size, -2.5, 1.2, 1.2, 2.3, 0.08, _look["accent"].darkened(0.25))
	_panel(0, size, -2.5, 2.3, 0.8, 0.9, 0.1, Level.GLOW, true)
	for i in 4:
		_ledge(0, size, -2.5, 0, 1.9, 1.2 - i * 0.3, 0.45 + i * 0.3, CONCRETE.darkened(0.04 * i))
	for way: float in [-1.0, 1.0]:
		_rod(_on(0, size, -2.5 + way * 0.95, 2.0, 0.3), _on(0, size, -2.5 + way * 0.95, 1.1, 1.35), 0.07, IRON)
		_rod(_on(0, size, -2.5 + way * 0.95, 0, 1.35), _on(0, size, -2.5 + way * 0.95, 1.1, 1.35), 0.07, IRON)
	_glow(_on(0, size, -2.5, 0, 1.6), 3.0, 0.6)
	# Iron stairs from floor to floor.
	for row in range(1, floors):
		var y := 1.5 + row * FLOOR
		_ledge(0, size, 1.25, y, 4.4, 0.09, 1.15, IRON)
		_ledge_rail(size, 1.25, y, 4.4, 1.13)
		if row > 1:
			var way := 1.0 if row % 2 else -1.0
			for off: float in [0.45, 0.95]:
				_rod(_on(0, size, 1.25 + way * 1.5, y, off), _on(0, size, 1.25 - way * 1.2, y - FLOOR + 0.1, off), 0.08, IRON)
			for k in 7:
				var t := (k + 0.5) / 7.0
				_ledge_at(_on(0, size, 1.25 + way * lerpf(1.5, -1.2, t), y - t * (FLOOR - 0.1), 0.7), Vector3(0.28, 0.05, 0.5))
	_mount("stair_hut", Vector3(1.9, top, -2.8))
	_mount("water_tank" if _rng.randf() < 0.5 else "aerial", Vector3(-1.8, top, 0.6))
	_mount("vent", Vector3(2.6, top, 2.8))


func _ledge_at(at: Vector3, size: Vector3) -> void:
	_box(at, size, IRON)


func _ledge_rail(size: Vector2, u: float, y: float, wide: float, off: float) -> void:
	for h: float in [0.5, 0.95]:
		_box(_on(0, size, u, y + h, off), Vector3(wide, 0.05, 0.05), IRON)
	for i in 6:
		_box(_on(0, size, u + (i / 5.0 - 0.5) * wide, y, off), Vector3(0.05, 0.95, 0.05), IRON)
	for way: float in [-1.0, 1.0]:
		_box(_on(0, size, u + way * wide * 0.5, y + 0.9, off * 0.5), Vector3(0.05, 0.05, off), IRON)


## Plain flats with a column of balconies, each one kept by somebody else.
func _flats(floors: int) -> void:
	var size := Vector2(16, 10.8)
	var top := 1.0 + floors * FLOOR
	_place = _place.translated_local(Vector3(0, 0, -0.6))
	_box(Vector3.ZERO, Vector3(16, top, 10.8), _look["wall"])
	_top(size, top, 0.5, _look["trim"])
	for side in 3:
		_ledge(side, size, 0, 0, (16.2 if side == 0 else 11.0), 1.0, 0.12, CONCRETE.darkened(0.2))
	for row in floors:
		var y := 1.0 + row * FLOOR
		for side in 3:
			_panel(side, size, 0, y - 0.08, 16.0 if side == 0 else 10.8, 0.16, 0.04, _look["trim"].darkened(0.12))
		for u: float in [-2.1, 2.1]:
			_window(0, size, u, y + 0.9, 1.4, 1.5, _rng.randf() < 0.35, false)
		for side: int in [1, 2]:
			for u: float in [-3.2, 0.0, 3.2]:
				_window(side, size, u, y + 0.9, 1.3, 1.5, _rng.randf() < 0.3, false)
		for u: float in [-5.4, 5.4]:
			var lit := _rng.randf() < 0.4
			_panel(0, size, u, y + 0.1, 2.9, 2.3, 0.04, Level.GLOW.darkened(0.15) if lit else GLASS, lit)
			_panel(0, size, u, y + 0.1, 0.1, 2.3, 0.07, _look["trim"])
			if row:
				var cloth: Color = [_look["accent"], _look["trim"], Color("c98a2e"), Color("5f8a8c"), Color("8a6a90")][_rng.randi() % 5]
				_ledge(0, size, u, y - 0.14, 3.8, 0.16, 1.15, CONCRETE)
				_box(_on(0, size, u, y, 1.08), Vector3(3.8, 0.9, 0.08), cloth)
				for way: float in [-1.0, 1.0]:
					_box(_on(0, size, u + way * 1.87, y, 0.55), Vector3(0.07, 0.9, 1.05), cloth.darkened(0.15))
				if _rng.randf() < 0.45:
					_leaves(_on(0, size, u + _rng.randf_range(-1.0, 1.0), y + 0.95, 1.05), Vector3(0.7, 0.35, 0.3))
	_ledge(0, size, 0, 0, 2.6, 3.0, 0.35, _look["accent"])
	_panel(0, size, 0, 0.1, 1.9, 2.4, 0.38, GLASS)
	_ledge(0, size, 0, 3.0, 3.6, 0.2, 1.6, _look["trim"])
	_mount("stair_hut", Vector3(0, top, -2.5))
	_mount("air_unit", Vector3(-5.0, top, 1.0))
	_mount("air_unit", Vector3(-5.0, top, -1.2))
	_mount("water_tank", Vector3(5.2, top, -1.6))


## Bands of glass between stone fins. One of these has the lights on all night.
func _office(floors: int) -> void:
	var size := Vector2(16, 14)
	var top := 1.4 + floors * FLOOR
	_box(Vector3.ZERO, Vector3(16, top, 14), _look["wall"])
	_top(size, top, 0.7, _look["trim"])
	_curtain(size, 4.4, floors - 1, 2.0)
	for side in 3:
		var length := size.x if side == 0 else size.y
		_panel(side, size, 0, 0.5, length - 1.2, 3.2, 0.05, GLASS)
		for i in int(length / 4.0) + 1:
			_ledge(side, size, (i / float(int(length / 4.0)) - 0.5) * (length - 0.9), 0, 0.9, 4.1, 0.35, _look["trim"])
		_ledge(side, size, 0, 4.0, length + 0.6, 0.35, 0.5, _look["trim"])
	_ledge(0, size, 0, 0, 3.4, 3.4, 0.5, _look["accent"])
	_panel(0, size, 0, 0.1, 2.6, 2.7, 0.53, Level.GLOW.darkened(0.2), true)
	_ledge(0, size, 0, 3.3, 5.0, 0.24, 2.2, _look["accent"].darkened(0.2))
	_glow(Vector3(0, 0, 9.0), 4.0, 0.7)
	for x: float in [-4.6, -1.6, 1.4]:
		_mount("air_unit", Vector3(x, top, -2.6))
	_mount("stair_hut", Vector3(4.8, top, -3.0))
	_mount("aerial", Vector3(5.6, top, 2.0))


func _curtain(size: Vector2, from: float, floors: int, step: float) -> void:
	for side in 3:
		var length := size.x if side == 0 else size.y
		var count := int(length / step)
		for row in floors:
			_panel(side, size, 0, from + 0.55 + row * FLOOR, length - 0.8, FLOOR - 0.85, 0.05, GLASS.lightened(0.05 * (row % 3)))
			for i in count:
				if _rng.randf() < 0.2:
					_panel(side, size, (i - (count - 1) * 0.5) * step, from + 0.55 + row * FLOOR, step - 0.5, FLOOR - 0.85, 0.09, Level.GLOW.darkened(_rng.randf() * 0.35), true)
		for i in count + 1:
			var u := (i / float(count) - 0.5) * (length - 0.5)
			_ledge(side, size, u, from, 0.32, floors * FLOOR, 0.26, _look["trim"])


## For the skyline. It steps back twice and wears a different hat for each look, so no two are alike.
func _tower(floors: int) -> void:
	var low := maxi(3, floors / 2)
	var mid := maxi(2, floors / 3)
	var high := maxi(1, floors - low - mid)
	var y := 0.0
	var wide := 17.4
	for part: Array in [[low, 17.4], [mid, 13.6], [high, 9.6]]:
		wide = part[1]
		var size := Vector2(wide, wide)
		var tall: float = part[0] * FLOOR + 1.0
		_box(Vector3(0, y, 0), Vector3(wide, tall, wide), _look["wall"])
		_box(Vector3(0, y + tall, 0), Vector3(wide + 0.5, 0.5, wide + 0.5), _look["trim"])
		_curtain(size, y + 0.6, part[0], 2.2)
		y += tall + 0.5
	match LOOKS.values().find(_look) % 3:
		0:
			_stone.column(_place * Vector3(0, y, 0), 5.4, 0.4, 7.0, Color(Color("5f8f88"), Mason.METAL), 8)
			_column(Vector3(0, y + 6.8, 0), 0.14, 0.05, 5.0, IRON, 5)
		1:
			_box(Vector3(0, y, 0), Vector3(6.4, 3.2, 6.4), _look["accent"])
			_box(Vector3(0, y + 3.2, 0), Vector3(7.0, 0.4, 7.0), _look["trim"])
			_mount("water_tank", Vector3(0, y + 3.6, 0))
		2:
			_column(Vector3(0, y, 0), 4.0, 4.0, 2.6, _look["trim"], 12)
			_stone.ball(_place * Vector3(0, y + 2.6, 0), Vector3(3.7, 3.0, 3.7), Color(Color("c98a2e"), Mason.METAL), 12, 8)


## A shop that nobody looked after. The roof came down by itself and the garden moved in.
func _ruin() -> void:
	var wall: Color = _look["wall"]
	_flat(Vector2.ZERO, Vector2(8.6, 8.6), 0.05, _low(CONCRETE.darkened(0.3)))
	# Walls that end in steps, like bricks do.
	for side: int in [3, 1, 2, 0]:
		var size := Vector2(9, 9)
		for i in 9:
			var u := i - 4.0
			var tall: float = [3.2, 3.0, 2.3, 1.9, 1.2, 1.5, 0.9, 0.6, 0.4][i if side != 1 else 8 - i] + _rng.randf_range(-0.15, 0.15)
			if side == 3:
				tall = 3.2 - 0.25 * absf(u - 1.0) + _rng.randf_range(-0.15, 0.1)
			if side == 0:
				tall = [1.3, 0.7, 0.0, 0.0, 0.0, 0.3, 0.8, 0.6, 0.4][i]
			if tall > 0.0:
				var at := _on(side, size, u, 0, -0.2)
				_box(at, Vector3(1.0, tall, 0.4) if side in [0, 3] else Vector3(0.4, tall, 1.0), Color(wall.darkened(_rng.randf() * 0.1), wall.a))
	for beam: Array in [[Vector3(-3.6, 2.9, -2.6), Vector3(1.4, 0.3, -0.6)], [Vector3(-3.4, 2.4, -0.4), Vector3(0.6, 0.2, 1.6)], [Vector3(0.8, 2.8, -4.0), Vector3(1.8, 0.2, 0.6)]]:
		_rod(beam[0], beam[1], 0.24, WOOD.darkened(0.15))
	_box(Vector3(-1.0, 0.75, -1.9), Vector3(3.2, 0.12, 2.6), Color(Color("7d6a62"), Mason.METAL), Basis(Vector3.BACK, -0.42) * Basis(Vector3.RIGHT, 0.2))
	_scatter(Vector2(0.4, -0.4), 2.8, 16, 0.55)
	for spot: Vector3 in [Vector3(-3.5, 0.5, 1.8), Vector3(2.6, 0.4, -2.7), Vector3(3.5, 0.3, 1.2), Vector3(-0.4, 0.3, 2.4)]:
		_leaves(spot, Vector3(0.9, 0.6, 0.8))


## The top of a tall building as a floor to fight on. 0 is the roof, and the walls go down into the water.
func _rooftop() -> void:
	var size := Vector2(24, 20)
	_box(Vector3(0, -12.0, 0), Vector3(24, 12.0, 20), _look["wall"])
	_flat(Vector2.ZERO, Vector2(23.2, 19.2), 0.02, _low(CONCRETE.lightened(0.05)))
	for i in 5:
		_flat(Vector2(-9.6 + i * 4.8, 0), Vector2(0.08, 19.0), 0.035, _low(CONCRETE.darkened(0.3)))
	for i in 4:
		_flat(Vector2(0, -7.2 + i * 4.8), Vector2(23.0, 0.08), 0.035, _low(CONCRETE.darkened(0.3)))
	for i in 4:
		_flat(Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-7, 7)), Vector2(_rng.randf_range(1.5, 3.5), _rng.randf_range(1.5, 3.0)), 0.045 + i * 0.008, _low(CONCRETE.darkened(0.1 + 0.05 * (i % 2))))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0, 0, side * 9.8), Vector3(24, 0.85, 0.4), _look["wall"])
		_box(Vector3(side * 11.8, 0, 0), Vector3(0.4, 0.85, 19.2), _look["wall"])
		_box(Vector3(0, 0.85, side * 9.8), Vector3(24.3, 0.15, 0.6), _look["trim"])
		_box(Vector3(side * 11.8, 0.85, 0), Vector3(0.6, 0.15, 19.0), _look["trim"])
	_curtain(size, -11.0, 3, 2.4)


# Street things.

func _street_lamp() -> void:
	_column(Vector3.ZERO, 0.2, 0.14, 0.7, IRON, 8)
	_column(Vector3(0, 0.6, 0), 0.09, 0.07, 4.2, IRON, 6)
	_rod(Vector3(0, 4.7, 0), Vector3(0, 5.0, 1.2), 0.1, IRON)
	_box(Vector3(0, 4.86, 1.35), Vector3(0.42, 0.18, 0.9), IRON)
	_box(Vector3(0, 4.78, 1.35), Vector3(0.3, 0.1, 0.7), Level.GLOW, Basis(Vector3.UP, 0.001), true)
	_glow(Vector3(0, 0, 1.3), 5.5, 1.0)


func _traffic_light() -> void:
	_column(Vector3.ZERO, 0.2, 0.14, 0.5, IRON, 8)
	_column(Vector3(0, 0.4, 0), 0.1, 0.08, 4.4, IRON, 6)
	_rod(Vector3(0, 4.6, 0), Vector3(3.4, 4.8, 0), 0.1, IRON)
	for x: float in [1.9, 3.3]:
		_box(Vector3(x, 3.7, 0.05), Vector3(0.42, 1.15, 0.3), Color("c98a2e"))
		for i in 3:
			# Amber stays on. Red would read as danger.
			var on := i == 1
			_box(Vector3(x, 3.8 + i * 0.35, 0.16), Vector3(0.24, 0.24, 0.12), Level.GLOW if on else Color("2a2930"), Basis(), on)


func _bus_stop() -> void:
	for x: float in [-1.85, 1.85]:
		for z: float in [-0.65, 0.5]:
			_box(Vector3(x, 0, z), Vector3(0.1, 2.5, 0.1), IRON)
	_box(Vector3(0, 2.5, 0), Vector3(4.0, 0.14, 1.6), _look["accent"])
	_box(Vector3(0, 2.63, 0), Vector3(3.5, 0.05, 1.1), Color("b9d2d0", 0.75))
	_box(Vector3(0, 0.5, -0.66), Vector3(3.6, 1.8, 0.05), Color("8fb0b4", 0.75))
	_box(Vector3(-0.5, 0.45, -0.35), Vector3(2.3, 0.1, 0.45), WOOD)
	for x: float in [-1.4, 0.4]:
		_box(Vector3(x, 0, -0.35), Vector3(0.1, 0.45, 0.4), IRON)
	_box(Vector3(1.2, 0.6, -0.55), Vector3(0.95, 1.5, 0.14), Level.GLOW.darkened(0.25), Basis(), true)
	_words(_sign, Vector3(0, 2.72, 0.1), Vector3.UP, 0.8, 3.0, _look["accent"].darkened(0.35))
	_glow(Vector3(1.0, 0, 0.6), 2.6, 0.6)


## Stairs to the trains. The steps are drawn darker and darker, since the ground has no hole.
func _subway() -> void:
	for i in 7:
		_flat(Vector2(0, 2.2 - i * 0.62), Vector2(2.5, 0.62), 0.05, _low(CONCRETE.darkened(0.12 + i * 0.12)))
		_flat(Vector2(0, 2.48 - i * 0.62), Vector2(2.5, 0.07), 0.06, Color("f2b632").darkened(i * 0.13))
	for way: float in [-1.0, 1.0]:
		_box(Vector3(way * 1.38, 0, 0), Vector3(0.24, 0.55, 5.0), CONCRETE)
		for i in 9:
			_box(Vector3(way * 1.38, 0.55, -2.4 + i * 0.6), Vector3(0.06, 0.6, 0.06), _look["accent"])
		_box(Vector3(way * 1.38, 1.12, 0), Vector3(0.12, 0.1, 5.0), _look["accent"])
		_box(Vector3(way * 1.38, 0, 2.4), Vector3(0.2, 2.3, 0.2), _look["accent"])
		_light.ball(_place * Vector3(way * 1.38, 2.52, 2.4), Vector3.ONE * 0.27, Level.GLOW, 8, 5)
		_tile[2] = true
	_box(Vector3(0, 0, -2.4), Vector3(3.0, 1.2, 0.24), CONCRETE)
	_box(Vector3(0, 1.75, 2.4), Vector3(2.6, 0.55, 0.14), _look["accent"].darkened(0.3))
	_words(_sign, Vector3(0, 2.03, 2.49), Vector3.BACK, 0.4, 2.2, _look["trim"])
	_glow(Vector3(0, 0, 3.0), 3.6, 0.8)


func _food_cart() -> void:
	_box(Vector3(0, 0.45, 0), Vector3(2.0, 0.75, 1.0), STEEL)
	_box(Vector3(0, 0.5, 0.02), Vector3(2.04, 0.3, 1.02), _look["accent"])
	_box(Vector3(0.45, 1.2, 0), Vector3(0.9, 0.16, 0.7), STEEL.darkened(0.2))
	for way: float in [-1.0, 1.0]:
		for z: float in [-0.52, 0.52]:
			_box(Vector3(way * 0.6, 0.0, z), Vector3(0.5, 0.5, 0.08), Color("2a2930"), Basis(Vector3.BACK, 0.001))
	_column(Vector3(-0.5, 1.2, 0), 0.04, 0.04, 1.1, IRON, 5)
	# The parasol, which is all that can be seen from above.
	for i in 8:
		var a := Vector3(cos(TAU * i / 8) * 1.3, 2.05, sin(TAU * i / 8) * 1.3)
		var b := Vector3(cos(TAU * (i + 1) / 8) * 1.3, 2.05, sin(TAU * (i + 1) / 8) * 1.3)
		var hub := Vector3(-0.5, 2.6, 0)
		_face([hub, a + Vector3(-0.5, 0, 0), b + Vector3(-0.5, 0, 0)], Vector3.UP, _look["trim"] if i % 2 else _look["accent"])
	_words(_sign, Vector3(0, 1.0, 0.53), Vector3.BACK, 0.3, 1.8, _look["accent"].darkened(0.4))


func _news_box() -> void:
	_box(Vector3.ZERO, Vector3(0.4, 0.35, 0.35), IRON)
	_box(Vector3(0, 0.35, 0), Vector3(0.6, 0.85, 0.5), _look["accent"])
	_box(Vector3(0, 0.62, 0.24), Vector3(0.44, 0.42, 0.04), Color("e8e0cc"))
	_box(Vector3(0, 0.9, 0.25), Vector3(0.36, 0.08, 0.05), Color("3a3944"))


func _bench() -> void:
	for x: float in [-0.75, 0.75]:
		_box(Vector3(x, 0, 0), Vector3(0.1, 0.42, 0.6), IRON)
		_box(Vector3(x, 0.4, -0.3), Vector3(0.1, 0.5, 0.08), IRON)
	for i in 3:
		_box(Vector3(0, 0.42, -0.16 + i * 0.2), Vector3(1.9, 0.07, 0.16), WOOD.lightened(0.05 * (i % 2)))
	for i in 2:
		_box(Vector3(0, 0.56 + i * 0.2, -0.3), Vector3(1.9, 0.15, 0.06), WOOD)


func _tree_box() -> void:
	_box(Vector3.ZERO, Vector3(1.5, 0.45, 1.5), _look["trim"].darkened(0.2))
	_box(Vector3(0, 0.45, 0), Vector3(1.25, 0.04, 1.25), Color("5b4536"))
	_column(Vector3(0, 0.45, 0), 0.14, 0.09, 1.9, Color("6a5340"), 6)
	for blob: Array in [[Vector3(0, 2.9, 0), 1.05], [Vector3(0.45, 2.5, 0.3), 0.7], [Vector3(-0.5, 2.6, -0.2), 0.75], [Vector3(0.05, 3.55, -0.1), 0.65]]:
		_leaves(blob[0], Vector3(blob[1], blob[1] * 0.8, blob[1]))


func _bollard() -> void:
	_column(Vector3.ZERO, 0.17, 0.14, 0.8, IRON, 8)
	_column(Vector3(0, 0.56, 0), 0.165, 0.165, 0.12, Color("f2b632"), 8)
	_column(Vector3(0, 0.8, 0), 0.17, 0.05, 0.14, IRON, 8)


func _billboard() -> void:
	for x: float in [-2.4, 2.4]:
		_box(Vector3(x, 0, -0.1), Vector3(0.24, 3.2, 0.24), IRON)
		_rod(Vector3(x, 0.1, -0.45), Vector3(x, 3.4, -0.1), 0.12, IRON)
	# It leans back, so that the camera can read it.
	var lean := Basis(Vector3.RIGHT, -0.35)
	_box(Vector3(0, 3.0, -0.1), Vector3(7.0, 3.3, 0.2), _look["accent"].darkened(0.25), lean)
	_box(Vector3(0, 3.15, -0.02), Vector3(6.6, 3.0, 0.2), _look["trim"], lean)
	var out := lean * Vector3.BACK
	# Two lines at most.
	var middle := _sign.find(" ", _sign.length() / 2 - 2)
	var lines := [_sign] if middle < 0 else [_sign.left(middle), _sign.substr(middle + 1)]
	for i in lines.size():
		var y := (0.5 - (i + 0.5) / lines.size()) * 2.7
		_words(lines[i], Vector3(0, 4.65, -0.02) + out * 0.13 + lean * Vector3(0, y, 0), out, 1.9 / lines.size(), 6.0, _look["accent"].darkened(0.3))


## The town's water, on four legs. Everybody can see it, nobody checks it.
func _water_tower() -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_rod(Vector3(x * 2.2, 0, z * 2.2), Vector3(x * 1.5, 7.4, z * 1.5), 0.24, STEEL)
		_rod(Vector3(x * 2.1, 1.0, 2.1), Vector3(x * -1.7, 5.4, 1.7), 0.08, IRON)
		_rod(Vector3(x * 2.0, 2.4, 2.0), Vector3(x * 2.0, 2.4, -2.0), 0.1, IRON)
	_column(Vector3.ZERO, 0.28, 0.28, 7.4, STEEL, 8)
	_column(Vector3(0, 7.0, 0), 1.2, 2.5, 0.9, _look["trim"].darkened(0.1), 14)
	_column(Vector3(0, 7.9, 0), 2.5, 2.5, 2.7, _look["trim"], 14)
	_column(Vector3(0, 8.0, 0), 2.56, 2.56, 0.35, _look["accent"], 14)
	_column(Vector3(0, 10.6, 0), 2.7, 0.25, 1.5, Color(_look["accent"], 0.75), 14)
	_words(_sign, Vector3(0, 9.5, 2.56), Vector3.BACK, 1.0, 2.6, _look["accent"].darkened(0.3))


func _awning_stall() -> void:
	for x: float in [-1.5, 1.5]:
		_box(Vector3(x, 0, 0.75), Vector3(0.08, 2.0, 0.08), WOOD)
		_box(Vector3(x, 0, -0.75), Vector3(0.08, 2.5, 0.08), WOOD)
	_box(Vector3(0, 0, 0.35), Vector3(2.9, 0.85, 0.7), WOOD)
	for i in 4:
		var fruit := Color(["c98a2e", "7a4a78", "8fa04a", "d9b36a"][i])
		_box(Vector3(-1.05 + i * 0.7, 0.85, 0.35), Vector3(0.62, 0.14, 0.6), WOOD.lightened(0.15))
		for k in 3:
			_stone.ball(_place * Vector3(-1.22 + i * 0.7 + k * 0.17, 1.03, 0.25 + 0.16 * (k % 2)), Vector3.ONE * 0.12, fruit, 5, 3)
	for i in 7:
		var x := -1.6 + i * 3.2 / 7.0
		_face([Vector3(x, 2.5, -0.8), Vector3(x + 3.2 / 7.0, 2.5, -0.8), Vector3(x + 3.2 / 7.0, 2.0, 0.95), Vector3(x, 2.0, 0.95)], Vector3.UP, _look["trim"] if i % 2 else _look["accent"])


# Roof things.

func _water_tank() -> void:
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.9, 0.9]:
			_box(Vector3(x, 0, z), Vector3(0.16, 1.7, 0.16), IRON)
		_rod(Vector3(x, 0.1, 0.95), Vector3(-x, 1.6, 0.95), 0.07, IRON)
	_box(Vector3(0, 1.62, 0), Vector3(2.5, 0.14, 2.5), WOOD.darkened(0.35))
	for i in 12:  # staves
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		_face([Vector3(cos(a) * 1.35, 1.76, sin(a) * 1.35), Vector3(cos(b) * 1.35, 1.76, sin(b) * 1.35), Vector3(cos(b) * 1.25, 4.2, sin(b) * 1.25), Vector3(cos(a) * 1.25, 4.2, sin(a) * 1.25)],
			Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5)), WOOD.darkened(0.14 * (i % 2)))
	for y: float in [2.1, 3.0, 3.8]:
		_column(Vector3(0, y, 0), 1.37, 1.37, 0.08, IRON, 12)
	_column(Vector3(0, 4.2, 0), 1.6, 0.06, 1.3, Color("6d6a72", 0.75), 12)


func _air_unit() -> void:
	_box(Vector3.ZERO, Vector3(2.0, 1.15, 1.3), STEEL)
	_box(Vector3(0, 0.2, 0.01), Vector3(1.7, 0.7, 1.32), STEEL.darkened(0.35))
	for x: float in [-0.5, 0.5]:
		_column(Vector3(x, 1.15, 0), 0.42, 0.42, 0.1, IRON, 10)
		_box(Vector3(x, 1.24, 0), Vector3(0.74, 0.03, 0.12), STEEL.lightened(0.2), Basis(Vector3.UP, 0.6))
		_box(Vector3(x, 1.245, 0), Vector3(0.12, 0.03, 0.74), STEEL.lightened(0.2), Basis(Vector3.UP, 0.6))


func _skylight() -> void:
	_box(Vector3.ZERO, Vector3(2.6, 0.35, 1.8), CONCRETE.darkened(0.1))
	for way: float in [-1.0, 1.0]:
		for i in 3:
			var x := -1.15 + i * 0.78
			_face([Vector3(x, 0.38, way * 0.8), Vector3(x + 0.7, 0.38, way * 0.8), Vector3(x + 0.7, 0.86, 0), Vector3(x, 0.86, 0)], Vector3(0, 0.8, way * 0.5).normalized(), Level.GLOW.darkened(0.3) if i == 1 else GLASS.lightened(0.15), i == 1)
	_box(Vector3(0, 0.84, 0), Vector3(2.5, 0.06, 0.1), IRON)


func _stair_hut() -> void:
	_box(Vector3.ZERO, Vector3(2.6, 2.4, 3.0), _look["wall"])
	_box(Vector3(0, 2.4, 0), Vector3(2.8, 0.16, 3.2), _look["trim"])
	_box(Vector3(0, 2.56, 0), Vector3(2.4, 0.04, 2.8), TAR)
	_box(Vector3(0, 0, 1.5), Vector3(1.3, 2.05, 0.1), _look["trim"])
	_box(Vector3(0, 0, 1.53), Vector3(1.05, 1.95, 0.1), _look["accent"])


func _vent() -> void:
	_column(Vector3.ZERO, 0.24, 0.2, 0.85, STEEL, 8)
	_column(Vector3(0, 0.85, 0), 0.35, 0.06, 0.4, STEEL.darkened(0.15), 8)


func _aerial() -> void:
	_column(Vector3.ZERO, 0.06, 0.04, 4.0, IRON, 5)
	for i in 4:
		_box(Vector3(0, 2.3 + i * 0.45, 0), Vector3(1.5 - i * 0.28, 0.05, 0.05), STEEL)


# What is left lying about. It comes from neglect, not from a blow.

## Bits of wall and floor round a spot, thinner towards the edge.
func _scatter(at: Vector2, reach: float, count: int, size: float) -> void:
	for i in count:
		var far := sqrt(_rng.randf())
		var spot := at + Vector2.from_angle(_rng.randf() * TAU) * far * reach
		var big := size * lerpf(1.2, 0.45, far) * _rng.randf_range(0.7, 1.3)
		var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5)))
		var colour := CONCRETE.darkened(_rng.randf() * 0.25) if i % 3 else Color(Color(_look["wall"], 1.0).darkened(_rng.randf() * 0.15), 1.0)
		_box(Vector3(spot.x, big * 0.2 * (1.0 - far) * 2.0 - big * 0.15, spot.y), Vector3(big * 1.5, big * 0.55, big), _low(colour), tilt)


func _rubble_heap() -> void:
	_stone.ball(_place * Vector3(0, 0.0, 0), (_place.basis * Vector3(1.75, 0.75, 1.25)).abs(), _low(CONCRETE.darkened(0.32)), 9, 5)
	_scatter(Vector2.ZERO, 1.55, 22, 0.62)
	_box(Vector3(0.3, 0.55, 0.1), Vector3(1.7, 0.2, 1.1), CONCRETE.lightened(0.1), Basis.from_euler(Vector3(0.35, 0.5, 0.3)))
	for i in 4:
		_rod(Vector3(0.7 + i * 0.16, 0.7, 0.3 - i * 0.2), Vector3(1.3 + i * 0.13, 1.25 + 0.08 * (i % 2), 0.5 - i * 0.16), 0.045, Color("8a4f33", 0.75))


func _broken_wall() -> void:
	for i in 8:
		var tall: float = [0.5, 0.9, 1.5, 1.85, 1.7, 1.2, 1.0, 0.45][i] + _rng.randf_range(-0.1, 0.1)
		_box(Vector3(-1.75 + i * 0.5, 0, 0), Vector3(0.5, tall, 0.4), _look["wall"])
		if i in [2, 3, 4]:
			_box(Vector3(-1.75 + i * 0.5, 0.25, 0.02), Vector3(0.5, tall - 0.6, 0.42), _look["trim"].darkened(0.1))
	_scatter(Vector2(0.3, 0.0), 0.85, 8, 0.3)
	_leaves(Vector3(-1.5, 0.35, 0.3), Vector3(0.5, 0.4, 0.35))


func _slabs() -> void:
	for slab: Array in [[-0.8, -0.3, 1.3, 1.1, 0.2, 0.10], [0.5, -0.5, 1.2, 0.9, -0.5, -0.12], [0.1, 0.55, 1.4, 0.8, 0.1, 0.08], [1.15, 0.45, 0.6, 0.6, 0.9, 0.16], [-1.15, 0.7, 0.6, 0.5, 1.4, -0.1]]:
		_box(Vector3(slab[0], -0.04, slab[1]), Vector3(slab[2], 0.16, slab[3]), _low(CONCRETE.darkened(_rng.randf() * 0.14)), Basis.from_euler(Vector3(slab[5], slab[4], slab[5] * 0.6)))
	for spot: Vector3 in [Vector3(-0.1, 0.08, 0.05), Vector3(0.9, 0.08, -0.05)]:
		_leaves(spot, Vector3(0.22, 0.2, 0.2))


func _brick_spill() -> void:
	var brick := Color(Color(_look["wall"], 1.0), 1.0)
	for i in 22:
		var far := sqrt(_rng.randf())
		var spot := Vector2.from_angle(_rng.randf() * TAU) * far * Vector2(1.1, 0.8)
		_box(Vector3(spot.x, 0.16 * (1.0 - far), spot.y), Vector3(0.34, 0.15, 0.17), brick.lightened(_rng.randf() * 0.15), Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))))


func _fallen_sign() -> void:
	var lean := Basis(Vector3.RIGHT, 0.1)
	_box(Vector3(0, 0.06, 0), Vector3(3.3, 0.16, 1.3), _look["accent"].darkened(0.25), lean)
	_words(_sign, Vector3(0, 0.14, 0) + lean.y * 0.1, lean.y, 0.72, 2.9, _look["trim"])
	_rod(Vector3(-1.5, 0.1, -0.5), Vector3(-2.0, 0.3, -1.1), 0.08, IRON)
	_scatter(Vector2(1.2, 0.5), 0.6, 5, 0.22)
