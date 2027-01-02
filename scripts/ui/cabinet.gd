class_name Cabinet
extends Control
## The slot machine around the cards: frame, sign, bulbs, lever and the show when the best card lands.
## Its middle is the middle of the screen. The frame comes from tools/ui/slot_art.js. It only draws; Choice decides.

const FRAME: Texture2D = preload("res://assets/ui/slots/cabinet.webp")
const ARM: Texture2D = preload("res://assets/ui/slots/lever.webp")
const SOCKET: Texture2D = preload("res://assets/ui/slots/socket.webp")
const LETTERS: Shader = preload("res://shaders/gold_text.gdshader")
const CORNER := Vector2(-820, -520)
const PIVOT := Vector2(788, 92)
const SIGN := Rect2(-370, -410, 740, 114)
const BULB_TIME := 0.4
const SCRAPS := 70
const SPARKS := 16

var _age := 0.0
## Seconds since the best card landed, or -1.
var _won := -1.0
var _bulb_step := -1
var _rays := Control.new()
var _bulbs := Control.new()
var _arm := Control.new()
var _sign := Control.new()
var _ribbons := Control.new()
var _dust := Control.new()
var _title := ""
var _above := ""
## The lower ribbon: words and [keys] in turn.
var _below: Array[String] = []
var _spots: Array[Vector2] = []
var _shine: GradientTexture2D
## Falling scraps of paper: place, speed, turn and colour.
var _scraps: Array[Array] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color("fff6c8"), Color(1.0, 0.8, 0.3, 0.55), Color(1.0, 0.6, 0.1, 0.0)])
	_shine = GradientTexture2D.new()
	_shine.gradient = fade
	_shine.width = 64
	_shine.height = 64
	_shine.fill = GradientTexture2D.FILL_RADIAL
	_shine.fill_from = Vector2(0.5, 0.5)
	_shine.fill_to = Vector2(1.0, 0.5)
	_place_bulbs()
	var frame := Control.new()
	frame.draw.connect(func() -> void:
		frame.draw_texture(SOCKET, PIVOT - Vector2(41, 75))
		frame.draw_texture(FRAME, CORNER))
	for part: Control in [_rays, frame, _bulbs, _arm, _sign, _ribbons]:
		part.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(part)
	_rays.draw.connect(_draw_rays)
	_bulbs.draw.connect(_draw_bulbs)
	_arm.position = PIVOT
	_arm.rotation = 0.1
	_arm.draw.connect(func() -> void: _arm.draw_texture(ARM, Vector2(-50, -300)))
	_ribbons.draw.connect(_draw_ribbons)
	_sign.position = SIGN.get_center()
	_sign.draw.connect(func() -> void: _draw_title(_sign, true))
	var gold := Control.new()
	gold.mouse_filter = MOUSE_FILTER_IGNORE
	gold.draw.connect(func() -> void: _draw_title(gold, false))
	var paint := ShaderMaterial.new()
	paint.shader = LETTERS
	paint.set_shader_parameter("top", -32.0)
	paint.set_shader_parameter("bottom", 32.0)
	gold.material = paint
	_sign.draw.connect(gold.queue_redraw)
	_sign.add_child(gold)


## The paper and sparks fly in front of the cards, so Choice adds this last.
func dust() -> Control:
	_dust.mouse_filter = MOUSE_FILTER_IGNORE
	_dust.draw.connect(_draw_dust)
	return _dust


func deal(above: String, below: Array[String]) -> void:
	_age = 0.0
	_won = -1.0
	_bulb_step = -1
	_scraps.clear()
	_rays.position = Vector2(0, -60)
	tell("THE INVISIBLE HAND", above, below)


func tell(title: String, above: String, below: Array[String]) -> void:
	_title = title
	_above = above
	_below = below
	_sign.queue_redraw()
	_ribbons.queue_redraw()


## The best cards have landed, with their middles at these places.
func cheer(places: Array[Vector2]) -> void:
	_won = 0.0
	_rays.position = places[-1]
	var colours := [Look.TAPE, Look.RED, Look.PAPER, GainSymbol.BLUE]
	for i in SCRAPS:
		_scraps.append([places[i % places.size()], Vector2(randf_range(-760, 760), randf_range(-1150, -250)), randf() * TAU, colours[i / 2 % colours.size()]])


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_age += delta
	# Pulled by nobody, in the first moment.
	var down := ease(clampf((_age - 0.04) / 0.16, 0.0, 1.0), 2.0) * (1.0 - ease(clampf((_age - 0.24) / 0.5, 0.0, 1.0), 0.4))
	_arm.scale.y = 1.0 - 1.75 * down
	# Every third bulb is on, and they move on slowly. Without flashes they all stay on.
	var step := floori(_age / BULB_TIME) % 3 if Settings.flashes else 3
	if step != _bulb_step:
		_bulb_step = step
		_bulbs.queue_redraw()
	_rays.rotation += delta * 0.12
	_rays.modulate.a = move_toward(_rays.modulate.a, 1.0 if _won >= 0.0 else 0.4, delta * 3.0)
	if _won >= 0.0:
		_won += delta
		_sign.scale = Vector2.ONE * (1.0 + 0.14 * exp(-_won * 5.0) * cos(_won * 18.0))
	else:
		_sign.scale = Vector2.ONE
	for scrap in _scraps:
		var speed: Vector2 = scrap[1]
		# Paper falls slowly.
		scrap[1] = Vector2(speed.x * (1.0 - delta), minf(speed.y + 1500.0 * delta, 420.0))
		scrap[0] += scrap[1] * delta
		scrap[2] += delta * 5.0
	_dust.queue_redraw()


