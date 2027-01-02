extends Node3D
## Every piece of clothing on any hero, up close. Open fitting_room.tscn and press F6.
## Left and right: piece. H: hero. Mouse wheel: turn.
## With "-- sheet FOLDER [hero ...]" it saves one picture per hero, with "-- locker FOLDER [hero ...]" the same for
## the things only that hero can wear, and with "-- icons FOLDER" the mall's pictures.

const SIZE := Vector2i(420, 480)

var player := Player.new()
var camera := Camera3D.new()
var turn := 0.5
var lift := 0.0
var _at := 0
var _hero := 0
var _all: Array = Db.table("mall")["clothes"].keys()
var _lockers: Array = Db.table("lockers")["things"].keys()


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
	if "sheet" in args or "locker" in args:
		await _sheets(args, "sheet" if "sheet" in args else "locker")
		get_tree().quit()
	elif "icons" in args:
		await _icons(args[args.find("icons") + 1])
		get_tree().quit()


func _wear(pieces: Array) -> void:
	var outfit := {}
	for id: String in pieces:
		outfit[Wardrobe.row(id)["slot"]] = id
	player.dresser.dress(outfit)


func _process(_delta: float) -> void:
	camera.position = Vector3(0, 1.1 + lift, 0) + Vector3(sin(turn) * 3.6, 0.7, cos(turn) * 3.6)
	camera.look_at(Vector3(0, 1.05 + lift, 0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		_at = posmod(_at + (1 if event.is_action_pressed("ui_right") else -1), _all.size())
		_wear([_all[_at]])
	elif event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_H:
		_hero = (_hero + 1) % Db.table("characters").size()
		player.become(Db.table("characters").keys()[_hero])
		_wear([_all[_at]])
	elif event is InputEventMouseButton and event.pressed:
		turn += {MOUSE_BUTTON_WHEEL_UP: 0.2, MOUSE_BUTTON_WHEEL_DOWN: -0.2}.get((event as InputEventMouseButton).button_index, 0.0)


func _sheets(args: PackedStringArray, kind: String) -> void:
	get_window().size = SIZE
	get_window().content_scale_size = SIZE
	for hero: String in args.slice(args.find(kind) + 2):
		player.become(hero)
		if kind == "locker":
			_all = _lockers.filter(func(id: String) -> bool: return Wardrobe.fits(hero, id))
		var across := 4 if kind == "locker" else 7
		var sheet := Image.create_empty(SIZE.x * across, SIZE.y * ceili(_all.size() / float(across)), false, Image.FORMAT_RGB8)
		for i in _all.size():
			var slot: String = Wardrobe.row(_all[i])["slot"]
			camera.fov = {"head": 13.0, "hair": 10.0, "face": 10.0, "top": 20.0, "back": 24.0}.get(slot, 34.0)
			lift = {"head": 0.75, "hair": 0.72, "face": 0.7, "top": 0.2, "back": 0.25}.get(slot, 0.0)
			turn = 3.75 if Wardrobe.row(_all[i])["slot"] == "back" else 0.45
			_wear([_all[i]])
			for frame in 12:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, SIZE), Vector2i(i % across * SIZE.x, floori(i / float(across)) * SIZE.y))
		sheet.save_png("%s/%s.png" % [args[args.find(kind) + 1], hero])


## The mall's pictures: each piece alone, on nothing. Clothes stand as if someone invisible wore them.
func _icons(folder: String) -> void:
	const ICON := Vector2i(192, 192)
	set_process(false)
	get_window().size = ICON * 2
	get_window().content_scale_size = ICON * 2
	get_viewport().transparent_bg = true
	(find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment.background_mode = Environment.BG_CLEAR_COLOR
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
	for id: String in _all + _lockers:
		var row := Wardrobe.row(id)
		player.become(row.get("hero", "chad"))
		_wear([id])
		var body := player.figure as HeroBody
		for frame in 4:
			await get_tree().process_frame
		var middle := Vector3(0, 1.0, 0)
		var wide := 1.7
		var from := Vector3(0.5, 0.35, 1.0)
		var shown: Array[Node] = []
		for made in player.dresser._made:
			if is_instance_valid(made) and not made.is_queued_for_deletion():
				shown.append(made if made is MeshInstance3D else made.get_child(0))
		for other: GeometryInstance3D in player.find_children("*", "GeometryInstance3D", true, false):
			if row["slot"] in Wardrobe.LOCKER_SLOTS:  # The whole hero, without what lies in the hands and on the floor
				other.visible = not (body._rig.is_ancestor_of(other) or body.melee.is_ancestor_of(other) or (other.get_parent() == body and other is not HeroCloth))
			else:
				other.visible = other in shown
		if row.has("model"):
			var item := shown[0] as MeshInstance3D
			var box := item.global_transform * item.get_aabb()
			middle = box.get_center()
			wide = box.size.length() * 0.92
			if row["slot"] == "back":
				from = Vector3(0.45, 0.3, -1.0)
		elif row["slot"] == "top":
			middle = Vector3(0, 1.33, 0.05)
			wide = 1.0
		elif row["slot"] == "legs":
			middle = Vector3(0, 0.56, 0)
			wide = 1.15
		elif row["slot"] == "uniform":
			middle = Vector3(0, body.eyes * 0.7, 0)
			wide = body.eyes * 0.8
		elif row["slot"] == "hair":
			middle = Vector3(0, body.eyes + 0.04, 0)
			wide = 0.52
		else:
			middle = Vector3(0, 0.55, 0)
			wide = 2.5
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = wide
		camera.position = middle + from.normalized() * 4.0
		camera.look_at(middle)
		for frame in 2:
			await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		shot.resize(ICON.x, ICON.y, Image.INTERPOLATE_LANCZOS)
		if row.has("aura"):  # Light on nothing is faint, so the picture makes it stronger.
			for y in ICON.y:
				for x in ICON.x:
					var spot := shot.get_pixel(x, y)
					var most := maxf(spot.r, maxf(spot.g, spot.b))
					var colour := Color(spot.r, spot.g, spot.b) / maxf(most, 0.001)
					shot.set_pixel(x, y, Color(colour, clampf(maxf(most, spot.a) * 2.6, 0.0, 1.0)))
		shot.save_png("%s/%s.png" % [folder, id])
