class_name JobPanel
extends Control
## Top right: the current job on a torn ticket, and the people saved so far.

const WIDE := 430.0

var _title := ""
var _count := ""
var _share := 0.0
var _step := ""
var _saved := 0
var _seen := ""


func refresh(mission: Mission, saved: int) -> void:
	# A mission may write its own line. Otherwise it is the objective and its count.
	if mission.has_method("status"):
		_title = str(mission.call("status"))
		_count = ""
	else:
		_title = mission.objective()["text"]
		_count = "%d / %d" % [int(mission.progress), int(mission.goal())]
	_share = clampf(mission.progress / maxf(mission.goal(), 0.01), 0.0, 1.0)
	_step = "JOB %d OF %d" % [mission.index + 1, (mission.row["objectives"] as Array).size()]
	_saved = saved
	var now := "%s%s%s%.2f%d" % [_title, _count, _step, _share, _saved]
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	Look.paper(self, Rect2(6, 8, WIDE, 146), Color(Look.INK, 0.55))
	Look.paper(self, Rect2(0, 0, WIDE, 146))
	draw_style_box(Look.slab(Look.RED), Rect2(0, 0, WIDE, 34))
	Look.write(self, _step, Vector2(20, 1), 26, Color.WHITE, Look.SLANT)
	Look.write(self, _count, Vector2(0, 1), 26, Color.WHITE, Look.SLANT, WIDE - 20, HORIZONTAL_ALIGNMENT_RIGHT)
	Look.write(self, _title, Vector2(20, 42), Look.fit(_title, Look.LOUD, 42, WIDE - 40), Look.INK, Look.LOUD)
	draw_rect(Rect2(20, 96, WIDE - 40, 22), Look.PAPER_DARK)
	draw_rect(Rect2(20, 96, (WIDE - 40) * _share, 22), Look.INK)
	draw_rect(Rect2(20, 96, WIDE - 40, 22), Look.INK, false, 3.0)
	draw_style_box(Look.slab(Color(Look.INK, 0.9), 0.25), Rect2(WIDE - 206, 164, 206, 40))
	var at := Vector2(WIDE - 182, 184)
	draw_circle(at + Vector2(0, -8), 7.0, CitizenMarkers.GREEN, true, -1, true)
	draw_circle(at + Vector2(0, 9), 9.0, CitizenMarkers.GREEN, true, -1, true)
	Look.write(self, "SAVED", at + Vector2(20, -17), 26, Look.PAPER, Look.SLANT)
	Look.write(self, str(_saved), Vector2(0, 161), 36, CitizenMarkers.GREEN, Look.SLANT, WIDE - 18, HORIZONTAL_ALIGNMENT_RIGHT)
