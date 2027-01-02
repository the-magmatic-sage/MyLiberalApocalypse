class_name WearCard
extends Button
## One piece of clothing on the shelf: its picture, name, and a price sticker.

static var _pictures: Dictionary[String, Texture2D] = {}

var id := "":
	set(value):
		id = value
		queue_redraw()
## Worn in the mirror right now.
var tried := false
var worn := false


func _init() -> void:
	flat = true
	for look: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())


func _draw() -> void:
	if id == "":
		return
	var row := Wardrobe.row(id)
	var owned := Wardrobe.owns(id)
	var lit := is_hovered() or has_focus()
	draw_style_box(Look.slab(Color(Look.INK, 0.5), 28), Rect2(Vector2(0, 8), size))
	draw_style_box(Look.slab(Look.PAPER, 28, Look.RED if tried else (Look.TAPE if lit else Look.PAPER_DARK), 7), Rect2(Vector2.ZERO, size))
	draw_style_box(Look.slab(Color("4a3a66"), 18), Rect2(14, 14, size.x - 28, size.y - 74))
	if not _pictures.has(id):
		_pictures[id] = load("res://assets/ui/clothes/%s.png" % id)
	var tall := size.y - 78
	draw_texture_rect(_pictures[id], Rect2((size.x - tall) * 0.5, 16, tall, tall), false)
	var title: String = row["name"]
	Look.write(self, title, Vector2(12, size.y - 50), Look.fit(title, Look.SLANT, 30, size.x - 24), Look.INK, Look.SLANT, size.x - 24, HORIZONTAL_ALIGNMENT_CENTER)
	if worn or owned:
		var word := "WORN" if worn else "YOURS"
		draw_style_box(Look.slab(Look.LIFE if worn else Look.PAPER, 16, Look.INK, 3), Rect2(size.x - 104, 4, 100, 34))
		Look.write(self, word, Vector2(size.x - 104, 5), 27, Look.INK, Look.SLANT, 100, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var middle := Vector2(size.x - 38, 38)
		var can := Progress.wealth() >= int(row["price"])
		Look.burst(self, middle, 46, Look.INK)
		Look.burst(self, middle, 41, Look.TAPE if can else Look.MUTED)
		Look.write(self, str(int(row["price"])), middle - Vector2(40, 21), 36, Look.INK, Look.LOUD, 80, HORIZONTAL_ALIGNMENT_CENTER)
