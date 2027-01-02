class_name LifePanel
extends Control
## Top left: the hero's badge with their level, life, Brain Cells, and the Gains for a while after one is picked.

const BLOCK_LIFE := 10.0
const WIDE := 430.0
const LEFT := 158.0
const PHOTO := Rect2(6, 6, 116, 116)

var _life := 0.0
var _most := 1.0
## Trails behind the real life, so a hit shows how much it took.
var _ghost := 0.0
var _cells := 0.0
var _level := 1
var _hero: Dictionary = {}
var _hero_id := ""
var _gains: Dictionary = {}
var _bump := 0.0
var _seen := ""
var _gains_age := Hud.LINGER
var _gains_count := 0
var _jolt := 0.0


func refresh(player: Player, levels: Levels, delta: float, choosing := false) -> void:
	_jolt = 1.0 if player.health < _life - 0.5 else maxf(0.0, _jolt - delta * 5.0)
	_life = player.health
	_most = player.max_health()
	_hero = player.character
	_hero_id = player.hero
	_ghost = maxf(_life, move_toward(_ghost, _life, delta * 45.0))
	_cells = levels.cells / float(levels.needed())
	_bump = 1.0 if levels.level > _level else maxf(0.0, _bump - delta * 2.5)
	_level = levels.level
	_gains = levels.owned
	var picked := 0
	for id: String in _gains:
		picked += int(_gains[id])
	_gains_age = 0.0 if choosing or picked > _gains_count else _gains_age + delta
	_gains_count = picked
	var now := "%.1f %.1f %.1f %.2f %d %.2f %s %s %.2f %.1f" % [_life, _most, _ghost, _cells, _level, _bump, _gains, _hero["name"], Hud.lingering(_gains_age), _jolt]
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	if _hero.is_empty():
		return
	var colour := Color(_hero["colour"] as String)
	Look.write(self, (_hero["name"] as String).to_upper(), Vector2(LEFT, 2), 32, Look.PAPER, Look.SLANT, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)
	_draw_life()
	draw_style_box(Look.slab(Look.INK, 0.25), Rect2(LEFT - 12, 92, WIDE + 14, 24))
	if _cells > 0.0:
		draw_style_box(Look.slab(Look.CELL, 0.25), Rect2(LEFT - 7, 96, (WIDE + 4) * _cells, 16))
	Look.write(self, "BRAIN CELLS", Vector2(LEFT + 2, 91), 19, Look.PAPER, Look.SLANT, -1, HORIZONTAL_ALIGNMENT_LEFT, 5)
	# The badge photo turns red for a moment when it hurts.
	draw_set_transform(Vector2(randf_range(-4, 4), randf_range(-4, 4)) * _jolt * Settings.shake, -0.03)
	Look.face(self, _hero_id, colour.lerp(Look.RED, maxf(_jolt, 0.8 if _life <= _most * 0.3 else 0.0)), PHOTO)
	draw_set_transform(Vector2.ZERO)
	var middle := Vector2(120, 116)
	var size_now := 29.0 * (1.0 + 0.5 * _bump)
	Look.burst(self, middle, size_now + 6.0, Look.INK, 12)
	Look.burst(self, middle, size_now, Look.TAPE, 12)
	Look.write(self, str(_level), middle - Vector2(40, 22), 35, Look.INK, Look.SLANT, 80, HORIZONTAL_ALIGNMENT_CENTER)
	var shown := Hud.lingering(_gains_age)
	if shown > 0.0:
		_draw_gains(colour, shown)


func _draw_life() -> void:
	var blocks := ceili(_most / BLOCK_LIFE)
	var step := WIDE / maxf(blocks, 10)
	draw_style_box(Look.slab(Look.INK, 0.25), Rect2(LEFT - 8, 42, step * blocks + 10, 42))
	var colour := Look.RED if _life <= _most * 0.3 else Look.LIFE
	for i in blocks:
		var x := LEFT + i * step
		var wide := step - 4.0
		draw_style_box(Look.slab(Color(1, 1, 1, 0.13), 0.25), Rect2(x, 47, wide, 32))
		for part: Array in [[_ghost, Look.PAPER], [_life, colour]]:
			var share := clampf(float(part[0]) / BLOCK_LIFE - i, 0.0, 1.0)
			if share > 0.0:
				draw_style_box(Look.slab(part[1], 0.25), Rect2(x, 47, maxf(3.0, wide * share), 32))
	Look.write(self, str(ceili(_life)), Vector2(LEFT + 8, 41), 34, Look.PAPER, Look.SLANT, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)


func _draw_gains(colour: Color, shown: float) -> void:
	var y := 142.0
	var at := 6.0 - 340.0 * (1.0 - ease(shown, 0.4))  # Slides in from the side
	for id: String in _gains:
		var title: String = Db.table("boosts")["boosts"][id]["name"]
		draw_style_box(Look.slab(Color(Look.INK, 0.85), 0.25), Rect2(at, y, 262, 32))
		Look.write(self, title, Vector2(at + 14, y + 1), 24, Look.PAPER)
		for i in int(Db.table("boosts")["rules"]["max_level"]):
			var on: bool = i < int(_gains[id])
			draw_style_box(Look.slab(colour if on else Color(1, 1, 1, 0.18), 0.25), Rect2(at + 190 + i * 16, y + 8, 11, 16))
		y += 37.0
