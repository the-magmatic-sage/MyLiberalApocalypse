class_name ThingPanel
extends Control
## Top middle: the Current Thing, how to beat it, and a clock to the next one.
## A taped banner slams across the screen when a new one is announced.

## Room the red tag on top of the banner needs.
const TAG := 46.0
const BANNER_TIME := 2.8
const WIDE := 620.0
## The banner is a strip over the middle, not a wall across the fight.
const BANNER := Vector2(1060, 112)

var _cause: Dictionary = {}
var _next := 0.0
var _every := 1.0
var _seen := -1
var _left := 0.0
var _banner := Control.new()
var _words := Look.label(70, Look.TAPE, Look.LOUD, HORIZONTAL_ALIGNMENT_CENTER)
var _advice := Look.label(29, Look.PAPER, Look.SLANT, HORIZONTAL_ALIGNMENT_CENTER)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_every = float(Db.table("causes")["timing"]["interval"])
	_banner.mouse_filter = MOUSE_FILTER_IGNORE
	_banner.visible = false
	add_child(_banner)
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_left = -BANNER.x * 0.5
	_banner.offset_right = BANNER.x * 0.5
	_banner.pivot_offset = BANNER * 0.5
	_banner.rotation_degrees = -1.2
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
	var alert := Look.label(25, Look.INK, Look.SLANT, HORIZONTAL_ALIGNMENT_CENTER)
	alert.text = "NEW CURRENT THING"
	alert.add_theme_stylebox_override("normal", Look.slab(Look.RED, 0.25))
	alert.add_theme_color_override("font_color", Color.WHITE)
	Look.place(_banner, alert, Vector2(0.5, 0), Rect2(-130, -34, 260, 36))
	Look.place(_banner, _words, Vector2(0.5, 0), Rect2(-BANNER.x * 0.5 + 20, 10, BANNER.x - 40, 66))
	Look.place(_banner, _advice, Vector2(0.5, 0), Rect2(-BANNER.x * 0.5 + 20, 72, BANNER.x - 40, 36))


func announce(cause: Dictionary) -> void:
	_words.text = cause["banner"]
	_words.add_theme_font_size_override("font_size", Look.fit(_words.text, Look.LOUD, 68, BANNER.x - 80))
	_advice.text = cause["opening"]
	_left = BANNER_TIME


func clear() -> void:
	_left = 0.0
	_cause = {}
	_banner.visible = false


func refresh(causes: CauseDirector, delta: float, below := 124.0) -> void:
	_banner.offset_top = below
	_banner.offset_bottom = below + BANNER.y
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
	# Between two causes only the clock is left.
	var wide := WIDE if _cause else 326.0
	var left := (size.x - wide) * 0.5
	draw_style_box(Look.slab(Color(Look.INK, 0.9), 0.25, Look.TAPE if _cause else Color.TRANSPARENT, 3 if _cause else 0), Rect2(left + 30, 0, wide - 30, 78 if _cause else 54))
	var middle := Vector2(left + 46, 42 if _cause else 28)
	if _cause:
		var title: String = _cause["banner"]
		var advice: String = _cause["opening"]
		var room := wide - 140.0
		Look.write(self, title, Vector2(left + 104, 2), Look.fit(title, Look.LOUD, 46, room), Look.TAPE, Look.LOUD)
		Look.write(self, advice, Vector2(left + 104, 44), Look.fit(advice, Look.PLAIN, 27, room), Look.PAPER)
	else:
		Look.write(self, "NEXT CURRENT THING", Vector2(left + 92, 11), 27, Look.MUTED, Look.SLANT)
	var soon := _next <= 5.0
	var r := 42.0 if _cause else 32.0
	draw_circle(middle, r + 6, Look.INK, true, -1, true)
	draw_circle(middle, r, Look.RED if soon else Look.PAPER, true, -1, true)
	Look.pie(self, middle, r, 1.0 - clampf(_next / _every, 0.0, 1.0), Color(Look.INK, 0.28))
	var tall := 50 if _cause else 40
	Look.write(self, str(ceili(_next)), middle - Vector2(r, Look.SLANT.get_height(tall) * 0.5), tall, Color.WHITE if soon else Look.INK, Look.SLANT, r * 2, HORIZONTAL_ALIGNMENT_CENTER)
