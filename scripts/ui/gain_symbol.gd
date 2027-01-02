class_name GainSymbol
## A picture for every Gain: assets/ui/icons/gain_<id>.png if there is one, or else drawn here in code.
## The drawn ones fit in a box of 200 by 200 around their middle.

const EDGE := 9.0
const BLUE := Color("4fb4ff")
const SKIN := Color("e8b083")
const SKIN_DARK := Color("9a6140")
const COPPER := Color("d98345")
const STEEL := Color("c9ced6")


static func draw(on: CanvasItem, id: String, at: Vector2, size := 200.0) -> void:
	if Icons.draw(on, "gain_" + id, at, size):
		return
	on.draw_set_transform(at, 0.0, Vector2.ONE * size / 200.0)
	_sketch(on, id, Vector2.ZERO)
	on.draw_set_transform(Vector2.ZERO)


static func _sketch(on: CanvasItem, id: String, at: Vector2) -> void:
	match id:
		"firm_handshake": _handshake(on, at)
		"gas_station_coffee": _coffee(on, at)
		"sharp_remark": _remark(on, at)
		"loud_opinions": _megaphone(on, at)
		"cool_head": _ice(on, at)
		"second_breakfast": _eggs(on, at)
		"thick_skin": _shield(on, at)
		"leg_day": _shoe(on, at)
		"selective_hearing": _muffs(on, at)
		"magnet_hat": _magnet(on, at)
		"lucky_penny": _penny(on, at)
		_:
			Look.burst(on, at, 92, Look.INK)
			Look.burst(on, at, 82, Look.TAPE)
			Look.write(on, "?", at + Vector2(-60, -72), 130, Look.INK, Look.LOUD, 120, HORIZONTAL_ALIGNMENT_CENTER)


static func _handshake(on: CanvasItem, at: Vector2) -> void:
	_bar(on, at + Vector2(-50, 24), at + Vector2(10, -12), 54, SKIN)
	_bar(on, at + Vector2(50, 24), at + Vector2(-6, -12), 54, SKIN_DARK)
	for i in 4:
		_bar(on, at + Vector2(-34 + i * 17, 20 + i * 3), at + Vector2(-22 + i * 17, -4 + i * 3), 14, SKIN)
	_bar(on, at + Vector2(4, -34), at + Vector2(-20, -50), 20, SKIN_DARK)
	_poly(on, at, [-98, 24, -62, -12, -28, 34, -62, 74], Look.RED)
	_poly(on, at, [98, 24, 62, -12, 28, 34, 62, 74], BLUE)


static func _coffee(on: CanvasItem, at: Vector2) -> void:
	for x: float in [-26, 4, 34]:
		on.draw_polyline(_points(at, [x, -58, x - 9, -70, x + 7, -84, x - 2, -98]), Look.INK, 8, true)
	_poly(on, at, [-56, -28, 56, -28, 42, 94, -42, 94], Look.PAPER)
	_poly(on, at, [-52, 4, 52, 4, 46, 56, -46, 56], Look.RED)
	_poly(on, at, [-64, -46, 64, -46, 64, -24, -64, -24], Look.INK)
	Look.burst(on, at + Vector2(0, 30), 22, Look.TAPE, 10)


static func _remark(on: CanvasItem, at: Vector2) -> void:
	_poly(on, at, [-6, 22, 34, 22, 74, 98, 20, 60], STEEL)
	_poly(on, at, [-90, -76, -74, -92, 74, -92, 90, -76, 90, 12, 74, 28, -74, 28, -90, 12], Look.PAPER)
	_poly(on, at, [-13, -74, 13, -74, 7, -24, -7, -24], Look.RED, 0)
	on.draw_circle(at + Vector2(0, -4), 12, Look.RED, true, -1, true)


static func _megaphone(on: CanvasItem, at: Vector2) -> void:
	_bar(on, at + Vector2(-34, 20), at + Vector2(-22, 74), 24, Look.INK)
	_poly(on, at, [-60, -26, 34, -72, 34, 62, -60, 22], Look.RED)
	_poly(on, at, [-88, -28, -56, -28, -56, 24, -88, 24], Look.PAPER)
	_bar(on, at + Vector2(38, -70), at + Vector2(38, 60), 18, Look.TAPE)
	for i: float in [-1, 0, 1]:
		_bar(on, at + Vector2(68, -5 + i * 30), at + Vector2(92, -5 + i * 50), 7, Look.INK, 0)


static func _ice(on: CanvasItem, at: Vector2) -> void:
	_poly(on, at, [-72, -52, -44, -84, 84, -84, 72, 66, 48, 88, -72, 88], Color("7fc9f2"))
	_poly(on, at, [-72, -52, 50, -52, 48, 88, -72, 88], Color("bfe8ff"))
	_poly(on, at, [-58, -38, -40, -38, -58, -8], Color.WHITE, 0)
	_poly(on, at, [-66, -14, 46, -14, 42, 16, 30, 26, 6, 26, -6, 2, -16, 2, -26, 26, -50, 26, -62, 14], Look.INK, 0)
	_poly(on, at, [-52, -6, -38, -6, -50, 12], Color.WHITE, 0)
	_poly(on, at, [6, -6, 20, -6, 8, 12], Color.WHITE, 0)
	on.draw_arc(at + Vector2(-10, 44), 20, 0.3, PI - 0.3, 16, Look.INK, 7, true)


