class_name LifePanel
extends Control
## Top left: level sticker, life blocks, Brain Cells and the Gains picked so far.

const BLOCK_LIFE := 10.0
const WIDE := 430.0
const LEFT := 142.0

var _life := 0.0
var _most := 1.0
## Trails behind the real life, so a hit shows how much it took.
var _ghost := 0.0
var _cells := 0.0
var _level := 1
var _hero: Dictionary = {}
var _gains: Dictionary = {}
var _bump := 0.0
var _seen := ""


func refresh(player: Player, levels: Levels, delta: float) -> void:
	_life = player.health
	_most = player.max_health()
	_hero = player.character
	_ghost = maxf(_life, move_toward(_ghost, _life, delta * 45.0))
	_cells = levels.cells / float(levels.needed())
	_bump = 1.0 if levels.level > _level else maxf(0.0, _bump - delta * 2.5)
	_level = levels.level
	_gains = levels.owned
	var now := "%.1f %.1f %.1f %.2f %d %.2f %s %s" % [_life, _most, _ghost, _cells, _level, _bump, _gains, _hero["name"]]
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	if _hero.is_empty():
		return
	var colour := Color(_hero["colour"] as String)
	Look.write(self, (_hero["name"] as String).to_upper(), Vector2(LEFT, 0), 34, Look.PAPER, Look.SLANT, -1, HORIZONTAL_ALIGNMENT_LEFT, 10)
	_draw_life()
	draw_style_box(Look.slab(Look.INK, 0.25), Rect2(LEFT - 12, 88, WIDE + 14, 20))
	if _cells > 0.0:
		draw_style_box(Look.slab(Look.CELL, 0.25), Rect2(LEFT - 8, 92, (WIDE + 6) * _cells, 12))
	var size_now := 64.0 * (1.0 + 0.35 * _bump)
	Look.burst(self, Vector2(64, 62), size_now + 7.0, Look.INK)
	Look.burst(self, Vector2(64, 62), size_now, colour)
	Look.write(self, "LEVEL", Vector2(14, 20), 22, Look.INK, Look.SLANT, 100, HORIZONTAL_ALIGNMENT_CENTER)
	Look.write(self, str(_level), Vector2(14, 34), 62, Look.INK, Look.LOUD, 100, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_gains(colour)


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


func _draw_gains(colour: Color) -> void:
	var y := 124.0
	for id: String in _gains:
		var title: String = Db.table("boosts")["boosts"][id]["name"]
		draw_style_box(Look.slab(Color(Look.INK, 0.85), 0.25), Rect2(LEFT - 14, y, 262, 32))
		Look.write(self, title, Vector2(LEFT, y + 1), 24, Look.PAPER)
		for i in int(Db.table("boosts")["rules"]["max_level"]):
			var on: bool = i < int(_gains[id])
			draw_style_box(Look.slab(colour if on else Color(1, 1, 1, 0.18), 0.25), Rect2(LEFT + 176 + i * 16, y + 8, 11, 16))
		y += 37.0
