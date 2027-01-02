class_name Houses
extends RefCounted
## The houses of Pleasant Acres. Each fills its 8 by 12 metre block exactly, so what blocks is what you see.
## Roofs stay at 4.2 m and slope away to the north, because whoever stands behind a house is hidden by its roof.
## x runs from the back garden (-4) to the road (4), z from north (-6) to south (6), where the drive and the camera are.

const EAVE := 2.7
const RIDGE := 4.2
const REACH := 4.5  # half the width of the roof
const NORTH := -6.5
const SOUTH := 6.4
const TRIM := Color("f3ecdb")
const LOOKS := {
	"cream": {"wall": Color("e2d3ae"), "roof": Color("8f5240"), "accent": Color("3d7f82")},
	"sand": {"wall": Color("a9bfb2"), "roof": Color("4f8688"), "accent": Color("b5743f")},
	"rose": {"wall": Color("dcb095"), "roof": Color("6a5a70"), "accent": Color("7a4a78")},
}

var _stone: Mason
var _light: Mason
var _terrain: Terrain
var _rng := RandomNumberGenerator.new()
var _middle: Vector2
var _side := 1.0
var _look: Dictionary


func _init(stone: Mason, light: Mason, terrain: Terrain) -> void:
	_stone = stone
	_light = light
	_terrain = terrain


## `second` tells the two houses of one colour apart.
func build(area: Rect2, colour: String, faces_east: bool, second: bool) -> void:
	_middle = area.get_center()
	_side = 1.0 if faces_east else -1.0
	_look = LOOKS[colour]
	_rng.seed = hash(colour) + int(second)
	_walls(colour == "rose")
	_roof(colour == "sand")
	_front_door()
	_garage(1.9)
	_window(Vector3(-2.3, 1.05, 6.0), 1.5, true, colour != "cream")
	match colour:
		"cream":
			_cross_gable(-3.1, 2.3)
			_window(Vector3(4.0, 1.05, -3.1), 1.9, false, false)
			_window(Vector3(4.0, 1.05, 3.6), 1.5, false, true)
		"sand":
			for z: float in [-3.8, 3.8]:
				_window(Vector3(4.0, 1.05, z), 1.7, false, true)
		"rose":
			_dormer(1.0)
			_dormer(4.0)
			for z: float in [-3.8, 3.6]:
				_window(Vector3(4.0, 1.05, z), 1.5, false, false)
	_chimney(Vector2(-1.6, -1.6))
	if second:
		_solar()
	else:
		_dish()
	for spot: Vector2 in [Vector2(-2.6, 2.2), Vector2(-1.2, 4.6)]:
		_stone.column(_at(Vector3(spot.x, _height(spot.x) - 0.1, spot.y)), 0.09, 0.09, 0.45, Color("8f99a3"), 6)


func _at(p: Vector3) -> Vector3:
	return Vector3(_middle.x + p.x * _side, p.y, _middle.y + p.z)


## Height of the long slopes of the roof.
func _height(x: float) -> float:
	return RIDGE - (RIDGE - EAVE) * absf(x) / REACH


func _box(at: Vector3, size: Vector3, colour: Color) -> void:
	_stone.box(_at(at), size, colour)


func _pane(at: Vector3, out: Vector3, size: Vector2, lit: bool) -> void:
	_stone.plate(_at(at), Vector3(out.x * _side, 0, out.z), size, Color(Level.GLOW, Mason.GLASS_LIT if lit else Mason.GLASS))


## Flat face through these points, turned towards `out`.
func _face(points: Array, out: Vector3, colour: Color) -> void:
	var p: Array[Vector3] = []
	for point: Vector3 in points:
		p.append(_at(point))
	var outward := Vector3(out.x * _side, out.y, out.z)
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(outward) < 0.0:
		p.reverse()
	for i in range(1, p.size() - 1):
		_stone.tri(p[0], p[i], p[i + 1], colour)


func _walls(bricks: bool) -> void:
	var wall: Color = _look["wall"]
	_box(Vector3.ZERO, Vector3(8, 0.45, 12), Color(wall.darkened(0.45), Mason.BRICK))
	_box(Vector3(0, 0.45, 0), Vector3(7.9, EAVE - 0.35, 11.9), Color(wall, Mason.SIDING))
	if bricks:
		_box(Vector3(0, 0.45, 0), Vector3(7.98, 0.6, 11.98), Color(Color("b0694f"), Mason.BRICK))
	for x: float in [-3.95, 3.95]:
		for z: float in [-5.95, 5.95]:
			_box(Vector3(x, 0.45, z), Vector3(0.24, EAVE - 0.4, 0.24), TRIM)


