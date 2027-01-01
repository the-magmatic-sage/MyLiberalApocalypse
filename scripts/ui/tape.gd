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
	# All stripes in one go. One call per stripe cost hundreds of draw calls for a full-screen banner.
	var points := PackedVector2Array()
	var order := PackedInt32Array()
	while x < size.x:
		var first := points.size()
		points.append_array([Vector2(x, size.y), Vector2(x + wide, size.y), Vector2(x + wide + size.y, 0), Vector2(x + size.y, 0)])
		for corner: int in [0, 1, 2, 0, 2, 3]:
			order.append(first + corner)
		x += wide * 2.0
	if not points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, points, PackedColorArray([dark]))
