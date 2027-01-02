class_name GearPanel
extends Control
## Bottom right: both weapons with their heat or rounds, the hero's skill and the dodge.

const SLOT := Vector2(190, 92)
const HEAT_BLOCKS := 14

var _player: Player
var _clock := 0.0
var _seen := ""


func refresh(player: Player, delta: float) -> void:
	_player = player
	_clock += delta
	var weapon := player.weapon()
	var blink := int(_clock * 8.0) % 2 if weapon.locked_for > 0.0 else 0
	var now := "%s %d %.2f %.2f %d %.1f %.2f %d %s" % [weapon.id, weapon.rounds, weapon.reload_share(), weapon.heat / weapon.heat_capacity(), blink,
		player.skill.wait, player.dodge_wait, int(weapon.locked_for > 0.0), player.character["name"]] + str(player.disputed, player.hands_full)
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	var colour := Color(_player.character["colour"] as String)
	var right := size.x
	var slots := _player.weapons.size()
	for i in slots:
		var at := Vector2(right - (SLOT.x + 14) * (slots - i), size.y - 158)
		_draw_slot(_player.weapons[i], at, i == _player.weapon_index, colour)
	if _player.disputed >= 0:
		_draw_tag(Vector2(right - (SLOT.x + 14) * (slots - _player.disputed), size.y - 204), "DISPUTED: HALF DAMAGE", Look.RED)
	if _player.hands_full:
		_draw_tag(Vector2(right - (SLOT.x + 14) * (slots - _player.weapon_index), size.y - 110), "SHOOT TO THROW", Look.TAPE)
	var meter := _draw_rounds if _player.weapon().has_magazine() else _draw_heat
	meter.call(Vector2(right - (SLOT.x + 14) * slots, size.y - 54), (SLOT.x + 14) * slots - 14)
	var left := right - (SLOT.x + 14) * slots
	var skill := _player.skill
	_draw_round(Vector2(left - 88, size.y - 92), 58, skill.wait / float(skill.row["wait"]), "R", skill.wait, colour)
	var title: String = skill.row["name"]
	Look.write(self, title, Vector2(left - 188, size.y - 34), 26, Look.PAPER, Look.SLANT, 200, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var recovery := _player.boosts.lowered(float(Db.table("player")["dodge"]["recovery"]), "dodge_recovery")
	_draw_round(Vector2(left - 208, size.y - 78), 40, _player.dodge_wait / recovery, "DODGE", 0.0, Look.PAPER)


func _draw_tag(at: Vector2, text: String, colour: Color) -> void:
	draw_style_box(Look.slab(colour, 0.12, Look.INK, 4), Rect2(at, Vector2(SLOT.x, 34)))
	Look.write(self, text, at + Vector2(6, 3), Look.fit(text, Look.SLANT, 24, SLOT.x - 22), Look.INK if colour == Look.TAPE else Look.PAPER, Look.SLANT, SLOT.x - 12, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_slot(weapon: Weapon, at: Vector2, active: bool, colour: Color) -> void:
	var lift := Vector2(0, -10) if active else Vector2(0, 14)
	var tall := SLOT.y if active else SLOT.y - 24
	draw_style_box(Look.slab(Look.PAPER if active else Color(Look.INK, 0.8), 0.12, colour if active else Look.INK, 5), Rect2(at + lift, Vector2(SLOT.x, tall)))
	var title: String = weapon.stats["name"]
	var paint := Look.INK if active else Look.MUTED
	GunCard.picture(self, weapon.id, Rect2(at + lift + (Vector2(24, 6) if active else Vector2(48, 10)), Vector2(142, 50) if active else Vector2(112, 46)), paint)
	if active:
		Look.write(self, title, at + lift + Vector2(6, 57), Look.fit(title, Look.SLANT, 26, SLOT.x - 24), Look.INK, Look.SLANT, SLOT.x - 12, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		Look.write(self, "F", at + lift + Vector2(16, 4), 26, Look.MUTED, Look.SLANT)


func _draw_heat(at: Vector2, wide: float) -> void:
	var weapon := _player.weapon()
	var share := weapon.heat / weapon.heat_capacity()
	var jammed := weapon.locked_for > 0.0
	draw_style_box(Look.slab(Look.INK, 0.25), Rect2(at, Vector2(wide, 32)))
	var step := (wide - 12.0) / HEAT_BLOCKS
	for i in HEAT_BLOCKS:
		var on := share * HEAT_BLOCKS > i
		var colour := Look.TAPE.lerp(Look.RED, pow(i / float(HEAT_BLOCKS - 1), 1.5)) if on else Color(1, 1, 1, 0.12)
		draw_style_box(Look.slab(Look.RED if jammed and on else colour, 0.25), Rect2(at + Vector2(7 + i * step, 5), Vector2(step - 4, 22)))
	if jammed:
		var box := Rect2(at + Vector2(wide * 0.5 - 90, -4), Vector2(180, 40))
		draw_style_box(Look.slab(Look.TAPE if int(_clock * 8.0) % 2 == 0 else Look.PAPER, 0.25), box)
		Look.write(self, "JAMMED", box.position, 36, Look.INK, Look.LOUD, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)


## How much is left in the gun. While loading, the bar fills up again.
func _draw_rounds(at: Vector2, wide: float) -> void:
	var weapon := _player.weapon()
	var full := weapon.magazine()
	var loading := weapon.is_reloading()
	var low := weapon.rounds <= ceili(full * 0.25)
	draw_style_box(Look.slab(Look.INK, 0.25), Rect2(at, Vector2(wide, 32)))
	var bar := wide - 132.0
	var share := weapon.reload_share() if loading and not weapon.loads_each() else weapon.rounds / float(full)
	var colour := Look.PAPER if loading else (Look.RED if low else Look.TAPE)
	if full <= 16:
		var step := bar / full
		for i in full:
			draw_style_box(Look.slab(colour if share * full > i else Color(1, 1, 1, 0.12), 0.25), Rect2(at + Vector2(7 + i * step, 5), Vector2(step - 4, 22)))
	else:
		draw_style_box(Look.slab(Color(1, 1, 1, 0.12), 0.25), Rect2(at + Vector2(7, 5), Vector2(bar - 4, 22)))
		if share > 0.02:
			draw_style_box(Look.slab(colour, 0.25), Rect2(at + Vector2(7, 5), Vector2((bar - 4) * share, 22)))
	if loading:
		Look.write(self, "RELOADING", at + Vector2(0, 0), 27, Look.RED if not weapon.loads_each() else Look.PAPER, Look.LOUD, bar, HORIZONTAL_ALIGNMENT_CENTER, 6)
	Look.write(self, "%d/%d" % [weapon.rounds, full], at + Vector2(wide - 124, -4), 36, Look.RED if low else Look.PAPER, Look.LOUD, 116, HORIZONTAL_ALIGNMENT_RIGHT, 6)


func _draw_round(middle: Vector2, radius: float, left: float, key: String, seconds: float, colour: Color) -> void:
	var ready := left <= 0.0
	draw_circle(middle, radius + 6, Look.INK, true, -1, true)
	draw_circle(middle, radius, colour if ready else colour.darkened(0.45), true, -1, true)
	Look.pie(self, middle, radius, clampf(left, 0.0, 1.0), Color(Look.INK, 0.65))
	var text := str(ceili(seconds)) if seconds > 0.0 else key
	var most := Look.fit(text, Look.LOUD, roundi(radius * 1.15), radius * 1.55)
	var top := middle - Vector2(radius, Look.LOUD.get_height(most) * 0.5)
	Look.write(self, text, top, most, Look.INK if ready else Look.PAPER, Look.LOUD, radius * 2, HORIZONTAL_ALIGNMENT_CENTER)
