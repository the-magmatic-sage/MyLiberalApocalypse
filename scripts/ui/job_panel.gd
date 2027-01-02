class_name JobPanel
extends Control
## Top right: the current job on a paper ticket. The people saved show up under it while there is somebody to save.

const WIDE := 430.0
const TALL := 138.0
const SHORT := 104.0  # A job with nothing to count

var _title := ""
var _share := 0.0
var _done := 0
var _goal := 1
var _counts := false
var _step := ""
var _saved := 0
var _saved_age := Hud.LINGER
var _new_age := Hud.LINGER
var _index := -1
var _seen := ""


func refresh(mission: Mission, saved: int, citizens_near: bool, delta: float) -> void:
	_title = mission.job().to_upper()
	# The seconds of a scan only count once it runs.
	_goal = int(mission.goal()) if mission.objective()["kind"] != "scan" or mission.scanning else 1
	_done = int(mission.progress)
	# A few parts are shown as boxes to tick. Seconds and kills are a bar.
	_counts = _goal > 1 and _goal <= 8
	_share = clampf(mission.progress / maxf(mission.goal(), 0.01), 0.0, 1.0)
	_step = "JOB %d OF %d" % [mission.index + 1, (mission.row["objectives"] as Array).size()]
	_new_age = 0.0 if mission.index != _index else _new_age + delta
	_index = mission.index
	_saved_age = 0.0 if citizens_near or saved != _saved else _saved_age + delta
	_saved = saved
	var now := "%s%s%.2f%d%d %.2f %.2f" % [_title, _step, _share, _done, _saved, Hud.lingering(_saved_age), minf(_new_age, 0.6)]
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	# A new job is slapped on the wall.
	var come := ease(minf(1.0, _new_age / 0.35), 0.3)
	var tall := TALL if _goal > 1 else SHORT
	draw_set_transform(Vector2(WIDE * 0.5, tall * 0.5) * (1.0 - come) * -0.3, 0.05 * (1.0 - come), Vector2.ONE * lerpf(1.3, 1.0, come))
	Look.paper(self, Rect2(0, 7, WIDE, tall), Color(Look.INK, 0.5))
	Look.paper(self, Rect2(0, 0, WIDE, tall))
	Look.cap(self, Rect2(0, 0, WIDE, 36), Look.RED)
	Look.write(self, _step, Vector2(22, 2), 26, Color.WHITE, Look.SLANT)
	Look.write(self, _title, Vector2(22, 42), Look.fit(_title, Look.LOUD, 38, WIDE - 44), Look.INK, Look.LOUD)
	if _counts:
		for i in _goal:
			var at := Vector2(38 + i * 46, 105)
			draw_circle(at, 17, Look.INK, true, -1, true)
			draw_circle(at, 13, Look.RED if i < _done else Look.PAPER_DARK, true, -1, true)
			if i < _done:
				draw_polyline(PackedVector2Array([at + Vector2(-7, 0), at + Vector2(-2, 6), at + Vector2(8, -6)]), Color.WHITE, 5.0, true)
	elif _goal > 1:
		draw_style_box(Look.slab(Look.INK, 30), Rect2(20, 92, WIDE - 40, 26))
		Look.gauge(self, Rect2(24, 96, WIDE - 48, 18), _share, Look.RED, Look.PAPER_DARK)
	draw_set_transform(Vector2.ZERO)
	var shown := Hud.lingering(_saved_age)
	if shown <= 0.0:
		return
	var left := 30.0 + 200.0 * (1.0 - shown)
	draw_style_box(Look.slab(Color(Look.INK, 0.9)), Rect2(left, 156, 174, 42))
	var at := Vector2(left + 24, 177)
	draw_circle(at + Vector2(0, -8), 7.0, CitizenMarkers.GREEN, true, -1, true)
	draw_circle(at + Vector2(0, 9), 9.0, CitizenMarkers.GREEN, true, -1, true)
	Look.write(self, "SAVED", at + Vector2(20, -17), 26, Look.PAPER, Look.SLANT)
	Look.write(self, str(_saved), Vector2(left, 155), 36, CitizenMarkers.GREEN, Look.SLANT, 156, HORIZONTAL_ALIGNMENT_RIGHT)
