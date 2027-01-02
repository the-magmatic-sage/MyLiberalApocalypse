extends Node3D
## A bumpy room with a close camera, to judge how bodies move. Open motion_room.tscn and press F6.
## Same keys as the game. C: near or far camera. K: knock Chad out. Enter: start over.
## G: blood, slime or off. 1 to 5: one zombie right here is hit by a shot, a critical shot, a blade, a hammer, a blast.
## With "-- demo" it plays itself, and with "-- demo close" from nearer, for recording. "-- gore" only shows the five kinds of hit,
## "-- walkers" only a row of zombies.

const HALF := 20.0
const CELL := 0.5
## When each thing happens in the demo: seconds, action, then "down", "up" or a tap.
const SCRIPT := [[0.0, "aim_right", "down"], [1.8, "aim_up", "down"], [2.0, "aim_right", "up"], [3.9, "aim_down", "down"], [3.95, "aim_up", "up"], [5.9, "aim_right", "down"], [6.0, "aim_down", "up"],
	[10.5, "aim_right", "up"], [10.5, "aim_down", "down"],
	[0.6, "move_right", "down"], [2.2, "move_up", "down"], [2.9, "move_right", "up"], [3.5, "move_up", "up"],
	[4.2, "move_left", "down"], [4.8, "dodge", "tap"], [5.8, "move_left", "up"], [6.4, "swing", "tap"],
	[7.4, "shoot", "down"], [10.5, "shoot", "up"], [10.7, "swing", "tap"], [11.6, "move_down", "down"],
	[12.2, "dodge", "tap"], [12.9, "move_down", "up"], [13.1, "swing", "tap"]]

var player := Player.new()
var swarm := Swarm.new(HALF)
var _fx := Fx.new()
var _camera := Camera3D.new()
var _demo := "demo" in OS.get_cmdline_user_args()
var _near := not _demo or "close" in OS.get_cmdline_user_args()
## "-- acts chad": that hero does every move, then walks, for recording.
var _acts := "acts" in OS.get_cmdline_user_args()
var _gore_show := "gore" in OS.get_cmdline_user_args()
var _show := 0
var _time := 0.0
var _next := 0
var _plan := SCRIPT.duplicate()


func _ready() -> void:
	_build_ground()
	player.swarm = swarm
	for id in Player.SCULPTED:
		if id in OS.get_cmdline_user_args():
			player.become(id)
	for node: Node in [swarm, _fx, player, _camera]:
		add_child(node)
	_camera.fov = 40.0
	_plan.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	swarm.popped.connect(_fx.pop)
	player.shot.connect(func(ends: PackedVector2Array) -> void:
		for end in ends:
			_fx.line(player.muzzle(), end))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color(0.2, 0.18, 0.28)
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(0.8, 0.82, 1.0)
	world.ambient_light_energy = 0.5
	var holder := WorldEnvironment.new()
	holder.environment = world
	add_child(holder)


func _exit_tree() -> void:
	Ground.clear()


func _physics_process(delta: float) -> void:
	_time += delta
	if _acts:
		return _show_acts()
	if "walkers" in OS.get_cmdline_user_args():
		if swarm.count == 0:
			for i in 14:
				swarm.spawn("follower", Vector2(-9 - (i % 2) * 1.2, (i - 6.5) * 0.9))
		return swarm.step(delta, Vector2(30, 0) if _time < 5.0 else player.flat())
	swarm.step(delta, player.flat())
	if not _gore_show and _time > (6.0 if _demo else 1.0) and swarm.count < 24 and Engine.get_physics_frames() % 6 == 0:
		swarm.spawn("follower", player.flat() + Vector2.from_angle(randf() * TAU) * randf_range(8, 11))
	while _demo and _next < _plan.size() and _time >= float(_plan[_next][0]):
		var row: Array = _plan[_next]
		_next += 1
		if row[2] == "up":
			Input.action_release(row[1])
		else:
			Input.action_press(row[1])
			if row[2] == "tap":
				get_tree().create_timer(0.05).timeout.connect(Input.action_release.bind(row[1]))
	if _gore_show and _show < 30 and _time > 0.6 + 1.3 * _show:
		_strike(_show % 5 as Wounds.Kind)
		_show += 1
	if _demo and _time > 14.3 and player.health > 0.0:
		_knock_out()


func _process(_delta: float) -> void:
	var offset := Vector3(0, 3.4, 6.0) if _near else Vector3(0, 9, 6.5)
	var at := player.position + Vector3(3.4 if _gore_show else 0.0, 1.0 if _acts else 0.8, 0)
	_camera.position = at + offset * (1.25 if _gore_show else (0.8 if _acts else 1.0))
	_camera.look_at(at)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_C:
				_near = not _near
			KEY_G:
				Settings.gore = (Settings.gore + 1) % Settings.Blood.size() as Settings.Blood
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				_strike((event.keycode - KEY_1) as Wounds.Kind)
			KEY_K:
				_knock_out()
			KEY_ENTER:
				get_tree().reload_current_scene()


func _show_acts() -> void:
	player.aim = Vector2(0.5, 1).normalized()
	player.rotation.y = atan2(player.aim.x, player.aim.y)
	var moves := Act.MOVES.keys()
	if _show < moves.size() and _time > 0.4 + _show * 1.0:
		player.figure.act(moves[_show])
		_show += 1


func _strike(kind: Wounds.Kind) -> void:
	var at := player.flat() + Vector2(2.2, 0.7 * (_show % 5) - 1.2)
	swarm.spawn("follower", at)
	swarm.step(0.05, player.flat())
	if kind == Wounds.Kind.SHOT:
		swarm.damage_ray(at + Vector2(-2, 0.35), Vector2(1, 0), 4.0, 999.0, 7.0, 1)
		return
	swarm.damage_arc(at - Vector2(0.3, 0), Vector2(1, 0), 360.0, 0.5, 999.0, 8.0, kind)


func _knock_out() -> void:
	player._safe_for = 0.0
	player.take_damage(9999.0)
	player.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)


func _build_ground() -> void:
	var side := roundi(HALF * 2.0 / CELL) + 1
	var heights := PackedFloat32Array()
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in side:
		for x in side:
			var at := Vector2(x, z) * CELL - Vector2.ONE * HALF
			heights.append(0.32 * sin(at.x * 0.9) * cos(at.y * 0.8) + 0.25 * sin(at.x * 0.33 + at.y * 0.4))
	Ground.set_heights(HALF, CELL, heights)
	for z in side - 1:
		for x in side - 1:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var at := Vector2(x + corner.x, z + corner.y) * CELL - Vector2.ONE * HALF
				mesh.set_normal(Ground.normal(at))
				mesh.set_color(Color(0.42, 0.45, 0.5) if (x / 2 + z / 2) % 2 == 0 else Color(0.36, 0.39, 0.45))
				mesh.add_vertex(Vector3(at.x, Ground.height(at), at.y))
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	mesh.set_material(paint)
	var view := MeshInstance3D.new()
	view.mesh = mesh.commit()
	add_child(view)