static func _eggs(on: CanvasItem, at: Vector2) -> void:
	for egg: Vector2 in [Vector2(-34, -28), Vector2(36, 30)]:
		var white := PackedVector2Array()
		for i in 28:
			var turn := TAU * i / 28
			white.append(at + egg + Vector2.from_angle(turn) * (57 + 7 * sin(turn * 3 + egg.x) + 4 * sin(turn * 5)))
		_shape(on, white, Color.WHITE)
		_disc(on, at + egg, 24, Look.TAPE, 5)
		on.draw_circle(at + egg + Vector2(-8, -9), 6, Color.WHITE, true, -1, true)


static func _shield(on: CanvasItem, at: Vector2) -> void:
	_poly(on, at, [0, -96, 34, -80, 82, -74, 78, 10, 50, 62, 0, 98, -50, 62, -78, 10, -82, -74, -34, -80], SKIN)
	_bar(on, at + Vector2(-34, 30), at + Vector2(34, -36), 32, Look.PAPER, 6)
	_bar(on, at + Vector2(-34, -36), at + Vector2(34, 30), 32, Look.PAPER, 6)
	for dot: Vector2 in [Vector2(-7, -10), Vector2(7, -10), Vector2(-7, 4), Vector2(7, 4)]:
		on.draw_circle(at + dot, 3.5, Look.INK, true, -1, true)


static func _shoe(on: CanvasItem, at: Vector2) -> void:
	_poly(on, at, [-56, -62, -8, -62, 4, -34, 40, -8, 84, 4, 94, 34, -60, 34], Look.RED)
	_poly(on, at, [-64, 32, 96, 32, 90, 58, -58, 58], Look.PAPER)
	for i in 3:
		_bar(on, at + Vector2(-8 + i * 18, -22 + i * 13), at + Vector2(10 + i * 18, -38 + i * 13), 7, Look.PAPER, 0)
	for i in 3:
		_bar(on, at + Vector2(-98 + i * 6, -34 + i * 30), at + Vector2(-74, -34 + i * 30), 8, Look.INK, 0)


static func _muffs(on: CanvasItem, at: Vector2) -> void:
	on.draw_arc(at + Vector2(0, 6), 70, PI, TAU, 32, Look.INK, 32, true)
	on.draw_arc(at + Vector2(0, 6), 70, PI, TAU, 32, Look.TAPE, 15, true)
	for side: float in [-1, 1]:
		_bar(on, at + Vector2(side * 68, 8), at + Vector2(side * 68, 62), 42, Look.RED)
		_bar(on, at + Vector2(side * 42, 14), at + Vector2(side * 42, 56), 16, Look.INK, 0)


static func _magnet(on: CanvasItem, at: Vector2) -> void:
	for side: float in [-1, 1]:
		_poly(on, at, [side * 74, 20, side * 30, 20, side * 30, 90, side * 74, 90], Look.RED)
		_poly(on, at, [side * 74, 60, side * 30, 60, side * 30, 90, side * 74, 90], STEEL)
	on.draw_arc(at + Vector2(0, 24), 52, PI, TAU, 32, Look.INK, 62, true)
	on.draw_arc(at + Vector2(0, 24), 52, PI, TAU, 32, Look.RED, 44, true)
	_poly(on, at, [-42, -46, -32, -96, 32, -96, 42, -46], BLUE)
	_bar(on, at + Vector2(-66, -46), at + Vector2(66, -46), 16, BLUE)


static func _penny(on: CanvasItem, at: Vector2) -> void:
	_disc(on, at, 84, COPPER)
	on.draw_arc(at, 66, 0, TAU, 48, Color("8f4d22"), 6, true)
	# A four-leaf clover, so the coin shows nobody.
	_bar(on, at + Vector2(0, 8), at + Vector2(14, 48), 9, Color("8f4d22"), 0)
	for i in 4:
		on.draw_circle(at + Vector2.from_angle(PI * 0.25 + i * PI * 0.5) * 24 - Vector2(0, 6), 20, Color("8f4d22"), true, -1, true)


static func _points(at: Vector2, numbers: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, numbers.size(), 2):
		points.append(at + Vector2(numbers[i], numbers[i + 1]))
	return points


static func _poly(on: CanvasItem, at: Vector2, numbers: Array, colour: Color, edge := EDGE) -> void:
	_shape(on, _points(at, numbers), colour, edge)


static func _shape(on: CanvasItem, points: PackedVector2Array, colour: Color, edge := EDGE) -> void:
	if edge > 0.0:
		var around := points.duplicate()
		around.append(points[0])
		on.draw_polyline(around, Look.INK, edge, true)
		for point in points:
			on.draw_circle(point, edge * 0.5, Look.INK, true, -1, true)
	Look.shape(on, points, colour)


static func _bar(on: CanvasItem, from: Vector2, to: Vector2, wide: float, colour: Color, edge := EDGE) -> void:
	for layer: Array in [[wide + edge, Look.INK], [wide, colour]]:
		if layer[0] > wide or layer[1] == colour:
			on.draw_line(from, to, layer[1], layer[0], true)
			for end: Vector2 in [from, to]:
				on.draw_circle(end, layer[0] * 0.5, layer[1], true, -1, true)


static func _disc(on: CanvasItem, at: Vector2, radius: float, colour: Color, edge := EDGE) -> void:
	on.draw_circle(at, radius + edge * 0.5, Look.INK, true, -1, true)
	on.draw_circle(at, radius - edge * 0.5, colour, true, -1, true)
