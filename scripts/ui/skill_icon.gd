class_name SkillIcon
## A small picture for each kind of skill, drawn in code so that it stays sharp at any size.

## Jumping clear: an arrow over a hurdle.
static func dodge(on: CanvasItem, middle: Vector2, r: float, ink: Color) -> void:
	if Icons.draw(on, "hud_dodge", middle, r * 2.5):
		return
	on.draw_arc(middle + Vector2(-r * 0.1, r * 0.55), r * 0.95, PI * 1.02, PI * 1.78, 20, ink, r * 0.26, true)
	Look.shape(on, [middle + Vector2(r * 1.02, r * 0.42), middle + Vector2(r * 0.18, r * 0.2), middle + Vector2(r * 0.92, -r * 0.42)], ink)


## Draws around `middle`. `r` is half the width of the picture.
static func draw(on: CanvasItem, row: Dictionary, middle: Vector2, r: float, ink: Color) -> void:
	# A picture has its own colours, so it only takes over how see-through the ink is.
	if Icons.draw(on, "skill_" + Icons.id_of(row["name"]), middle, r * 2.5, Color(1, 1, 1, ink.a)):
		return
	var w := r * 0.2
	match row["kind"]:
		"rush":
			for i in 3:
				var tip := middle + Vector2(r * (0.95 - i * 0.62), 0)
				_line(on, [tip + Vector2(-r * 0.5, -r * 0.62), tip, tip + Vector2(-r * 0.5, r * 0.62)], Color(ink, ink.a * (1.0 - i * 0.28)), w * 1.3)
		"blast":
			Look.shape(on, _blast(middle, r), ink)
			on.draw_circle(middle, r * 0.4, Color(Look.PAPER, ink.a), true, -1, true)
			on.draw_circle(middle, r * 0.2, ink, true, -1, true)
		"shot":
			for i: int in [-1, 0, 1]:
				var way := Vector2.RIGHT.rotated(i * 0.42)
				var from := middle - Vector2(r * 0.85, 0)
				on.draw_line(from + way * r * 0.5, from + way * r * 1.45, ink, w, true)
				Look.shape(on, [from + way * r * 1.95, from + way.rotated(0.16) * r * 1.4, from + way.rotated(-0.16) * r * 1.4], ink)
		"throw":
			on.draw_arc(middle + Vector2(0, r * 0.75), r * 1.05, PI * 1.08, PI * 1.72, 20, ink, w * 0.8, true)
			_box(on, middle + Vector2(r * 0.52, -r * 0.02), r * 0.52, ink)
		"pull":
			for i in 4:
				var way := Vector2.from_angle(PI * 0.25 + i * PI * 0.5)
				var side := way.orthogonal() * r * 0.34
				Look.shape(on, [middle + way * r * 0.3, middle + way * r * 0.8 + side, middle + way * r * 0.8 - side], ink)
				on.draw_line(middle + way * r * 0.7, middle + way * r * 1.1, ink, w, true)
			on.draw_circle(middle, r * 0.17, ink, true, -1, true)
		"freeze":
			for i in 3:
				var way := Vector2.from_angle(PI * 0.5 + i * PI / 3.0)
				on.draw_line(middle - way * r, middle + way * r, ink, w * 0.9, true)
				for end: float in [-1.0, 1.0]:
					var root := middle + way * r * 0.5 * end
					for bend: float in [-0.7, 0.7]:
						on.draw_line(root, root + (way * end).rotated(bend) * r * 0.42, ink, w * 0.7, true)
		"burn":
			Look.shape(on, _flame(middle, r), ink)
			Look.shape(on, _flame(middle + Vector2(0, r * 0.38), r * 0.5), Color(Look.PAPER, ink.a))
		"summon":
			for x: float in [-0.62, 0.62, 0.0]:
				var big := 1.0 if x == 0.0 else 0.75
				var at := middle + Vector2(x * r, r * (0.1 if x == 0.0 else -0.05))
				on.draw_circle(at + Vector2(0, -r * 0.5 * big), r * 0.3 * big, ink, true, -1, true)
				Look.shape(on, [at + Vector2(-r * 0.45 * big, r * 0.75), at + Vector2(-r * 0.3 * big, -r * 0.1), at + Vector2(r * 0.3 * big, -r * 0.1), at + Vector2(r * 0.45 * big, r * 0.75)], ink)
		_:
			if row.has("heal"):
				on.draw_style_box(Look.slab(ink, 7), Rect2(middle - Vector2(r * 0.85, r * 0.3), Vector2(r * 1.7, r * 0.6)))
				on.draw_style_box(Look.slab(ink, 7), Rect2(middle - Vector2(r * 0.3, r * 0.85), Vector2(r * 0.6, r * 1.7)))
			else:
				for i in 3:
					var tip := middle + Vector2(0, r * (-0.85 + i * 0.58))
					_line(on, [tip + Vector2(-r * 0.66, r * 0.5), tip, tip + Vector2(r * 0.66, r * 0.5)], Color(ink, ink.a * (1.0 - i * 0.28)), w * 1.3)


static func _line(on: CanvasItem, points: PackedVector2Array, ink: Color, wide: float) -> void:
	on.draw_polyline(points, ink, wide, true)


static func _box(on: CanvasItem, middle: Vector2, half: float, ink: Color) -> void:
	on.draw_rect(Rect2(middle - Vector2(half, half), Vector2(half, half) * 2), ink)
	on.draw_rect(Rect2(middle - Vector2(half * 0.2, half), Vector2(half * 0.4, half * 0.9)), Color(Look.PAPER, ink.a))


static func _blast(middle: Vector2, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 16:
		points.append(middle + Vector2.from_angle(PI * i / 8.0) * r * (1.05 if i % 2 == 0 else 0.68))
	return points


static func _flame(middle: Vector2, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for spot: Vector2 in [Vector2(0.1, -1.05), Vector2(0.28, -0.5), Vector2(0.52, -0.62), Vector2(0.78, 0.1), Vector2(0.62, 0.66),
			Vector2(0.2, 0.95), Vector2(-0.24, 0.95), Vector2(-0.64, 0.64), Vector2(-0.76, 0.08), Vector2(-0.5, -0.42), Vector2(-0.3, -0.14), Vector2(-0.2, -0.66)]:
		points.append(middle + spot * r)
	return points