func _roof(metal: bool) -> void:
	var colour: Color = _look["roof"]
	for side: float in [-1.0, 1.0]:
		_slope(Vector3(side * REACH, EAVE, NORTH), Vector3(side * REACH, EAVE, SOUTH), Vector3(0, RIDGE, SOUTH), Vector3(0, RIDGE, NORTH + REACH), colour, metal)
		# White boards along the gable, and the gutter.
		_face([Vector3(side * REACH, EAVE + 0.04, SOUTH + 0.02), Vector3(0, RIDGE + 0.04, SOUTH + 0.02), Vector3(0, RIDGE - 0.2, SOUTH + 0.02), Vector3(side * REACH, EAVE - 0.18, SOUTH + 0.02)], Vector3.BACK, TRIM)
		_face([Vector3(side * REACH, EAVE + 0.05, NORTH), Vector3(side * REACH, EAVE + 0.05, SOUTH), Vector3(side * REACH, EAVE - 0.14, SOUTH), Vector3(side * REACH, EAVE - 0.14, NORTH)], Vector3(side, 0, 0), TRIM)
	_slope(Vector3(-REACH, EAVE, NORTH), Vector3(REACH, EAVE, NORTH), Vector3(0, RIDGE, NORTH + REACH), Vector3(0, RIDGE, NORTH + REACH), colour, metal)
	_box(Vector3(0, RIDGE - 0.03, (NORTH + REACH + SOUTH) * 0.5), Vector3(0.28, 0.1, SOUTH - NORTH - REACH), _made_of(colour.darkened(0.25), metal))
	for side: float in [-1.0, 1.0]:
		_strip(Vector3(side * REACH, EAVE + 0.03, NORTH), Vector3(0, RIDGE + 0.03, NORTH + REACH), 0.12, Vector3(side, 3, -1).normalized(), _made_of(colour.darkened(0.25), metal))
		_strip(Vector3(side * REACH, EAVE, SOUTH - 0.06), Vector3(0, RIDGE, SOUTH - 0.06), 0.08, Vector3(side * 0.33, 1, 0).normalized(), TRIM)
	# The gable wall, with a round window.
	_face([Vector3(-4.0, 2.8, 5.97), Vector3(4.0, 2.8, 5.97), Vector3(0, 4.1, 5.97)], Vector3.BACK, Color((_look["wall"] as Color).lightened(0.06), Mason.SIDING))
	# Rain pipes at the two front corners.
	for side: float in [-1.0, 1.0]:
		var pipe: Array[Vector3] = [_at(Vector3(side * 4.4, EAVE - 0.05, 6.1)), _at(Vector3(side * 4.25, EAVE - 0.25, 6.1)), _at(Vector3(side * 4.06, EAVE - 0.45, 6.06)), _at(Vector3(side * 4.06, 0.25, 6.06)), _at(Vector3(side * 4.06, 0.1, 6.3))]
		_stone.tube(pipe, 0.055, 0.055, TRIM.darkened(0.1), 5)
	for ring: Array in [[0.42, TRIM], [0.31, Color(Level.GLOW, Mason.GLASS_LIT)]]:
		var points := []
		for i in 10:
			points.append(Vector3(cos(i * TAU / 10) * ring[0], 3.32 + sin(i * TAU / 10) * ring[0], 6.02 if ring[0] > 0.4 else 6.04))
		_face(points, Vector3.BACK, ring[1])


func _made_of(colour: Color, metal: bool) -> Color:
	return Color(colour, Mason.METAL if metal else Mason.SHINGLES)


## One slope, from the two ends of its lower edge to the two ends of the ridge. Shingles come from a picture.
## Sheet metal has a raised seam every metre. A white board edges the bottom.
func _slope(low_a: Vector3, low_b: Vector3, high_b: Vector3, high_a: Vector3, colour: Color, metal := false) -> void:
	var out := (low_b - low_a).cross(high_a - low_a).normalized()
	if out.y < 0.0:
		out = -out
	_face([low_a, low_b, high_b, high_a], out, _made_of(colour, metal))
	if metal:
		var parts := roundi(low_a.distance_to(low_b))
		for i in range(1, parts):
			_strip(low_a.lerp(low_b, i / float(parts)), high_a.lerp(high_b, i / float(parts)), 0.05, out, _made_of(colour.lightened(0.16), true))
	_strip(low_a, low_b, 0.08, out, TRIM)


## A flat line lying on a slope.
func _strip(a: Vector3, b: Vector3, half: float, out: Vector3, colour: Color) -> void:
	if a.distance_to(b) < 0.05:
		return
	var wide := (b - a).normalized().cross(out) * half
	var up := out * 0.03
	_face([a - wide + up, b - wide + up, b + wide + up, a + wide + up], out, colour)


