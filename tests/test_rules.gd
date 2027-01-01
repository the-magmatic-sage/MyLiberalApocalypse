extends RefCounted
## Weapon heat, causes, mission flow and the swarm's arrays.

const TICK := 1.0 / 60.0


func test_weapon_overheats_then_recovers(t: Node) -> void:
	var weapon := Weapon.new("nail_gun")
	var jams := [0]
	weapon.overheated.connect(func() -> void: jams[0] += 1)
	for i in 1000:
		weapon.tick(TICK)
		if weapon.locked_for <= 0.0:
			weapon.try_fire()
		else:
			break
	t.check(jams[0] == 1, "holding fire should jam once")
	t.check(not weapon.try_fire(), "a jammed weapon should not fire")
	for i in 95:
		weapon.tick(TICK)
	t.check(weapon.heat < 1.0, "heat should be gone after the jam")
	t.check(weapon.try_fire(), "it should fire again")


func test_causes_warn_first_and_never_repeat(t: Node) -> void:
	var director := CauseDirector.new(7)
	var log: Array[String] = []
	director.announced.connect(func(row: Dictionary) -> void: log.append("warn " + row["banner"]))
	director.started.connect(func(row: Dictionary) -> void: log.append("start " + row["banner"]))
	for i in 60 * 60 * 20:
		director.tick(TICK)
	t.check(log.size() > 30, "twenty minutes should hold many causes")
	for i in range(0, log.size() - 1, 2):
		t.check(log[i].trim_prefix("warn ") == log[i + 1].trim_prefix("start "), "warning should match")
		if i >= 2:
			t.check(log[i] != log[i - 2], "no cause twice in a row")


func test_every_built_cause_has_its_numbers(t: Node) -> void:
	var causes: Dictionary = Db.table("causes")["causes"]
	for id: String in causes:
		if causes[id]["built"]:
			for key: String in ["speed", "separation", "right_turns_only"]:
				t.check(causes[id].has(key), "%s needs %s" % [id, key])


func test_mission_runs_from_start_to_finish(t: Node) -> void:
	var mission := Mission.new("test_arena")
	var ended := [false]
	mission.finished.connect(func() -> void: ended[0] = true)
	mission.tick(100.0, mission.target())
	t.check(mission.index == 0, "time alone should not finish a kill objective")
	for i in 60:
		mission.add_kill()
	t.check(mission.index == 1, "60 kills should finish the first objective")
	mission.tick(50.0, Vector2(-29, 29))
	t.check(mission.progress == 0.0, "standing outside the circle should not count")
	for i in 61 * 60:
		mission.tick(TICK, mission.target())
	t.check(ended[0] and mission.done, "holding both circles should end the mission")


func test_grid_matches_checking_everyone(t: Node) -> void:
	seed(11)
	var swarm := Swarm.new(30.0)
	for i in 300:
		swarm.spawn("follower", Vector2(randf_range(-30, 30), randf_range(-30, 30)))
	for round_number in 40:
		var center := Vector2(randf_range(-30, 30), randf_range(-30, 30))
		var radius := randf_range(0.5, 9.0)
		var brute := 0
		for i in swarm.count:
			if swarm.position_of(i).distance_to(center) <= radius:
				brute += 1
		t.check(swarm.query_circle(center, radius).size() == brute, "grid and brute force differ")
	swarm.free()


func test_swarm_damage(t: Node) -> void:
	var swarm := Swarm.new(30.0)
	var popped := [0]
	swarm.killed.connect(func(_at: Vector2) -> void: popped[0] += 1)
	for z: float in [3.0, 5.0, 7.0]:
		swarm.spawn("follower", Vector2(0, z))
	var stop := swarm.damage_ray(Vector2.ZERO, Vector2(0, 1), 18, 25, 0, 1)
	t.check(popped[0] == 1 and is_equal_approx(stop.y, 3.0), "one nail should stop at the first zombie")
	swarm.damage_ray(Vector2.ZERO, Vector2(0, 1), 18, 25, 0, 5)
	t.check(swarm.count == 0, "a piercing shot should reach the rest")
	swarm.spawn("follower", Vector2(0, 2))
	swarm.spawn("follower", Vector2(0, -2))
	t.check(swarm.damage_arc(Vector2.ZERO, Vector2(0, 1), 120, 3, 60, 0) == 1, "the swing should miss behind Chad")
	swarm.free()