func _draw_title(on: CanvasItem, back: bool) -> void:
	var size := Look.fit(_title, Look.SERIF, 74, SIGN.size.x)
	var at := Vector2(-SIGN.size.x * 0.5, -Look.SERIF.get_height(size) * 0.5 - 2)
	if back:
		Look.write(on, _title, at + Vector2(0, 5), size, Color("2a0503"), Look.SERIF, SIGN.size.x, HORIZONTAL_ALIGNMENT_CENTER, 14)
	else:
		Look.write(on, _title, at, size, Color.WHITE, Look.SERIF, SIGN.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_ribbons() -> void:
	var brown := Color("4a2410")
	var size := Look.fit(_above, Look.PLAIN, 36, 400)
	Look.write(_ribbons, _above, Vector2(-200, -279 - Look.PLAIN.get_height(size) * 0.5), size, brown, Look.PLAIN, 400, HORIZONTAL_ALIGNMENT_CENTER)
	var wide := 0.0
	for at_width: bool in [true, false]:
		var x := -wide * 0.5
		for word in _below:
			var key := word.begins_with("[")
			var text := word.trim_prefix("[").trim_suffix("]")
			var long := maxf(36, Look.LOUD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x + 18) if key else Look.PLAIN.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			if not at_width and key:
				Look.key_cap(_ribbons, text, Vector2(x + long * 0.5, 441), 36)
			elif not at_width:
				Look.write(_ribbons, text, Vector2(x, 441 - Look.PLAIN.get_height(34) * 0.5), 34, brown)
			x += long + 10
		wide = x - 10


func _place_bulbs() -> void:
	for x: float in [485, 545, 605]:
		_spots.append(Vector2(x, -290))
	for i in 9:
		_spots.append(Vector2(728, -178 + i * 57))
	for i in 6:
		_spots.append(Vector2(620 - i * 60, 386))
	for i in range(_spots.size() - 1, -1, -1):
		_spots.append(_spots[i] * Vector2(-1, 1))


func _draw_bulbs() -> void:
	for i in _spots.size():
		var lit := _bulb_step == 3 or i % 3 == _bulb_step
		_bulbs.draw_circle(_spots[i], 9.5, Color("3b1405"), true, -1, true)
		_bulbs.draw_circle(_spots[i], 7.5, Color("fff3c4") if lit else Color("c98a22"), true, -1, true)
		if lit:
			_bulbs.draw_texture_rect(_shine, Rect2(_spots[i] - Vector2(29, 29), Vector2(58, 58)), false)


func _draw_rays() -> void:
	var near := Color(1.0, 0.82, 0.35, 0.55)
	var far := Color(1.0, 0.7, 0.2, 0.0)
	for i in 14:
		var turn := TAU * i / 14.0
		_rays.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(turn) * 1300, Vector2.from_angle(turn + TAU / 34.0) * 1300]), PackedColorArray([near, far, far]))


func _draw_dust() -> void:
	# Little four-pointed sparks around the frame, each on its own beat.
	for i in SPARKS:
		var beat := _age * 0.6 + i * 0.37 if Settings.flashes else i * 0.37
		var turn := floorf(beat)
		var side := Vector2.from_angle(i * 2.4 + turn * 1.7)
		var at := Vector2(side.x * 810, side.y * 440 - 20)
		var long := 3.0 + 17.0 * sin(fposmod(beat, 1.0) * PI)
		var points := PackedVector2Array()
		for corner in 8:
			points.append(at + Vector2.from_angle(PI * 0.25 * corner) * (long * 0.2 if corner % 2 else long))
		_dust.draw_colored_polygon(points, Color(1.0, 0.93, 0.6, 0.9))
	for scrap in _scraps:
		_dust.draw_set_transform(scrap[0], scrap[2], Vector2(1, 0.35 + 0.65 * absf(sin(scrap[2] * 1.7))))
		_dust.draw_rect(Rect2(-13, -8, 26, 16), scrap[3])
	_dust.draw_set_transform(Vector2.ZERO)
