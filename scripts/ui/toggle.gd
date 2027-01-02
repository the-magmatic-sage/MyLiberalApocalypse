class_name Toggle
extends Button
## An on and off switch: a pill with a knob that slides over. The word is on it too, for those who can't tell the colours apart.

var _slide := 0.0


func _init() -> void:
	toggle_mode = true
	flat = true
	for look: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)


func _process(delta: float) -> void:
	var goal := 1.0 if button_pressed else 0.0
	if _slide != goal and is_visible_in_tree():
		_slide = move_toward(_slide, goal, delta * 8.0)
		queue_redraw()


func _draw() -> void:
	var lit := is_hovered() or has_focus()
	var on := button_pressed
	draw_style_box(Look.slab(Look.TAPE if on else Color("3a332b"), 30, Look.PAPER if lit else Look.INK, 4), Rect2(Vector2.ZERO, size))
	var half := size.y * 0.5
	Look.write(self, "ON" if on else "OFF", Vector2(12 if on else 42, half - 16), 27, Look.INK if on else Look.MUTED, Look.SLANT, size.x - 54, HORIZONTAL_ALIGNMENT_CENTER)
	draw_circle(Vector2(lerpf(half, size.x - half, _slide), half), half - 8, Look.INK if on else Look.PAPER, true, -1, true)