func _front_door() -> void:
	var accent: Color = _look["accent"]
	_box(Vector3(4.0, 0, 0), Vector3(0.24, 2.35, 1.5), TRIM)
	_box(Vector3(4.06, 0.1, 0), Vector3(0.24, 2.1, 1.15), accent)
	_pane(Vector3(4.19, 1.45, 0), Vector3.RIGHT, Vector2(0.8, 0.5), true)
	_stone.arch(_at(Vector3(4.19, 1.72, 0)), Vector3(_side, 0, 0), 0.4, Color(Level.GLOW, Mason.GLASS_LIT))
	for z: float in [-1.0, 1.0]:  # A lantern on each side of the door.
		_stone.lathe(_at(Vector3(4.14, 1.75, z)), [Vector2(0.02, -0.08), Vector2(0.09, 0.0), Vector2(0.11, 0.24), Vector2(0.02, 0.36)], Color("3a3944"), 6)
		_light.ball(_at(Vector3(4.18, 1.86, z)), Vector3(0.1, 0.12, 0.1), Level.GLOW, 6, 4)
	_box(Vector3(4.2, 1.0, 0.42), Vector3(0.08, 0.1, 0.1), Color("f2b632"))
	_awning(Vector3(4.0, 2.45, 0), 1.9, false)
	_terrain.light(Vector2(_middle.x + 4.9 * _side, _middle.y), 2.2, 0.6)


## Towards the drive and the camera.
func _garage(x: float) -> void:
	_box(Vector3(x, 0, 6.0), Vector3(3.5, 2.4, 0.16), TRIM)
	for i in 4:
		_box(Vector3(x, 0.04 + i * 0.55, 6.04), Vector3(3.1, 0.5, 0.16), Color("b9b8b0").darkened(0.05 * (i % 2)))
	for i in 4:
		_pane(Vector3(x - 1.14 + i * 0.76, 1.95, 6.13), Vector3.BACK, Vector2(0.56, 0.32), true)
	_box(Vector3(x, 0.3, 6.14), Vector3(0.4, 0.06, 0.08), Color("3a3944"))
	_terrain.light(Vector2(_middle.x + x * _side, _middle.y + 6.9), 2.4, 0.55)


## A lit window with a white frame. `south` windows face the camera, the others the road.
func _window(at: Vector3, width: float, south: bool, awning: bool) -> void:
	var along := Vector3(1, 0, 0) if south else Vector3(0, 0, 1)
	var out := Vector3(0, 0, 1) if south else Vector3(1, 0, 0)
	var block := func(shift: float, up: float, wide: float, high: float, deep: float, colour: Color) -> void:
		_box(at + along * shift + Vector3.UP * up, along * wide + Vector3.UP * high + out * deep, colour)
	_pane(at + Vector3.UP * 0.575 + out * 0.06, out, Vector2(width, 1.15), true)
	for side: float in [-1.0, 1.0]:
		block.call(side * width * 0.5, -0.05, 0.1, 1.25, 0.24, TRIM)
		if not awning:
			block.call(side * (width * 0.5 + 0.27), -0.05, 0.4, 1.25, 0.18, _look["accent"])
	block.call(0.0, 1.12, width + 0.2, 0.11, 0.24, TRIM)
	block.call(0.0, -0.1, width + 0.3, 0.1, 0.4, TRIM)
	block.call(0.0, 0.0, 0.07, 1.15, 0.2, TRIM)
	block.call(0.0, 0.55, width, 0.06, 0.2, TRIM)
	if awning:
		_awning(at + Vector3.UP * 1.42, width + 0.35, south)
	var ground := _at(at + out * 0.8)
	_terrain.light(Vector2(ground.x, ground.z), 2.6, 0.7)


## Striped cloth. Seen from above it is what tells one house from another.
func _awning(at: Vector3, width: float, south: bool) -> void:
	var along := Vector3(1, 0, 0) if south else Vector3(0, 0, 1)
	var out := Vector3(0, 0, 1) if south else Vector3(1, 0, 0)
	var count := roundi(width / 0.3)
	# A quarter circle, like a sail full of wind.
	for i in count:
		var a := at + along * (i / float(count) - 0.5) * width
		var b := a + along * width / count
		var colour := Color(_look["accent"] if i % 2 else TRIM, Mason.CLOTH)
		var rows := []
		for k in 5:
			var bow := k / 4.0 * PI / 2.0
			var drop := out * 0.85 * sin(bow) + Vector3.DOWN * 0.5 * (1.0 - cos(bow))
			rows.append([_at(a + drop), _at(b + drop)])
		_stone.sheet(rows, _at(at + Vector3.DOWN), colour)
		var edge := out * 0.85 + Vector3.DOWN * 0.5
		_face([a + edge, b + edge, b + edge + Vector3.DOWN * 0.1, (a + b) * 0.5 + edge + Vector3.DOWN * 0.2, a + edge + Vector3.DOWN * 0.1], out, colour.darkened(0.1))


