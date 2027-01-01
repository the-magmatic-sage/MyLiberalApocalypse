class_name BossBar
extends Control
## A boss's name card and health bar. Plain on purpose: the UI redesign will restyle it.

const WIDTH := 760.0

var _name := Hud._label(44)
var _line := Hud._label(26)
var _bar := Hud._bar(Color(0.92, 0.28, 0.3))
var _phases := 1


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	Hud._place(self, _name, Vector2(0.5, 1), Rect2(-500, -196, 1000, 54))
	Hud._place(self, _line, Vector2(0.5, 1), Rect2(-500, -142, 1000, 34))
	Hud._place(self, _bar, Vector2(0.5, 1), Rect2(-WIDTH / 2, -98, WIDTH, 30))
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.draw.connect(_draw_marks)
	visible = false


func open(boss_name: String, line: String, phases: int) -> void:
	_name.text = boss_name
	_line.text = line
	_phases = phases
	_bar.value = 1.0
	visible = true


func set_share(share: float) -> void:
	_bar.value = share


func close() -> void:
	visible = false


func _draw_marks() -> void:
	for i in range(1, _phases):
		_bar.draw_rect(Rect2(_bar.size.x * i / _phases - 2, 0, 4, _bar.size.y), Color.WHITE)
