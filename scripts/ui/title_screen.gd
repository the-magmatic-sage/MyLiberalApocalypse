class_name TitleScreen
extends GameScreen
## The first thing anyone sees. The hero and the mob behind it are the real game world.

signal play
signal shop
signal settings
signal credits
signal change_stop

## Browsers allow sound only after a click or key, so the very first screen asks for one.
static var clocked_in := false

var _ask := Look.label(54, Look.INK, Look.LOUD, HORIZONTAL_ALIGNMENT_CENTER)
var _lines: Array[Control] = []
var _stop: Button


func _build() -> void:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(Look.INK, 0.92), Color(Look.INK, 0.0)])
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.width = 64
	picture.height = 4
	var dark := TextureRect.new()
	dark.texture = picture
	dark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.anchor_right = 0.72
	dark.anchor_bottom = 1.0
	root.add_child(dark)
	heading("MY LIBERAL", Vector2(0, 0.5), Vector2(104, -430), 118)
	var big := Look.label(212, Look.PAPER, Look.LOUD)
	big.text = "APOCALYPSE"
	big.add_theme_color_override("font_shadow_color", Look.INK)
	big.add_theme_constant_override("shadow_offset_x", 10)
	big.add_theme_constant_override("shadow_offset_y", 12)
	big.rotation_degrees = -2.0
	Look.place(root, big, Vector2(0, 0.5), Rect2(92, -322, 1200, 230))
	var joke := Look.label(38, Look.TAPE, Look.SLANT)
	joke.text = "Everything must go. Especially them."
	joke.rotation_degrees = -2.0
	Look.place(root, joke, Vector2(0, 0.5), Rect2(118, -84, 900, 50))
	var tape := Tape.new()
	tape.anchor_right = 1.0
	tape.anchor_top = 1.0
	tape.anchor_bottom = 1.0
	tape.offset_top = -34
	root.add_child(tape)
	var box := StyleBoxFlat.new()
	box.bg_color = Look.TAPE
	box.skew = Vector2(0.18, 0)
	_ask.add_theme_stylebox_override("normal", box)
	_ask.text = "CLICK TO CLOCK IN"
	Look.place(root, _ask, Vector2(0, 0.5), Rect2(126, 40, 480, 78))
	var start := root.get_child_count()
	first = menu([["PLAY", play.emit], ["STOP", change_stop.emit], ["THE MALL", shop.emit], ["SETTINGS", settings.emit], ["CREDITS", credits.emit]], Vector2(0, 0.5), Vector2(126, 20))
	for i in range(start, root.get_child_count()):
		_lines.append(root.get_child(i))
	_stop = _lines[1] as Button
	_stop.size.x = 1020


## The place the van is going to. Pressing it picks the other one.
func name_stop(place: String) -> void:
	_stop.text = "STOP: %s" % place.to_upper()


func open() -> void:
	super()
	_show_lines()


func _process(delta: float) -> void:
	super(delta)
	if visible and not clocked_in:
		_ask.modulate.a = 0.7 + 0.3 * sin(age * 4.0)


func _input(event: InputEvent) -> void:
	if clocked_in or not is_ready():
		return
	var pressed := (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed()
	if pressed:
		clocked_in = true
		age = 0.0
		_show_lines()
		get_viewport().set_input_as_handled()


func _show_lines() -> void:
	_ask.visible = not clocked_in
	for line in _lines:
		line.visible = clocked_in
