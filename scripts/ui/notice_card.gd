class_name NoticeCard
extends Control
## A small card above the guns with a word from the game itself. It goes away by itself.

const TIME := 5.0

var _title := ""
var _why := ""
var _age := TIME


func tell(title: String, why: String) -> void:
	_title = title
	_why = why
	_age = 0.0


func clear() -> void:
	_age = TIME
	modulate.a = 0.0


func _process(delta: float) -> void:
	if _age >= TIME:
		return
	_age += delta
	modulate.a = minf(_age / 0.2, clampf((TIME - _age) / 0.4, 0.0, 1.0))
	queue_redraw()


func _draw() -> void:
	draw_style_box(Look.slab(Look.INK, 0.08, Look.TAPE, 4), Rect2(Vector2.ZERO, size))
	Look.write(self, _title, Vector2(0, 4), 40, Look.TAPE, Look.LOUD, size.x, HORIZONTAL_ALIGNMENT_CENTER)
	Look.write(self, _why, Vector2(0, 50), 27, Look.PAPER, Look.PLAIN, size.x, HORIZONTAL_ALIGNMENT_CENTER)
