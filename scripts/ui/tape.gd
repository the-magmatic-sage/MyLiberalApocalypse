class_name Tape
extends Control
## A strip of hazard tape.

var light := Look.TAPE
var dark := Look.INK


func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), light)
	var wide := size.y * 0.9
	var x := -size.y
	while x < size.x:
		Look.shape(self, PackedVector2Array([Vector2(x, size.y), Vector2(x + wide, size.y),
			Vector2(x + wide + size.y, 0), Vector2(x + size.y, 0)]), dark)
		x += wide * 2.0
