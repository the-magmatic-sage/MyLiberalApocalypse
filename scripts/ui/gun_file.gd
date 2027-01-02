class_name GunFile
extends Control
## The sheet about one gun or melee weapon: what it is, and how its numbers stand with everything bolted on.

## Label, how long a full bar is, and where to read it. Shorter reloads and tighter aim fill the bar more.
const ROWS: Array[String] = ["Damage", "Fire rate", "Range", "Aim", "Magazine", "Reload", "Handling"]
const FULL := {"Damage": 100.0, "Fire rate": 14.0, "Range": 34.0, "Aim": 1.0, "Magazine": 110.0, "Reload": 1.0, "Handling": 1.1}
const GREEN := Color("4f7a12")

var id := "":
	set(value):
		id = value
		queue_redraw()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


static func share(row: String, stats: Dictionary) -> float:
	var value := 0.0
	match row:
		"Damage":
			value = float(stats["damage"]) * float(stats["pellets"])
		"Fire rate":
			value = float(stats["shots_per_second"])
		"Range":
			value = float(stats["range"])
		"Aim":
			value = 1.0 - sqrt(float(stats["spread_degrees"]) / 32.0)
		"Magazine":
			value = float(stats.get("magazine", 0))
		"Reload":
			value = 1.0 - seconds(stats) / 6.0 if stats.has("reload") else 0.0
		"Handling":
			value = float(stats.get("carry", 1.0)) - 0.6
			return clampf(value / 0.5, 0.04, 1.0)
	return clampf(value / float(FULL[row]), 0.04, 1.0)


## The time to fill the whole gun.
static func seconds(stats: Dictionary) -> float:
	return float(stats["reload"]) * (float(stats["magazine"]) if stats.has("reload_each") else 1.0)


static func words(row: String, stats: Dictionary) -> String:
	match row:
		"Damage":
			return "%d x %d" % [stats["damage"], stats["pellets"]] if int(stats["pellets"]) > 1 else ("%d, all near" if stats.has("blast") else "%d") % int(stats["damage"])
		"Fire rate":
			return "%.1f a second" % float(stats["shots_per_second"])
		"Range":
			return "%d m" % roundi(stats["range"])
		"Aim":
			return "%.1f degrees" % float(stats["spread_degrees"])
		"Magazine":
			return str(int(stats["magazine"])) if stats.has("magazine") else "Runs hot"
		"Reload":
			return "%.1f s" % seconds(stats) if stats.has("reload") else "None"
	return "%+d%% speed" % roundi((float(stats.get("carry", 1.0)) - 1.0) * 100.0)


func _draw() -> void:
	if id == "":
		return
	var swung := not Db.table("weapons").has(id)
	var look := Melee.row(id) if swung else Armoury.look(id)
	Look.paper(self, Rect2(Vector2(0, 10), size), Color(Look.INK, 0.5))
	Look.paper(self, Rect2(Vector2.ZERO, size))
	Look.cap(self, Rect2(0, 0, size.x, 48), Look.INK)
	Look.write(self, (look["kind"] as String).to_upper(), Vector2(30, 6), 30, Look.TAPE, Look.SLANT)
	var title := (Melee.title(id) if swung else Db.row("weapons", id)["name"] as String).to_upper()
	Look.write(self, title, Vector2(28, 50), Look.fit(title, Look.LOUD, 64, size.x - 60), Look.INK, Look.LOUD)
	Look.write(self, look["joke"], Vector2(30, 118), Look.fit(look["joke"], Look.SLANT, 28, size.x - 60), Look.RED, Look.SLANT)
	if swung:
		_swing_rows(look)
		return
	var special: String = look.get("trait", "")
	Look.write(self, special, Vector2(30, 148), Look.fit(special, Look.PLAIN, 25, size.x - 60), Look.INK)
	var now := Armoury.stats(id)
	var plain := Armoury.stats(id, [] as Array[String])
	for i in ROWS.size():
		_row(i, ROWS[i], share(ROWS[i], plain), share(ROWS[i], now), words(ROWS[i], now))
	_crits(float(now["crit"]))


func _swing_rows(row: Dictionary) -> void:
	var often := 1.0 / (float(row["windup"]) + float(row["recovery"]))
	var rows := [["Damage", float(row["damage"]) / 100.0, str(int(row["damage"]))], ["Speed", often / 3.5, "%.1f a second" % often],
		["Reach", float(row["range"]) / 3.8, "%.1f m" % float(row["range"])],
		["Width", float(row["arc_degrees"]) / 360.0, "All around" if int(row["arc_degrees"]) >= 360 else "%d degrees" % int(row["arc_degrees"])],
		["Shove", float(row["knockback"]) / 28.0, str(int(row["knockback"]))]]
	for i in rows.size():
		var full := clampf(rows[i][1], 0.04, 1.0)
		_row(i, rows[i][0], full, full, rows[i][2])
	_crits(float(row.get("crit", 0.0)))


func _crits(crit: float) -> void:
	if crit > 0.0:
		Look.write(self, "+%d%% crits" % roundi(crit * 100), Vector2(30, 8), 27, Look.PAPER, Look.SLANT, size.x - 60, HORIZONTAL_ALIGNMENT_RIGHT)


func _row(index: int, label: String, plain: float, now: float, text: String) -> void:
	var at := Vector2(30, 180 + index * 34)
	var long := size.x - 400.0
	Look.write(self, label, at, 26, Look.INK)
	var before := plain * long
	var after := now * long
	var box := Rect2(at + Vector2(140, 8), Vector2(long, 18))
	draw_style_box(Look.slab(Color(Look.INK, 0.14), 30), box)
	# What a part changed shows as a green or red end.
	if absf(before - after) > 1.0:
		Look.gauge(self, box, maxf(before, after) / long, GREEN if after > before else Look.RED, Color.TRANSPARENT)
	Look.gauge(self, box, minf(before, after) / long, Look.INK, Color.TRANSPARENT)
	Look.write(self, text, at + Vector2(154 + long, 0), 26, Look.INK, Look.PLAIN)
