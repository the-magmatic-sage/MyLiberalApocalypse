class_name KillPanel
extends Control
## Bottom left: how many zombies have been popped, a sticker at every round number, and the streak:
## kills that follow each other within a moment, with a tape that runs out.

const STICKERS: Dictionary[int, String] = {
	25: "WARMING UP", 50: "HALF A HUNDRED", 100: "CROWD CONTROL", 200: "PUBLIC SERVICE",
	300: "OVERACHIEVER", 500: "TOWN HALL CLOSED", 750: "STILL GOING", 1000: "EMPLOYEE OF THE MONTH"}
const STICKER_TIME := 2.6
## Seconds to the next kill before a streak ends, and the kills before it is worth showing.
const STREAK_TIME := 2.2
const STREAK_FROM := 5

var _kills := 0
var _bump := 0.0
var _sticker := ""
var _left := 0.0
var _streak := 0
var _streak_left := 0.0


func refresh(kills: int, delta: float) -> void:
	if kills == _kills and _bump <= 0.0 and _left <= 0.0 and _streak_left <= 0.0:
		return
	if kills < _kills or kills > _kills + 40:
		# A new run or a checkpoint, not a feat.
		_left = 0.0
		_streak_left = 0.0
		_kills = kills
		queue_redraw()
	_streak_left = maxf(0.0, _streak_left - delta)
	if _streak_left <= 0.0:
		_streak = 0
	if kills > _kills:
		_streak += kills - _kills
		_streak_left = STREAK_TIME
	for mark in STICKERS:
		if _kills < mark and kills >= mark:
			_sticker = STICKERS[mark]
			_left = STICKER_TIME
	_bump = 1.0 if kills > _kills else maxf(0.0, _bump - delta * 7.0)
	_left = maxf(0.0, _left - delta)
	_kills = kills
	queue_redraw()


func _draw() -> void:
	var digits := str(_kills)
	var big := 100 + int(14 * _bump)
	var wide := Look.SLANT.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	Look.write(self, digits, Vector2(0, size.y - 110 - 7 * _bump), big, Look.PAPER.lerp(Look.TAPE, _bump), Look.SLANT, -1, HORIZONTAL_ALIGNMENT_LEFT, 18)
	draw_style_box(Look.slab(Look.RED, 0.25), Rect2(wide + 22, size.y - 52, 122, 36))
	Look.write(self, "POPPED", Vector2(wide + 22, size.y - 52), 29, Color.WHITE, Look.SLANT, 122, HORIZONTAL_ALIGNMENT_CENTER)
	if _streak >= STREAK_FROM:
		_draw_streak(Vector2(wide + 166, size.y - 62))
	if _left <= 0.0:
		return
	var age := STICKER_TIME - _left
	var grown := lerpf(1.8, 1.0, ease(minf(1.0, age / 0.15), 0.4))
	draw_set_transform(Vector2(150, size.y - 212), -0.06, Vector2.ONE * grown)
	var text_wide := Look.LOUD.get_string_size(_sticker, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
	var fade := minf(1.0, _left / 0.3)
	draw_style_box(Look.slab(Look.TAPE, 0.2), Rect2(-130, -32, text_wide + 48, 62)) if fade >= 1.0 else draw_rect(Rect2(-130, -32, text_wide + 48, 62), Color(Look.TAPE, fade))
	Look.write(self, _sticker, Vector2(-106, -28), 44, Color(Look.INK, fade), Look.LOUD)
	draw_set_transform(Vector2.ZERO)


func _draw_streak(at: Vector2) -> void:
	var hot := clampf(_streak / 40.0, 0.0, 1.0)
	var text := "x%d" % _streak
	var tall := roundi(44 + 16 * hot + 8 * _bump)
	var wide := Look.SLANT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x + 34
	draw_style_box(Look.slab(Look.INK, 0.2), Rect2(at + Vector2(4, 5), Vector2(wide, 48)))
	draw_style_box(Look.slab(Look.TAPE.lerp(Look.RED, hot), 0.2), Rect2(at, Vector2(wide, 48)))
	Look.write(self, text, at + Vector2(0, 24 - Look.SLANT.get_height(tall) * 0.5), tall, Look.INK if hot < 0.6 else Color.WHITE, Look.SLANT, wide, HORIZONTAL_ALIGNMENT_CENTER)
	draw_style_box(Look.slab(Look.INK, 0.2), Rect2(at + Vector2(-2, 52), Vector2(wide, 9)))
	draw_style_box(Look.slab(Look.PAPER, 0.2), Rect2(at + Vector2(0, 54), Vector2(maxf(3.0, (wide - 4) * _streak_left / STREAK_TIME), 5)))
