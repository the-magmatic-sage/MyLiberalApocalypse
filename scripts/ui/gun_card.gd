class_name GunCard
extends Button
## One gun or melee weapon in the list at the weapon bench.

## Kept here, because a drawing does not hold on to its picture.
static var _pictures: Dictionary[String, Texture2D] = {}

var id := ""
## The hero who would swing it, for a melee weapon. Empty for a gun.
var hero := ""
var on := false:
	set(value):
		on = value
		queue_redraw()


func _init(which: String, for_hero := "") -> void:
	id = which
	hero = for_hero
	flat = true
	for look: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())


func _draw() -> void:
	var lit := on or is_hovered() or has_focus()
	draw_style_box(Look.slab(Look.TAPE if on else Color(Look.INK, 0.92), 33, Look.PAPER if lit else Look.INK, 4), Rect2(Vector2.ZERO, size))
	var ink := Look.INK if on else Look.PAPER
	var swung := hero != ""
	var locked := not Finds.owns("melee" if swung else "gun", id, hero)
	picture(self, id, Rect2(28, 6, 132, size.y - 12), Color(ink, 0.5) if locked else ink)
	var title: String = Melee.title(id) if swung else Db.row("weapons", id)["name"]
	var kind: String = (Melee.row(id) if swung else Armoury.look(id))["kind"]
	if locked:
		Look.write(self, "CRATE", Vector2(size.x - 72, size.y * 0.5 - 13), 20, Color(ink, 0.6), Look.SLANT, 56, HORIZONTAL_ALIGNMENT_RIGHT)
	Look.write(self, title, Vector2(168, 8), Look.fit(title, Look.SLANT, 30, size.x - 236), ink, Look.SLANT)
	Look.write(self, kind, Vector2(168, 37), Look.fit(kind, Look.PLAIN, 23, size.x - 244), Color(ink, 0.75))
	var slot := Armoury.carried.find(id)
	if swung and not locked and Armoury.melee(hero) == id:
		draw_circle(Vector2(size.x - 34, size.y * 0.5), 12, Look.RED, true, -1, true)
	if slot >= 0:
		draw_circle(Vector2(size.x - 34, size.y * 0.5), 20, Look.RED, true, -1, true)
		Look.write(self, str(slot + 1), Vector2(size.x - 54, size.y * 0.5 - 20), 32, Color.WHITE, Look.LOUD, 40, HORIZONTAL_ALIGNMENT_CENTER)


## The gun's side view, as big as fits.
static func picture(on_item: CanvasItem, gun: String, box: Rect2, colour: Color) -> void:
	var group := "gun" if Db.table("weapons").has(gun) else ("melee" if Db.table("melee").has(gun) else "part")
	if Icons.draw(on_item, "%s_%s" % [group, gun], box.get_center(), box.size.x, Color(1, 1, 1, colour.a)):
		return
	if not _pictures.has(gun):
		_pictures[gun] = load("res://assets/ui/guns/%s.png" % gun)
	var image := _pictures[gun]
	var shown := image.get_size() * minf(box.size.x / image.get_width(), box.size.y / image.get_height())
	on_item.draw_texture_rect(image, Rect2(box.position + (box.size - shown) * 0.5, shown), false, colour)
