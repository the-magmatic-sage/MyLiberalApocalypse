extends Node3D
## Every gun in a hero's hands, up close, to judge grips and reloads. Open gun_room.tscn and press F6.
## Left and right: gun. H: hero. Click: shoot. C: reload. Mouse wheel: turn.
## With "-- sheet FOLDER [gun ...]" it saves one picture per gun with the moments of its reload.

const MOMENTS: Array[float] = [-1.0, 0.1, 0.25, 0.4, 0.55, 0.65, 0.75, 0.86]
const SIZE := Vector2i(480, 480)

var player := Player.new()
var camera := Camera3D.new()
var turn := 0.5
var _at := 0
var _hero := 0


func _ready() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 40, 0)
	add_child(sun)
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color(0.42, 0.44, 0.48)
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(0.8, 0.82, 1.0)
	world.ambient_light_energy = 0.7
	var holder := WorldEnvironment.new()
	holder.environment = world
	add_child(holder)
	player.swarm = Swarm.new(20.0)
	for node: Node in [player.swarm, player, camera]:
		add_child(node)
	player.set_physics_process(false)
	camera.fov = 34.0
	var args := OS.get_cmdline_user_args()
	if "swing" in args:
		await _swings(args)
		get_tree().quit()
	elif "sheet" in args:
		await _sheets(args)
		get_tree().quit()
	else:
		_take(Armoury.ids()[0], [])


func _take(id: String, parts: Array[String]) -> void:
	Armoury.reset()
	Armoury.carried.assign([id, "nail_gun" if id != "nail_gun" else "boomstick"])
	for part in parts:
		Armoury.fit(id, Db.row("attachments", part)["slot"], part)
	player.take_guns()


func _process(delta: float) -> void:
	player.weapon().tick(delta)
	camera.position = Vector3(0, 1.15, 0) + Vector3(sin(turn) * 3.4, 0.9, cos(turn) * 3.4)
	camera.look_at(Vector3(0, 1.15, 0.15))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		_at = posmod(_at + (1 if event.is_action_pressed("ui_right") else -1), Armoury.ids().size())
		_take(Armoury.ids()[_at], [])
	elif event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_H:
		_hero = (_hero + 1) % Db.table("characters").size()
		player.become(Db.table("characters").keys()[_hero])
	elif event.is_action_pressed("reload"):
		player.weapon().reload()
	elif event.is_action_pressed("shoot") and player.weapon().try_fire():
		player.rig().fire()
	elif event is InputEventMouseButton and event.pressed:
		turn += {MOUSE_BUTTON_WHEEL_UP: 0.2, MOUSE_BUTTON_WHEEL_DOWN: -0.2}.get((event as InputEventMouseButton).button_index, 0.0)


func _sheets(args: PackedStringArray) -> void:
	var folder := args[args.find("sheet") + 1]
	var only := args.slice(args.find("sheet") + 2)
	get_window().size = SIZE
	get_window().content_scale_size = SIZE
	# Only saved frames are drawn. Needs --fixed-fps 60, and no GPU particles in this room.
	RenderingServer.render_loop_enabled = false
	for id: String in Armoury.ids():
		if not only.is_empty() and id not in only:
			continue
		var parts: Array[String] = []
		for slot: String in Armoury.slots(id):
			parts.append({"muzzle": "silencer", "sight": "scope", "under": "laser", "magazine": "big_mag"}[slot])
		_take(id, [])
		var sheet := Image.create_empty(SIZE.x * 4, SIZE.y * 3, false, Image.FORMAT_RGB8)
		for i in MOMENTS.size():
			turn = -0.9 if i == 0 else 0.75
			player.weapon().rounds = 0
			player.weapon().reload_left = 0.0
			if MOMENTS[i] >= 0.0:
				if player.weapon().has_magazine():
					player.weapon().reload()
				else:
					player.weapon().locked_for = 1.5
			else:
				player.weapon().rounds = 5
			for frame in 200:
				await get_tree().process_frame
				var lock := player.weapon().locked_for
				if (MOMENTS[i] < 0.0 and frame > 40) or (MOMENTS[i] >= 0.0 and maxf(player.weapon().reload_share(), 1.0 - lock / 1.5 if lock > 0.0 else 0.0) >= MOMENTS[i]):
					break
			await _snap(sheet, i)
		_take(id, parts)
		for i in 4:
			turn = [-1.57, 1.57, 0.5, 3.6][i]
			for frame in 40:
				await get_tree().process_frame
			await _snap(sheet, 8 + i)
		sheet.save_png("%s/%s.png" % [folder, id])


func _snap(sheet: Image, cell: int) -> void:
	RenderingServer.render_loop_enabled = true
	for frame in 2:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var shot := get_viewport().get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, SIZE), Vector2i(cell % 4 * SIZE.x, floori(cell / 4.0) * SIZE.y))


## "-- swing FOLDER [hero ...]": one picture per hero with the moments of a heavy swing.
func _swings(args: PackedStringArray) -> void:
	get_window().size = SIZE
	get_window().content_scale_size = SIZE
	RenderingServer.render_loop_enabled = false
	_take("rifle", [])
	for hero: String in args.slice(args.find("swing") + 2):
		var all: Array = Melee.ALL.keys() if hero == "chad" else [Melee.OWN[hero]]
		for melee: String in all:
			Armoury.swung[hero] = melee
			player.become(hero)
			turn = 0.5
			var sheet := Image.create_empty(SIZE.x * 4, SIZE.y * 2, false, Image.FORMAT_RGB8)
			for frame in 30:
				await get_tree().process_frame
			player.figure.wind_up(0.35)
			for cell in 8:
				for frame in [6, 8, 7, 3, 3, 3, 6, 10][cell]:
					await get_tree().process_frame
				if cell == 2:
					player.figure.swing()
				await _snap(sheet, cell)
			sheet.save_png("%s/%s_%s.png" % [args[args.find("swing") + 1], hero, melee])
