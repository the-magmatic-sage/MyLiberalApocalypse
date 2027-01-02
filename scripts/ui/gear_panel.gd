class_name GearPanel
extends Control
## Bottom right: three skills, four weapon slots and what is left in the gun. Every key is written on the thing it does.

const SLOT := Vector2(112, 78)
const IN_HAND := Vector2(212, 104)
const GAP := 10.0
const HEAT_BLOCKS := 14
const SKILL := 43.0
const STICK_KEYS: Array[String] = ["LB", "B", "LT"]
## The bar under the guns, from the bottom of the panel.
const METER := 46.0

var _player: Player
var _clock := 0.0
var _seen := ""
var _ready_flash: Array[float] = [0.0, 0.0, 0.0]
var _was_ready: Array[bool] = [true, true, true]


func refresh(player: Player, delta: float) -> void:
	_player = player
	_clock += delta
	var weapon := player.weapon()
	var blink := int(_clock * 8.0) % 2 if weapon.locked_for > 0.0 else int(_clock * 3.0) % 2
	var now := "%s %d %.2f %.2f %d %.1f %d %s %s" % [weapon.id, weapon.rounds, weapon.reload_share(), weapon.heat / weapon.heat_capacity(), blink,
		player.dodge_wait, int(weapon.locked_for > 0.0), player.character["name"], player.by_stick]
	now += str(player.disputed, player.hands_full)
	for i in player.skills.size():
		var skill := player.skills[i]
		if skill.wait <= 0.0 and not _was_ready[i]:
			_ready_flash[i] = 1.0
		_was_ready[i] = skill.wait <= 0.0
		_ready_flash[i] = maxf(0.0, _ready_flash[i] - delta * 3.0)
		now += " %.1f %.2f %.1f" % [skill.wait, skill.share_left(), _ready_flash[i]]
	for other in player.weapons:
		now += " %s%d" % [other.id, other.rounds]
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	var colour := Color(_player.character["colour"] as String)
	var x := size.x
	var wide := IN_HAND.x + (SLOT.x + GAP) * (Armoury.CARRIED - 1)
	for i in range(Armoury.CARRIED - 1, -1, -1):
		var held := i == _player.weapon_index
		var box := IN_HAND if held else SLOT
		x -= box.x
		_draw_slot(i, Rect2(Vector2(x, size.y - METER - 10 - box.y), box), held, colour)
		if i == _player.disputed:
			_draw_tag(Vector2(x, size.y - METER - 50 - box.y), box.x, "DISPUTED: HALF DAMAGE", Look.RED)
		elif held and _player.hands_full:
			_draw_tag(Vector2(x, size.y - METER - 50 - box.y), box.x, "SHOOT TO THROW", Look.TAPE)
		x -= GAP
	var meter := _draw_rounds if _player.weapon().has_magazine() else _draw_heat
	meter.call(Vector2(size.x - wide, size.y - METER), wide)
	var left := size.x - wide
	for i in _player.skills.size():
		_draw_skill(i, Vector2(left - 62 - (SKILL * 2 + 18) * (_player.skills.size() - 1 - i), size.y - 92), colour)
	var recovery := _player.boosts.lowered(float(Db.table("player")["dodge"]["recovery"]), "dodge_recovery")
	_draw_dodge(Rect2(left - 62 - (SKILL * 2 + 18) * 2 - SKILL, size.y - 20, (SKILL * 2 + 18) * 2 + SKILL * 2, 14), 1.0 - clampf(_player.dodge_wait / recovery, 0.0, 1.0))


