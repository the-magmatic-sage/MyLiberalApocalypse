class_name BossBar
extends Control
## A boss's name card and health bar, under the Current Thing. The bottom of the screen belongs to the guns and the kill count.

const WIDTH := 760.0

var _name := ""
var _line := ""
var _share := 1.0
var _phases := 1


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	offset_top = 146
	offset_bottom = 290
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func open(boss_name: String, line: String, phases: int) -> void:
	_name = boss_name
	_line = line
	_phases = phases
	_share = 1.0
	visible = true
	queue_redraw()


func set_share(share: float) -> void:
	_share = share
	queue_redraw()


func close() -> void:
	visible = false


func _draw() -> void:
	var left := (size.x - WIDTH) * 0.5
	Look.write(self, _name.to_upper(), Vector2(left, 0), 52, Look.PAPER, Look.LOUD, WIDTH, HORIZONTAL_ALIGNMENT_CENTER, 10)
	var bar := Rect2(left, 62, WIDTH, 30)
	draw_style_box(Look.slab(Look.INK, 0.2, Look.PAPER, 4), bar.grow(6))
	if _share > 0.0:
		draw_style_box(Look.slab(Look.RED, 0.2), Rect2(bar.position, Vector2(WIDTH * _share, bar.size.y)))
	for i in range(1, _phases):
		draw_rect(Rect2(left + WIDTH * i / _phases - 2, 62, 4, 30), Look.PAPER)
	Look.write(self, _line, Vector2(left, 100), 28, Look.TAPE, Look.SLANT, WIDTH, HORIZONTAL_ALIGNMENT_CENTER, 8)
