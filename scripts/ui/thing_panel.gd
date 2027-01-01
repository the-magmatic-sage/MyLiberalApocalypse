class_name ThingPanel
extends Control
## Top middle: the Current Thing, how to beat it, and a clock to the next one.
## A taped banner slams across the screen when a new one is announced.

const BANNER_TIME := 3.4
const WIDE := 620.0

var _cause: Dictionary = {}
var _next := 0.0
var _every := 1.0
var _seen := -1
var _left := 0.0
var _banner := Control.new()
var _words := Look.label(120, Look.TAPE, Look.LOUD, HORIZONTAL_ALIGNMENT_CENTER)
var _advice := Look.label(40, Look.PAPER, Look.SLANT, HORIZONTAL_ALIGNMENT_CENTER)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_every = float(Db.table("causes")["timing"]["interval"])
	_banner.mouse_filter = MOUSE_FILTER_IGNORE
	_banner.visible = false
	add_child(_banner)
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_left = -2000
	_banner.offset_right = 2000
	_banner.offset_top = 120
	_banner.offset_bottom = 290
	_banner.pivot_offset = Vector2(2000, 85)
	_banner.rotation_degrees = -1.6
	var back := Look.shade(Color(Look.INK, 0.94))
	back.mouse_filter = MOUSE_FILTER_IGNORE
	_banner.add_child(back)
	for anchor: float in [0.0, 1.0]:
		var tape := Tape.new()
		tape.anchor_right = 1.0
		tape.anchor_top = anchor
		tape.anchor_bottom = anchor
		tape.offset_top = -9
		tape.offset_bottom = 15
		_banner.add_child(tape)
	var alert := Look.label(28, Look.INK, Look.SLANT, HORIZONTAL_ALIGNMENT_CENTER)
	alert.text = "NEW CURRENT THING"
	alert.add_theme_stylebox_override("normal", Look.slab(Look.RED, 0.25))
	alert.add_theme_color_override("font_color", Color.WHITE)
	Look.place(_banner, alert, Vector2(0.5, 0), Rect2(-140, -28, 280, 40))
	Look.place(_banner, _words, Vector2(0.5, 0), Rect2(-950, 14, 1900, 104))
	Look.place(_banner, _advice, Vector2(0.5, 0), Rect2(-950, 112, 1900, 50))


func announce(cause: Dictionary) -> void:
	_words.text = cause["banner"]
	_words.add_theme_font_size_override("font_size", Look.fit(_words.text, Look.LOUD, 104, 1500))
	_advice.text = cause["opening"]
	_left = BANNER_TIME


func clear() -> void:
	_left = 0.0
	_cause = {}
	_banner.visible = false


func refresh(causes: CauseDirector, delta: float) -> void:
	_next = causes.next_in
	_left = maxf(0.0, _left - delta)
	_banner.visible = _left > 0.0
	if _banner.visible:
		var age := BANNER_TIME - _left
		_banner.scale = Vector2.ONE * lerpf(1.7, 1.0, ease(minf(1.0, age / 0.16), 0.4))
		_banner.modulate.a = minf(minf(1.0, age / 0.08), _left / 0.25)
	var now := ceili(_next * 4.0)
	if now != _seen or causes.current_id != _cause.get("id", ""):
		_seen = now
		_cause = {}
		if causes.current_id != "":
			_cause = CauseDirector.row(causes.current_id).duplicate()
			_cause["id"] = causes.current_id
		queue_redraw()


func _draw() -> void:
	var left := (size.x - WIDE) * 0.5
	draw_style_box(Look.slab(Color(Look.INK, 0.9), 0.25), Rect2(left + 30, 0, WIDE - 30, 78))
	var title: String = _cause.get("banner", "NOTHING YET. ENJOY IT.")
	var advice: String = _cause.get("opening", "The next cause is on its way.")
	var width := WIDE - 140.0
	Look.write(self, title, Vector2(left + 104, 2), Look.fit(title, Look.LOUD, 46, width), Look.TAPE if _cause else Look.MUTED, Look.LOUD)
	Look.write(self, advice, Vector2(left + 104, 44), Look.fit(advice, Look.PLAIN, 26, width), Look.PAPER)
	var middle := Vector2(left + 46, 42)
	var soon := _next <= 5.0
	draw_circle(middle, 48, Look.INK, true, -1, true)
	draw_circle(middle, 42, Look.RED if soon else Look.PAPER, true, -1, true)
	Look.pie(self, middle, 42, 1.0 - clampf(_next / _every, 0.0, 1.0), Color(Look.INK, 0.28))
	Look.write(self, str(ceili(_next)), middle + Vector2(-42, -27), 46, Color.WHITE if soon else Look.INK, Look.LOUD, 84, HORIZONTAL_ALIGNMENT_CENTER)