func _draw_tag(at: Vector2, wide: float, text: String, colour: Color) -> void:
	draw_style_box(Look.slab(colour, 0.12, Look.INK, 4), Rect2(at, Vector2(wide, 34)))
	Look.write(self, text, at + Vector2(6, 3), Look.fit(text, Look.SLANT, 24, wide - 22), Look.INK if colour == Look.TAPE else Look.PAPER, Look.SLANT, wide - 12, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_slot(i: int, box: Rect2, held: bool, colour: Color) -> void:
	if i >= _player.weapons.size() or _player.weapons[i] == null:
		draw_style_box(Look.slab(Color(Look.INK, 0.45), 0.1, Color(Look.PAPER, 0.22), 3), box)
		Look.write(self, "EMPTY", box.position + Vector2(0, box.size.y * 0.5 - 15), 22, Color(Look.PAPER, 0.35), Look.SLANT, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var weapon := _player.weapons[i]
	draw_style_box(Look.slab(Look.INK, 0.1), Rect2(box.position + Vector2(5, 6), box.size))
	draw_style_box(Look.slab(Look.PAPER if held else Color(Look.INK, 0.9), 0.1, colour if held else Color(Look.PAPER, 0.35), 5 if held else 3), box)
	if held:
		var title: String = weapon.stats["name"]
		GunCard.picture(self, weapon.id, Rect2(box.position + Vector2(24, 8), Vector2(box.size.x - 48, 58)), Look.INK)
		Look.write(self, title, box.position + Vector2(8, 66), Look.fit(title, Look.SLANT, 28, box.size.x - 36), Look.INK, Look.SLANT, box.size.x - 16, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		GunCard.picture(self, weapon.id, Rect2(box.position + Vector2(13, 20), Vector2(box.size.x - 26, 34)), Look.PAPER)
		# How full it is, so nobody swaps to an empty gun.
		var full := weapon.rounds / float(weapon.magazine()) if weapon.has_magazine() else 1.0 - weapon.heat / weapon.heat_capacity()
		draw_rect(Rect2(box.position + Vector2(14, box.size.y - 15), Vector2(box.size.x - 28, 5)), Color(1, 1, 1, 0.16))
		draw_rect(Rect2(box.position + Vector2(14, box.size.y - 15), Vector2((box.size.x - 28) * full, 5)), Look.RED if full < 0.25 else Look.PAPER)
	if not _player.by_stick:
		Look.key_cap(self, str(i + 1), box.position + Vector2(14, 6), 32 if held else 28)


func _draw_skill(i: int, middle: Vector2, colour: Color) -> void:
	var skill := _player.skills[i]
	var waiting := skill.wait > 0.0
	var running := skill.share_left()
	var r := SKILL + 9.0 * _ready_flash[i]
	draw_circle(middle + Vector2(4, 5), r + 5, Color(Look.INK, 0.5), true, -1, true)
	draw_circle(middle, r + 5, Look.INK, true, -1, true)
	draw_circle(middle, r, colour.darkened(0.62) if waiting else colour.lerp(Color.WHITE, _ready_flash[i] * 0.6), true, -1, true)
	SkillIcon.draw(self, skill.row, middle, SKILL * 0.56, Color(Look.PAPER, 0.35) if waiting else Look.INK)
	if waiting:
		# The colour comes back from the bottom up, like paint in a tin.
		Look.pie(self, middle, r, clampf(skill.wait / float(skill.row["wait"]), 0.0, 1.0), Color(Look.INK, 0.55))
		if running <= 0.0:
			Look.write(self, str(ceili(skill.wait)), middle - Vector2(SKILL, 31), 48, Look.PAPER, Look.SLANT, SKILL * 2, HORIZONTAL_ALIGNMENT_CENTER, 10)
	if running > 0.0:
		draw_arc(middle, r - 2, -PI * 0.5, -PI * 0.5 + TAU * running, 40, Look.TAPE, 9.0, true)
	var key: String = STICK_KEYS[i] if _player.by_stick else Player.SKILL_KEYS[i]
	Look.key_cap(self, key, middle + Vector2(0, -SKILL - 4), 34)
	var title: String = skill.row["name"]
	Look.write(self, title, middle + Vector2(-SKILL - 7, SKILL - 2), Look.fit(title, Look.SLANT, 24, SKILL * 2 + 14), Look.PAPER, Look.SLANT, SKILL * 2 + 14, HORIZONTAL_ALIGNMENT_CENTER, 7)


func _draw_dodge(box: Rect2, full: float) -> void:
	draw_style_box(Look.slab(Look.INK, 0.25), box.grow(3))
	draw_style_box(Look.slab(Look.PAPER if full >= 1.0 else Look.MUTED, 0.25), Rect2(box.position, Vector2(maxf(3.0, box.size.x * full), box.size.y)))
	Look.write(self, "DODGE", box.position - Vector2(0, 2), 17, Look.INK if full >= 0.6 else Look.PAPER, Look.SLANT, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_heat(at: Vector2, wide: float) -> void:
	var weapon := _player.weapon()
	var share := weapon.heat / weapon.heat_capacity()
	var jammed := weapon.locked_for > 0.0
	draw_style_box(Look.slab(Look.INK, 0.25), Rect2(at, Vector2(wide, 38)))
	Look.write(self, "HEAT", at + Vector2(16, 3), 26, Look.MUTED, Look.SLANT)
	var start := at.x + 78
	var step := (wide - 88.0) / HEAT_BLOCKS
	for i in HEAT_BLOCKS:
		var on := share * HEAT_BLOCKS > i
		var colour := Look.TAPE.lerp(Look.RED, pow(i / float(HEAT_BLOCKS - 1), 1.5)) if on else Color(1, 1, 1, 0.12)
		draw_style_box(Look.slab(Look.RED if jammed and on else colour, 0.25), Rect2(Vector2(start + i * step, at.y + 7), Vector2(step - 4, 24)))
	if jammed:
		_stamp("JAMMED", Rect2(at + Vector2(wide * 0.5 - 90, -2), Vector2(180, 42)))


## How much is left in the gun. While loading, the bar fills up again.
func _draw_rounds(at: Vector2, wide: float) -> void:
	var weapon := _player.weapon()
	var full := weapon.magazine()
	var loading := weapon.is_reloading()
	var low := weapon.rounds <= ceili(full * 0.25)
	draw_style_box(Look.slab(Look.INK, 0.25), Rect2(at, Vector2(wide, 38)))
	var start := at + Vector2(132, 7)
	var bar := wide - 142.0
	var share := weapon.reload_share() if loading and not weapon.loads_each() else weapon.rounds / float(full)
	var colour := Look.PAPER if loading else (Look.RED if low else Look.TAPE)
	if full <= 34:
		var step := bar / full
		for i in full:
			draw_style_box(Look.slab(colour if share * full > i else Color(1, 1, 1, 0.12), 0.25), Rect2(start + Vector2(i * step, 0), Vector2(maxf(2.0, step - 3), 24)))
	else:
		draw_style_box(Look.slab(Color(1, 1, 1, 0.12), 0.25), Rect2(start, Vector2(bar - 3, 24)))
		if share > 0.02:
			draw_style_box(Look.slab(colour, 0.25), Rect2(start, Vector2((bar - 3) * share, 24)))
	var number := Look.write(self, str(weapon.rounds), at + Vector2(14, -8), 48, Look.RED if low else Look.PAPER, Look.SLANT, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)
	Look.write(self, "/%d" % full, at + Vector2(20 + number, 8), 26, Look.MUTED, Look.SLANT)
	if loading:
		_stamp("RELOADING", Rect2(at + Vector2(wide * 0.5 - 40, 1), Vector2(200, 36)))
	elif weapon.rounds == 0 or (low and int(_clock * 3.0) % 2 == 0):
		_stamp("X  RELOAD" if _player.by_stick else "C  RELOAD", Rect2(at + Vector2(wide * 0.5 - 40, 1), Vector2(200, 36)))


func _stamp(text: String, box: Rect2) -> void:
	draw_style_box(Look.slab(Look.TAPE if int(_clock * 8.0) % 2 == 0 or text == "RELOADING" else Look.PAPER, 0.25), box)
	Look.write(self, text, box.position + Vector2(0, box.size.y * 0.5 - 18), 31, Look.INK, Look.LOUD, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