func _cross_gable(z: float, half: float) -> void:
	var top := 3.75
	var inner := REACH * (RIDGE - top) / (RIDGE - EAVE)
	for side: float in [-1.0, 1.0]:
		_slope(Vector3(4.8, EAVE, z + side * half), Vector3(4.4, EAVE, z + side * half), Vector3(inner, top, z), Vector3(4.8, top, z), (_look["roof"] as Color).lightened(0.1))
		_strip(Vector3(4.74, EAVE, z + side * half), Vector3(4.74, top, z), 0.08, Vector3(0, 2, side).normalized(), TRIM)
		_face([Vector3(4.82, EAVE + 0.06, z + side * half), Vector3(4.82, top + 0.1, z), Vector3(4.82, top - 0.14, z), Vector3(4.82, EAVE - 0.16, z + side * half)], Vector3.RIGHT, TRIM)
	_box(Vector3((4.8 + inner) * 0.5, top - 0.02, z), Vector3(4.8 - inner, 0.08, 0.2), (_look["roof"] as Color).darkened(0.25))
	_face([Vector3(4.03, 2.75, z - half + 0.2), Vector3(4.03, 2.75, z + half - 0.2), Vector3(4.03, top - 0.1, z)], Vector3.RIGHT, Color((_look["wall"] as Color).lightened(0.06), Mason.SIDING))


func _dormer(z: float) -> void:
	var front := 3.1
	var low := _height(front)
	var eave := 3.55
	var top := 3.98
	var meets := func(y: float) -> float: return REACH * (RIDGE - y) / (RIDGE - EAVE)
	_face([Vector3(front, low, z - 0.75), Vector3(front, low, z + 0.75), Vector3(front, eave, z + 0.75), Vector3(front, top - 0.05, z), Vector3(front, eave, z - 0.75)], Vector3.RIGHT, TRIM)
	_pane(Vector3(front + 0.03, low + 0.28, z), Vector3.RIGHT, Vector2(0.85, 0.36), true)
	for side: float in [-1.0, 1.0]:
		_face([Vector3(front, low, z + side * 0.75), Vector3(front, eave, z + side * 0.75), Vector3(meets.call(eave), eave, z + side * 0.75)], Vector3(0, 0, side), _look["wall"])
		_slope(Vector3(front + 0.25, eave - 0.06, z + side * 0.95), Vector3(meets.call(eave), eave - 0.06, z + side * 0.95), Vector3(meets.call(top), top, z), Vector3(front + 0.25, top, z), (_look["roof"] as Color).lightened(0.16))
		_strip(Vector3(front + 0.2, eave - 0.06, z + side * 0.95), Vector3(front + 0.2, top, z), 0.07, Vector3(0, 2, side).normalized(), TRIM)


func _chimney(at: Vector2) -> void:
	var low := _height(at.x) - 0.5
	_box(Vector3(at.x, low, at.y), Vector3(0.9, 4.45 - low, 0.9), Color(Color("a9654c"), Mason.BRICK))
	_box(Vector3(at.x, 4.45, at.y), Vector3(1.1, 0.14, 1.1), Color(Color("b9b0a2"), Mason.STONE))
	_stone.column(_at(Vector3(at.x, 4.55, at.y)), 0.2, 0.16, 0.35, Color("b8683f"), 7)


## Panels on the slope towards the road. Somebody here pays for their own power.
func _solar() -> void:
	var lift := Vector3(0.32, 0.95, 0.0) * 0.13
	for i in 3:
		for k in 2:
			var z := 2.3 + i * 1.25
			var x := 1.2 + k * 1.25
			if _look == LOOKS["rose"]:
				x = -x  # the dormers have that side
			var far := x + 1.15 * signf(x)
			var frame := []
			var glass := []
			for corner: Vector2 in [Vector2(x, z), Vector2(far, z), Vector2(far, z + 1.15), Vector2(x, z + 1.15)]:
				frame.append(Vector3(corner.x, _height(corner.x), corner.y) + lift)
				var inner := corner.lerp(Vector2((x + far) * 0.5, z + 0.575), 0.1)
				glass.append(Vector3(inner.x, _height(inner.x) + 0.015, inner.y) + lift)
			_face(frame, Vector3.UP, Color("c3c8cc"))
			_face(glass, Vector3.UP, Color(Color("243a63").lightened(0.06 * ((i + k) % 2)), Mason.METAL))


func _dish() -> void:
	var foot := Vector3(-2.2, _height(-2.2), 5.2)
	_stone.column(_at(foot), 0.05, 0.05, 0.5, Color("8f99a3"), 5)
	_stone.ball(_at(foot + Vector3(0, 0.62, 0.05)), Vector3(0.42, 0.42, 0.14), Color("d8d6cf"), 9, 5)
	_stone.ball(_at(foot + Vector3(0, 0.66, 0.34)), Vector3.ONE * 0.07, Color("3a3944"), 5, 4)
