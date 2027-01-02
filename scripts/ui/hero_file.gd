class_name HeroFile
extends Control
## The employee file of the hero on show.

const STATS: Dictionary[String, String] = {
	"max_health": "Health", "move_speed": "Speed", "crit": "Crits", "pickup_radius": "Pickup", "dodge_recovery": "Dodge"}

var row: Dictionary = {}:
	set(value):
		row = value
		queue_redraw()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	if row.is_empty():
		return
	var colour := Color(row["colour"] as String)
	var wide := size.x - 80.0
	Look.paper(self, Rect2(Vector2(0, 10), size), Color(Look.INK, 0.5))
	Look.paper(self, Rect2(Vector2.ZERO, size))
	Look.cap(self, Rect2(0, 0, size.x, 56), Look.INK)
	Look.write(self, "EMPLOYEE FILE", Vector2(40, 9), 32, Look.PAPER, Look.SLANT)
	Look.write(self, row["build"], Vector2(40, 9), 32, colour, Look.SLANT, wide, HORIZONTAL_ALIGNMENT_RIGHT)
	Look.write(self, (row["name"] as String).to_upper(), Vector2(38, 62), 128, Look.INK, Look.LOUD)
	Look.write(self, "%s, %d" % [row["title"], int(row["age"])], Vector2(40, 186), 38, Look.RED, Look.SLANT)
	_wrap(row["about"], Vector2(40, 240), 32, wide, Look.INK)
	draw_dashed_line(Vector2(40, 334), Vector2(size.x - 40, 334), Look.INK, 3.0, 10.0)
	Look.write(self, "ALWAYS", Vector2(40, 348), 28, Look.RED, Look.SLANT)
	Look.write(self, row["passive"], Vector2(150, 343), Look.fit(row["passive"], Look.PLAIN, 34, wide - 110), Look.INK)
	_draw_bonuses(Vector2(150, 392))
	for i in Player.SKILL_KEYS.size():
		_draw_skill(row["skills"][i], Player.SKILL_KEYS[i], Rect2(40, 442 + i * 80, wide, 74), colour)


func _draw_skill(skill: Dictionary, key: String, box: Rect2, colour: Color) -> void:
	draw_style_box(Look.slab(Look.INK, 37), box)
	var middle := box.position + Vector2(37, 37)
	draw_circle(middle, 31, colour, true, -1, true)
	SkillIcon.draw(self, skill, middle, 17, Look.INK)
	Look.key_cap(self, key, middle + Vector2(-22, -24), 30)
	Look.write(self, skill["name"], box.position + Vector2(82, 4), 34, colour, Look.LOUD)
	Look.write(self, "%d s" % int(skill["wait"]), box.position + Vector2(0, 8), 26, Look.MUTED, Look.SLANT, box.size.x - 26, HORIZONTAL_ALIGNMENT_RIGHT)
	var wide := box.size.x - 116
	Look.write(self, skill["text"], box.position + Vector2(82, 40), Look.fit(skill["text"], Look.PLAIN, 25, wide), Look.PAPER)


func _draw_bonuses(at: Vector2) -> void:
	var bonuses: Dictionary = row["bonuses"]
	if bonuses.is_empty():
		Look.write(self, "Average at everything else, and proud of it.", at, 28, Color("7a6c53"))
		return
	for stat: String in bonuses:
		var amount := float(bonuses[stat])
		var text := "%s %+d%%" % [STATS.get(stat, stat.capitalize()), roundi(amount * 100.0)]
		var long := Look.PLAIN.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 28
		draw_style_box(Look.slab(Color("4f7a12") if amount > 0.0 else Look.RED), Rect2(at, Vector2(long, 40)))
		Look.write(self, text, at + Vector2(14, 2), 28, Color.WHITE)
		at.x += long + 10


func _wrap(text: String, at: Vector2, most: int, width: float, colour: Color) -> void:
	draw_multiline_string(Look.PLAIN, at + Vector2(0, Look.PLAIN.get_ascent(most)), text, HORIZONTAL_ALIGNMENT_LEFT, width, most, -1, colour)