func test_only_right_turns(t: Node) -> void:
	var swarm := Swarm.new(30.0)
	swarm.cause = CauseDirector.row("abolish_left_turns")
	swarm.spawn("follower", Vector2(0, 0))
	# It starts facing +Z. East is on its left, so it must go the long way round.
	var last := Vector2(0, 1)
	var turned := 0.0
	for i in 120:
		var before := swarm.position_of(0)
		swarm.step(TICK, Vector2(25, 0))
		var moved := (swarm.position_of(0) - before)
		if moved.length() > 0.005:
			turned += last.angle_to(moved)
			last = moved.normalized()
	t.check(turned > 0.0, "it should turn clockwise, got %.2f" % turned)
	swarm.free()


func test_crowd_moves(t: Node) -> void:
	var swarm := Swarm.new(30.0)
	swarm.spawn("follower", Vector2(0, 20))
	for i in 60:
		swarm.step(TICK, Vector2.ZERO)
	t.check(swarm._clip[0] == CrowdLook.Clip.RUN, "a zombie far away should run")
	swarm.cause = CauseDirector.row("ban_running")
	for i in 90:
		swarm.step(TICK, Vector2.ZERO)
	t.check(swarm._clip[0] == CrowdLook.Clip.WALK, "BAN RUNNING should make it walk")
	for i in 900:
		swarm.step(TICK, Vector2.ZERO)
	t.check(swarm._clip[0] == CrowdLook.Clip.ATTACK, "a zombie next to Chad should attack")
	swarm.free()


func test_crowd_stops_at_arms_length(t: Node) -> void:
	for id: String in ["", "end_personal_space"]:
		var swarm := Swarm.new(30.0)
		swarm.cause = CauseDirector.row(id) if id else {}
		seed(3)
		for i in 150:
			swarm.spawn("follower", Vector2.from_angle(randf() * TAU) * randf_range(8, 20))
		var touches := [0]
		swarm.touched_player.connect(func(_damage: float) -> void: touches[0] += 1)
		for i in 900:
			swarm.step(TICK, Vector2.ZERO)
		var closest := INF
		var gaps := 0.0
		for i in swarm.count:
			closest = minf(closest, swarm.position_of(i).length())
			var near := INF
			for k in swarm.count:
				if k != i:
					near = minf(near, swarm.position_of(i).distance_to(swarm.position_of(k)))
			gaps += near / swarm.count
		var in_swing := swarm.query_circle(Vector2.ZERO, 3.0 + Swarm.BODY).size()
		print("  %s: closest %.2f m, neighbour gap %.2f m, %d in swing range" % [id, closest, gaps, in_swing])
		var arm := Swarm.ARM * (1.0 if id == "" else Swarm.CLOSEST)
		t.check(closest > arm - 0.01, "nobody should stand on the hero, got %.2f" % closest)
		t.check(touches[0] > 0, "the front row should still hurt")
		t.check(gaps > 0.45 if id == "" else true, "the crowd should not pile up, got %.2f" % gaps)
		t.check(in_swing >= 15, "a heavy swing should still have a crowd to hit, got %d" % in_swing)
		# A dodge of 4 m in a quarter second pushes through instead of getting stuck.
		for i in 15:
			swarm.step(TICK, Vector2(0, 4.0 * (i + 1) / 15.0))
		t.check(swarm.query_circle(Vector2(0, 4), arm - 0.01).is_empty(), "a dodge should shove the crowd aside")
		swarm.free()


func test_crowd_art_fits_together(t: Node) -> void:
	for mesh: Mesh in [CrowdLook.mesh(), CrowdLook.citizen_mesh()]:
		_check_art(t, mesh)


func test_crowd_frames_hold_no_copies(t: Node) -> void:
	for file: String in ["crowd_frames.res", "citizen_frames.res"]:
		var frames: CrowdFrames = load(CrowdLook.MODELS + file)
		var places := frames.positions.get_height()
		t.check(places < frames.line.size() * 0.5, "%s should store each place once" % file)
		var shown: Image = CrowdFrames.textures(CrowdLook.MODELS + file)[0].get_image()
		for point: int in [0, 700, 2511]:
			t.check(shown.get_pixel(point, 90).is_equal_approx(frames.positions.get_pixel(90, frames.line[point])), "point %d of %s is in the wrong place" % [point, file])


func _check_art(t: Node, mesh: Mesh) -> void:
	var material := mesh.surface_get_material(0) as ShaderMaterial
	var points: int = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	var body := CrowdLook.CLIPS[-1].x + CrowdLook.CLIPS[-1].y
	t.check(body == CrowdLook.BODY_FRAMES, "the women's frames should start after the men's")
	var frames := body * 2
	for map: String in ["positions", "normals"]:
		var picture: Texture2D = material.get_shader_parameter(map)
		t.check(picture.get_size() == Vector2(points, frames), "%s should hold every point of every frame" % map)
