class_name LifePanel
extends Control
## Top left: the hero's round badge, with the Brain Cells filling a ring around it and the level on the rim,
## the life beside it, and the Gains for a while after one is picked.

const WIDE := 430.0  # The life bar of a hero with 100 life. More life is a longer bar
const LONGEST := 600.0
const LEFT := 164.0
const TALL := 38.0
const BADGE := Vector2(76, 78)
const PHOTO := 56.0
const RING := 68.0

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
	Look.write(self, (_hero["name"] as String).to_upper(), Vector2(LEFT + 4, 14), 34, Look.PAPER, Look.SLANT, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)
	_draw_life()
	# The badge shakes and turns red for a moment when it hurts.
	var middle := BADGE + Vector2(randf_range(-4, 4), randf_range(-4, 4)) * _jolt * Settings.shake
	draw_circle(middle, RING + 9, Look.INK, true, -1, true)
	draw_arc(middle, RING, 0, TAU, 64, Color(1, 1, 1, 0.14), 11.0, true)
	if _cells > 0.01:
		draw_arc(middle, RING, -PI * 0.5, -PI * 0.5 + TAU * minf(_cells, 1.0), 64, Look.CELL.lerp(Color.WHITE, _bump), 11.0, true)
	Look.face(self, _hero_id, colour.lerp(Look.RED, maxf(_jolt, 0.8 if _life <= _most * 0.3 else 0.0)), middle, PHOTO)
	var seal := BADGE + Vector2(50, 54)
	var size_now := 29.0 * (1.0 + 0.5 * _bump)
	Look.burst(self, seal, size_now + 6.0, Look.INK, 10)
	Look.burst(self, seal, size_now, Look.TAPE, 10)
	Look.write(self, str(_level), seal - Vector2(40, 22), 35, Look.INK, Look.SLANT, 80, HORIZONTAL_ALIGNMENT_CENTER)
	var shown := Hud.lingering(_gains_age)
	if shown > 0.0:
		_draw_gains(colour, shown)


func _draw_life() -> void:
	var box := Rect2(LEFT, 58, minf(LONGEST, WIDE * _most / 100.0), TALL)
	draw_style_box(Look.slab(Look.INK, 30), box.grow(6))
	Look.gauge(self, box, _ghost / _most, Look.PAPER)
	Look.gauge(self, box, _life / _most, Look.RED if _life <= _most * 0.3 else Look.LIFE, Color.TRANSPARENT)
	# A light along the top, so the bar looks round.
	if _life > _most * 0.15:
		draw_style_box(Look.slab(Color(1, 1, 1, 0.3)), Rect2(box.position + Vector2(16, 6), Vector2(box.size.x * _life / _most - 32, 7)))
	Look.write(self, str(ceili(_life)), box.position + Vector2(18, -3), 38, Look.PAPER, Look.SLANT, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)


func _draw_gains(colour: Color, shown: float) -> void:
	var y := 172.0
	var at := 6.0 - 340.0 * (1.0 - ease(shown, 0.4))  # Slides in from the side
	for id: String in _gains:
		var title: String = Db.table("boosts")["boosts"][id]["name"]
		draw_style_box(Look.slab(Color(Look.INK, 0.85)), Rect2(at, y, 272, 34))
		Look.write(self, title, Vector2(at + 14, y + 1), 24, Look.PAPER)
		for i in int(Db.table("boosts")["rules"]["max_level"]):
			var on: bool = i < int(_gains[id])
			draw_style_box(Look.slab(colour if on else Color(1, 1, 1, 0.18)), Rect2(at + 192 + i * 17, y + 11, 12, 12))
		y += 37.0
