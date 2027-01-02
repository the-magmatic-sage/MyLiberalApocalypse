extends Node3D
## Every hero up close, with sliders for skin, eyes and light. Drag to look round, wheel to zoom.
## Run it in the editor with F6, or in a browser with tools/build_viewer.sh.

const VIEWS := {"Body": [Vector3(0, 1.0, 0), 4.2], "Face": [Vector3(0, 0, 0.06), 0.8], "Eye": [Vector3(0.04, 0.005, 0.1), 0.3], "Arm": [Vector3(0.3, 1.3, 0.25), 1.3], "Vest": [Vector3(0, 1.0, 0), 1.9], "Skin range": [Vector3(0, 1.0, -6), 3.6]}
const SLIDERS: Array[Array] = [  # name, parameter, lowest, highest, start, whose
	["Melanin", "melanin", 0.05, 0.45, 0.2, "skin"], ["Blood", "blood", 0.0, 1.5, 0.6, "skin"],
	["Veins", "veins", 0.0, 2.0, 1.0, "skin"], ["Soft light (scattering)", "scatter", 0.0, 2.0, 1.0, "skin"],
	["Light shining through", "transmission", 0.0, 2.0, 1.0, "skin"], ["Pupil size", "pupil", 0.15, 0.7, 0.36, "eye"],
]

var hero: HeroBody
var _balls := Node3D.new()
var _camera := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _speed := Label.new()
var _turn := Vector2(0.35, 0.12)
var _middle := Vector3(0, 1.0, 0)
var _far := 4.2
var _view := "Body"
var _running := false
var _spinning := false
var _time := 0.0


func _ready() -> void:
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("3c4150")
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("8f9fd0")
	world.ambient_light_energy = 0.62
	world.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.tonemap_white = 6.0
	var holder := WorldEnvironment.new()
	holder.environment = world
	_sun.light_color = Color("ffbd82")
	_sun.light_energy = 1.55
	_camera.near = 0.02
	for node: Node in [holder, _sun, _camera]:
		add_child(node)
	_light(20.0)
	_skin_range()
	show_hero("chad")
	var panel := VBoxContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size.x = 300
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(panel)
	var heroes := HBoxContainer.new()
	panel.add_child(heroes)
	for id: String in HeroLook.LOOKS:
		_button(heroes, id.capitalize(), func() -> void: show_hero(id))
	var views := HBoxContainer.new()
	panel.add_child(views)
	for title: String in VIEWS:
		_button(views, title, func() -> void: show_view(title))
	for row in SLIDERS:
		_slider(panel, row[0], row[2], row[3], row[4], func(value: float) -> void: _change(row[1], value, row[5]))
	_slider(panel, "Eye colour", 0.0, 1.0, 0.42, func(value: float) -> void: hero.look.eye.set_shader_parameter("iris", Color.from_hsv(value, 0.4, 0.5)))
	_slider(panel, "Sun direction", 0.0, 360.0, 20.0, _light)
	var moves := HBoxContainer.new()
	panel.add_child(moves)
	_button(moves, "Run", func() -> void: _running = not _running)
	_button(moves, "Turn", func() -> void: _spinning = not _spinning)
	_button(moves, "Swing", func() -> void: hero.swing())
	_button(moves, "Habit", func() -> void: hero.face.habit())
	_button(moves, "Hurt", func() -> void: hero.face.show_face(HeroFace.PAIN, 0.8))
	panel.add_child(_speed)


## Six plain balls from the least melanin to the most. The other heroes get their own sculpts with their own number.
func _skin_range() -> void:
	var painted := Image.create(4, 4, false, Image.FORMAT_RGB8)
	painted.fill(Color(0.680, 0.328, 0.171).linear_to_srgb())
	var surface := Image.create(4, 4, false, Image.FORMAT_RGB8)
	surface.fill(Color(0.0, 0.55, 0.4))
	var flat := Image.create(4, 4, false, Image.FORMAT_RGB8)
	flat.fill(Color(0.5, 0.5, 1.0))
	for i in 6:
		var paint := ShaderMaterial.new()
		paint.shader = HeroLook.SKIN
		paint.set_shader_parameter("colour_map", ImageTexture.create_from_image(painted))
		paint.set_shader_parameter("surface_map", ImageTexture.create_from_image(surface))
		paint.set_shader_parameter("normal_map", ImageTexture.create_from_image(flat))
		paint.set_shader_parameter("melanin", 0.05 + 0.19 * i)
		var ball := MeshInstance3D.new()
		ball.mesh = SphereMesh.new()
		ball.mesh.radius = 0.15
		ball.mesh.height = 0.3
		ball.material_override = paint
		ball.position = Vector3(0.36 * (i - 2.5), 1.0, -6)
		_balls.add_child(ball)
	_balls.hide()
	add_child(_balls)


func show_hero(id: String) -> void:
	if hero:
		hero.queue_free()
	hero = HeroBody.new()
	hero.model = "res://assets/models/%s.glb" % id
	add_child(hero)
	show_view(_view)


func _change(number: String, value: float, whose: String) -> void:
	(hero.look.skin if whose == "skin" else hero.look.eye).set_shader_parameter(number, value)
	if number in ["melanin", "blood"]:
		hero.look.eye.set_shader_parameter(number, value)


func show_view(title: String) -> void:
	_view = title
	_middle = VIEWS[title][0]
	if title in ["Face", "Eye"]:
		_middle.y += (hero.ik.skeleton.get_bone_global_rest(hero.ik.skeleton.find_bone("Head")).origin.y + 0.02) * HeroBody.SIZE
	_far = VIEWS[title][1]
	_balls.visible = title == "Skin range"
	hero.visible = not _balls.visible


func _process(delta: float) -> void:
	_time += delta
	hero.velocity = Vector2.from_angle(PI * 0.5 - hero.rotation.y) * (5.0 if _running else 0.0)
	hero.rotation.y = sin(_time * 1.6) * 1.1 if _spinning else 0.0
	var way := Vector3(sin(_turn.x) * cos(_turn.y), sin(_turn.y), cos(_turn.x) * cos(_turn.y))
	_camera.fov = 34.0
	_camera.position = _middle + way * _far
	_camera.look_at(_middle)
	_speed.text = "%d fps" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += Vector2(-event.relative.x, event.relative.y) * 0.008
		_turn.y = clampf(_turn.y, -0.4, 1.4)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_far = maxf(_far * 0.9, 0.22)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_far = minf(_far * 1.1, 8.0)


func _light(degrees: float) -> void:
	_sun.rotation = Vector3(deg_to_rad(-32), deg_to_rad(degrees), 0)


func _button(row: Container, title: String, work: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(work)
	row.add_child(button)


func _slider(column: Container, title: String, low: float, high: float, start: float, work: Callable) -> void:
	var label := Label.new()
	label.text = title
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = (high - low) / 200.0
	slider.value = start
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(work)
	column.add_child(label)
	column.add_child(slider)
