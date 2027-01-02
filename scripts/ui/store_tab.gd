class_name StoreTab
extends Button
## The sign of one store in the mall's directory.

var slot := ""
var on := false:
	set(value):
		on = value
		queue_redraw()


func _init(which: String) -> void:
	slot = which
	flat = true
	for look: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())


func _draw() -> void:
	var lit := on or is_hovered() or has_focus()
	draw_style_box(Look.slab(Look.TAPE if on else Color(Look.INK, 0.86), 0.12, Look.PAPER if lit else Look.INK, 4), Rect2(Vector2.ZERO, size))
	var title: String = Db.table("mall")["stores"][slot]["name"]
	var most := Look.fit(title, Look.LOUD, 36, size.x - 116)
	var ink := Look.INK if on else Look.PAPER
	Look.write(self, title, Vector2(30, (size.y - Look.LOUD.get_height(most)) * 0.5), most, ink, Look.LOUD)
	var all := Wardrobe.in_store(slot)
	var mine := all.filter(Wardrobe.owns).size()
	Look.write(self, "%d/%d" % [mine, all.size()], Vector2(size.x - 84, size.y * 0.5 - 16), 27, Color(ink, 0.75), Look.SLANT, 62, HORIZONTAL_ALIGNMENT_RIGHT)
