class_name PaperSheet
extends Control
## A scalloped sheet of paper with lines of text, such as the pause notes and the final receipt.

const MARGIN := 36.0

## Each line: [left text, right text] or [heading]. An empty line is a dashed rule.
var lines: Array = []:
	set(value):
		lines = value
		queue_redraw()
var title := ""
## Lines after this many are not printed yet.
var printed := 999:
	set(value):
		if value != printed:
			printed = value
			queue_redraw()
var stamp := ""
var text_size := 32


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## As long as what is printed on it, so a receipt grows while it prints.
func _length() -> float:
	var y := 92.0
	for i in mini(lines.size(), printed):
		y += 24.0 if (lines[i] as Array).is_empty() else text_size * 1.3
	return minf(size.y, y + (150.0 if stamp != "" and printed >= lines.size() else 40.0))


func _draw() -> void:
	var tall := _length()
	Look.paper(self, Rect2(0, 10, size.x, tall), Color(Look.INK, 0.5))
	Look.paper(self, Rect2(0, 0, size.x, tall))
	var wide := size.x - MARGIN * 2
	Look.write(self, title, Vector2(MARGIN, 22), Look.fit(title, Look.LOUD, 54, wide), Look.INK, Look.LOUD, wide, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 92.0
	for i in mini(lines.size(), printed):
		var line: Array = lines[i]
		if line.is_empty():
			draw_dashed_line(Vector2(MARGIN, y + 10), Vector2(size.x - MARGIN, y + 10), Look.INK, 3.0, 10.0)
			y += 24.0
		elif line.size() == 1:
			Look.write(self, line[0], Vector2(MARGIN, y), text_size - 2, Look.RED, Look.SLANT)
			y += text_size * 1.3
		else:
			var gap := Look.write(self, line[1], Vector2(MARGIN, y), text_size, Look.INK, Look.PLAIN, wide, HORIZONTAL_ALIGNMENT_RIGHT)
			Look.write(self, line[0], Vector2(MARGIN, y), Look.fit(line[0], Look.PLAIN, text_size, wide - gap - 16), Look.INK)
			y += text_size * 1.3
	if stamp != "" and printed >= lines.size():
		draw_set_transform(Vector2(size.x * 0.5, tall - 92), -0.1)
		var most := Look.fit(stamp, Look.LOUD, 54, wide - 60)
		var half := Look.LOUD.get_string_size(stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, most).x * 0.5
		draw_style_box(Look.slab(Color(Look.RED, 0.0), 24, Look.RED, 6), Rect2(-half - 26, -40, half * 2 + 52, 80))
		Look.write(self, stamp, Vector2(-half, -Look.LOUD.get_height(most) * 0.5), most, Look.RED, Look.LOUD)
		draw_set_transform(Vector2.ZERO)
