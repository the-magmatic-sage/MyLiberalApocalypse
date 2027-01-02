class_name PaintRow
extends Control
## One colour of the gun: ready-made swatches, and two sliders to mix any other.

signal painted(colour: Color)

const STEP := 42.0

var title := ""
var colour := Color.WHITE:
	set(value):
		colour = value
		_hue.set_value_no_signal(value.h)
		_light.set_value_no_signal(_to_light(value))
		queue_redraw()

var _hue := _slider(Gradient.new())
var _light := _slider(Gradient.new())


func _init(text: String) -> void:
	title = text
	var rainbow := PackedColorArray()
	var at := PackedFloat32Array()
	for i in 7:
		rainbow.append(Color.from_hsv(i / 6.0, 0.8, 0.9))
		at.append(i / 6.0)
	_fill(_hue, at, rainbow)
	for bar in [_hue, _light]:
		add_child(bar)
		bar.value_changed.connect(func(_value: float) -> void: _choose(mixed()))
	_hue.position = Vector2(110, 46)
	_light.position = Vector2(370, 46)


## Left is dark, the middle is the full colour, and right is white.
func mixed() -> Color:
	var light := _light.value
	return Color.from_hsv(_hue.value, clampf((1.0 - light) * 2.0, 0.0, 1.0) * 0.85, clampf(light * 2.0, 0.06, 0.95))


static func _to_light(from: Color) -> float:
	return from.v * 0.5 if from.s > 0.8 else maxf(from.v * 0.5, 1.0 - from.s / 0.85 * 0.5 if from.v > 0.9 else from.v * 0.5)


func _choose(new_colour: Color) -> void:
	# The sliders stay where the hand put them.
	var places := [_hue.value, _light.value]
	colour = new_colour
	_hue.set_value_no_signal(places[0])
	_light.set_value_no_signal(places[1])
	painted.emit(new_colour)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at := (event as InputEventMouseButton).position - Vector2(110, 0)
		var index := floori(at.x / STEP)
		if at.y >= 0.0 and at.y < 40.0 and index >= 0 and index < Armoury.PAINTS.size():
			colour = Armoury.PAINTS[index]
			painted.emit(colour)
			accept_event()


func _draw() -> void:
	Look.write(self, title, Vector2(0, 2), 28, Look.PAPER, Look.SLANT)
	draw_style_box(Look.slab(colour, 16, Look.PAPER, 3), Rect2(4, 44, 84, 30))
	for i in Armoury.PAINTS.size():
		var chosen := Armoury.PAINTS[i].is_equal_approx(colour)
		var middle := Vector2(128 + i * STEP, 18)
		draw_circle(middle, 18, Look.TAPE if chosen else Look.INK, true, -1, true)
		draw_circle(middle, 14, Armoury.PAINTS[i], true, -1, true)
	_fill(_light, PackedFloat32Array([0.0, 0.5, 1.0]), PackedColorArray([Color.BLACK, Color.from_hsv(_hue.value, 0.85, 0.95), Color.WHITE]))


static func _slider(gradient: Gradient) -> HSlider:
	var bar := HSlider.new()
	bar.size = Vector2(236, 30)
	bar.max_value = 1.0
	bar.step = 0.01
	var picture := GradientTexture2D.new()
	picture.gradient = gradient
	picture.width = 128
	picture.height = 8
	var track := StyleBoxTexture.new()
	track.texture = picture
	track.content_margin_top = 9
	track.content_margin_bottom = 9
	bar.add_theme_stylebox_override("slider", track)
	for look: String in ["grabber_area", "grabber_area_highlight"]:
		bar.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	return bar


static func _fill(bar: HSlider, at: PackedFloat32Array, colours: PackedColorArray) -> void:
	var gradient := ((bar.get_theme_stylebox("slider") as StyleBoxTexture).texture as GradientTexture2D).gradient
	gradient.offsets = at
	gradient.colors = colours
