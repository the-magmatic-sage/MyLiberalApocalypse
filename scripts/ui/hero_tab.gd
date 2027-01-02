class_name HeroTab
extends Button
## One hero in the row at the bottom of hero select.

var number := 1
var id := ""
var row: Dictionary = {}
var on := false:
	set(value):
		on = value
		queue_redraw()


func _init() -> void:
	flat = true
	for look: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())


func _draw() -> void:
	var colour := Color(row["colour"] as String)
	var lit := on or is_hovered()
	var top := 0.0 if on else 18.0
	draw_style_box(Look.slab(colour if on else Look.INK, 56, Look.PAPER if lit else colour, 5), Rect2(0, top, size.x, size.y - 18))
	var ink := Look.INK if on else Look.PAPER
	Look.face(self, id, colour if not on else Look.PAPER_DARK, Vector2(52, top + 50), 37, Look.INK if on else colour, 4)
	Look.write(self, (row["name"] as String).to_upper(), Vector2(104, top + 13), 42, ink, Look.LOUD)
	Look.write(self, row["title"], Vector2(104, top + 56), 24, ink, Look.SLANT)
	Look.key_cap(self, str(number), Vector2(size.x - 34, top + 8), 30)
