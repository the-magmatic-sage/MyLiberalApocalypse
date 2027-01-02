class_name BossBar
extends Control
## A boss's name card and health, under the Current Thing: one block per phase, a trail behind every hit,
## and a line that says when it can be hurt.

const WIDTH := 780.0
const TALL := 30.0
const TOP := 128.0
## Everything else on the screen keeps out of this much while a boss is here.
const BOTTOM := 264.0

var _name := ""
var _line := ""
var _share := 1.0
var _ghost := 1.0
var _phases := 1
var _age := 0.0
var _jolt := 0.0
var _hint := ""
var _open := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	offset_top = TOP
	offset_bottom = BOTTOM
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func open(boss_name: String, line: String, phases: int) -> void:
	_name = boss_name.to_upper()
	_line = line
	_phases = phases
	_share = 1.0
	_ghost = 1.0
	_age = 0.0
	visible = true
	queue_redraw()


func set_share(share: float) -> void:
	if share < _share:
		_jolt = 1.0
	_share = share


func close() -> void:
	visible = false


func refresh(boss: Boss, delta: float) -> void:
	if not visible or boss == null:
		return
	_age += delta
	_jolt = maxf(0.0, _jolt - delta * 7.0)
	_ghost = maxf(_share, move_toward(_ghost, _share, delta * 0.22))
	_hint = boss.hint()
	_open = _hint == _hint.to_upper()
	queue_redraw()


func _draw() -> void:
	var left := (size.x - WIDTH) * 0.5
	# The name card slides in, and the bar fills up behind it.
	var come := ease(minf(1.0, _age / 0.45), 0.25)
	var tall := Look.fit(_name, Look.LOUD, 50, WIDTH - 120)
	var long := Look.LOUD.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x + 64
	var card := Rect2((size.x - long) * 0.5 - 300.0 * (1.0 - come), 0, long, 58)
	draw_style_box(Look.slab(Color(Look.INK, 0.5), 30), Rect2(card.position + Vector2(0, 7), card.size))
	draw_style_box(Look.slab(Look.RED, 30, Look.PAPER, 4), card)
	Look.write(self, _name, card.position + Vector2(0, 29 - Look.LOUD.get_height(tall) * 0.5), tall, Color.WHITE, Look.LOUD, long, HORIZONTAL_ALIGNMENT_CENTER)
	var fill := clampf((_age - 0.3) / 0.7, 0.0, 1.0)
	var step := WIDTH / _phases
	draw_style_box(Look.slab(Look.INK, 30, Look.PAPER, 4), Rect2(left - 11, 64, WIDTH + 16, TALL + 16))
	for i in _phases:
		var box := Rect2(left + i * step, 72, step - 6, TALL)
		draw_style_box(Look.slab(Color(1, 1, 1, 0.12)), box)
		for part: Array in [[_ghost, Look.PAPER], [_share, (Look.TAPE if _open else Look.RED).lerp(Color.WHITE, _jolt * 0.5)]]:
			var share := clampf(minf(float(part[0]), fill) * _phases - i, 0.0, 1.0)
			if share > 0.0:
				draw_style_box(Look.slab(part[1]), Rect2(box.position, Vector2(maxf(3.0, box.size.x * share), TALL)))
	var words := _line if _age < 3.5 else _hint
	if words == "":
		return
	var lit := _open and _age >= 3.5
	var wide := Look.SLANT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 36
	draw_style_box(Look.slab(Look.TAPE if lit else Color(Look.INK, 0.85)), Rect2((size.x - wide) * 0.5, 116, wide, 38))
	Look.write(self, words, Vector2((size.x - wide) * 0.5, 114), 30, Look.INK if lit else Look.PAPER, Look.SLANT, wide, HORIZONTAL_ALIGNMENT_CENTER)
