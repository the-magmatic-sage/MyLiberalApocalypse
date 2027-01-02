extends RefCounted
## Skeletons and full-body IK.

const RIGS: Array[String] = ["res://assets/models/chad.glb", "res://assets/models/dot.glb",
	"res://assets/models/mark.glb", "res://assets/models/roxy.glb", "res://assets/models/aleika.glb",
	"res://assets/models/red.glb", "res://tools/rigs/zombie_rig.glb",
	"res://tools/rigs/citizen_man.glb", "res://tools/rigs/citizen_woman.glb"]


func test_every_rig_solves_full_body_ik(t: Node) -> void:
	for path in RIGS:
		var figure: Node3D = load(path).instantiate()
		t.add_child(figure)
		var skeleton: Skeleton3D = figure.find_children("*", "Skeleton3D", true, false)[0]
		t.check(FullBodyIK.missing_bones(skeleton).is_empty(), "%s lacks %s" % [path, FullBodyIK.missing_bones(skeleton)])
		var ik := FullBodyIK.attach(skeleton)
		var wanted := {"LeftHand": Vector3(0.35, 1.5, 0.3), "RightHand": Vector3(-0.35, 1.2, 0.25),
			"LeftFoot": Vector3(0.2, 0.3, 0.25), "RightFoot": Vector3(-0.2, 0.15, -0.1)}
		for end: String in wanted:
			ik.targets[end].position = wanted[end]
		var seen := {}
		skeleton.skeleton_updated.connect(func() -> void:
			for end: String in wanted:
				seen[end] = skeleton.get_bone_global_pose(skeleton.find_bone(end)).origin)
		for i in 3:
			await t.get_tree().process_frame
		for end: String in wanted:
			t.check(seen.has(end) and seen[end].distance_to(wanted[end]) < 0.02,
				"%s of %s should reach its target, got %s" % [end, path.get_file(), seen.get(end)])
		figure.queue_free()


func test_heroes_keep_both_hands_on_the_gun(t: Node) -> void:
	for id in Player.SCULPTED:
		await _check_hands(t, id)


func _check_hands(t: Node, id: String) -> void:
	var body := HeroBody.new()
	body.model = "res://assets/models/%s.glb" % id
	t.add_child(body)
	var skeleton := body.ik.skeleton
	var worst := [0.0, 0.0]
	skeleton.skeleton_updated.connect(func() -> void:
		for hand in FullBodyIK.HANDS:
			var at := skeleton.get_bone_global_pose(skeleton.find_bone(hand)).origin
			worst[0] = maxf(worst[0], at.distance_to(body.ik.targets[hand].position))
		for foot in FullBodyIK.FEET:
			var at := skeleton.get_bone_global_pose(skeleton.find_bone(foot)).origin
			worst[1] = maxf(worst[1], at.distance_to(body.ik.targets[foot].position)))
	for i in 90:
		body.velocity = Vector2.from_angle(i * 0.07) * 5.0
		if i == 40:
			body.kick()
		if i == 60:
			body.swing()
		await t.get_tree().process_frame
	t.check(worst[0] < 0.03, "%s: a hand left the gun by %.3f m" % [id, worst[0]])
	t.check(worst[1] < 0.06, "%s: a foot missed its step by %.3f m" % [id, worst[1]])
	body.queue_free()


func test_switching_hero_switches_the_model(t: Node) -> void:
	var player := Player.new()
	t.add_child(player)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for id: String in Db.table("characters").keys() + ["chad"]:
		player.become(id)
		await t.get_tree().process_frame
		t.check((player.body != null) == (id in Player.SCULPTED), "%s has the wrong kind of body" % id)
		var bodies := player.find_children("*", "HeroBody", true, false).size()
		t.check(bodies == (1 if player.body else 0), "%s left %d sculpted bodies behind" % [id, bodies])
	player.queue_free()


func test_every_hero_is_right_handed(t: Node) -> void:
	var player := Player.new()
	t.add_child(player)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for id: String in Db.table("characters"):
		player.become(id)
		for i in 3:
			await t.get_tree().process_frame
		var at := player.muzzle()
		t.check(at.x < -0.05 and at.x > -0.5, "%s should hold the gun on the right, got x %.2f" % [id, at.x])
		t.check(at.y > 0.6 and at.y < 1.5, "%s should fire from the front of the gun, got %.2f m ahead" % [id, at.y])
		if player.body:
			var hands := player.body.ik.targets
			t.check(hands["RightHand"].position.z < hands["LeftHand"].position.z, "%s should have the right hand on the trigger" % id)
	player.queue_free()


func test_wrist_twist_is_shared_with_the_forearm(t: Node) -> void:
	var half := ForearmTwist.roll(Quaternion(Vector3.UP, 1.2) * Quaternion(Vector3.RIGHT, 0.4), Vector3.UP)
	t.check(absf(half.get_angle() - 1.2) < 0.15, "a roll of 1.2 should be read as %.2f" % half.get_angle())
	var body := HeroBody.new()
	t.add_child(body)
	var skeleton := body.ik.skeleton
	var shared := [0.0]
	skeleton.skeleton_updated.connect(func() -> void:
		shared[0] = skeleton.get_bone_pose_rotation(skeleton.find_bone("LeftLowerArmTwist")).get_angle())
	for i in 5:
		await t.get_tree().process_frame
	for side: String in ["Left", "Right"]:
		t.check(skeleton.find_bone(side + "LowerArmTwist") >= 0, "%s forearm has no twist bone" % side)
	t.check(shared[0] > 0.1, "the forearm should share the turn of the hand, got %.2f" % shared[0])
	body.queue_free()


func test_cloth_stays_outside_the_body(t: Node) -> void:
	for id: String in HeroCloth.CUTS:
		await _check_cloth(t, id)


func _check_cloth(t: Node, id: String) -> void:
	var body := HeroBody.new()
	body.model = "res://assets/models/%s.glb" % id
	t.add_child(body)
	var cloth: HeroCloth = body.get_children().filter(func(node: Node) -> bool: return node is HeroCloth)[0]
	var worst := 0.0
	for i in 150:
		body.velocity = Vector2.from_angle(i * 0.05) * 5.5
		body.position += Vector3(body.velocity.x, 0, body.velocity.y) / 60.0
		body.rotation.y = sin(i * 0.2)
		if i == 100:
			body.position.x += 30.0  # A jump must not leave the cloth behind.
		await t.get_tree().process_frame
		worst = maxf(worst, cloth.deepest())
	t.check(worst < 0.005, "%s: cloth went %.3f m into the body" % [id, worst])
	var far := 0.0
	for point in cloth._now:
		t.check(point.is_finite(), "a cloth point is lost")
		far = maxf(far, point.distance_to(body.global_position))
	t.check(far < 1.6, "%s: the cloth reaches %.2f m away" % [id, far])
	body.queue_free()


func test_faces_move_and_settle_again(t: Node) -> void:
	for id in Player.SCULPTED:
		var body := HeroBody.new()
		body.model = "res://assets/models/%s.glb" % id
		t.add_child(body)
		var skeleton := body.ik.skeleton
		for bone: String in ["Jaw", "LeftBrow", "RightBrow"]:
			t.check(skeleton.find_bone(bone) >= 0, "%s has no %s bone" % [id, bone])
		t.check(HeroLook.LOOKS.has(id) and HeroFace.HABITS.has(id), "%s needs a look and a habit" % id)
		body.face.habit()
		body.face._next_blink = 9.0
		for i in 60:
			body.face._process(1.0 / 60.0)
		var moved := 0.0
		for key: String in ["left_brow", "right_brow", "frown", "open", "smile"]:
			moved = maxf(moved, absf(body.face.now[key]))
		t.check(moved > 0.4, "%s hardly moves their face when idle: %.2f" % [id, moved])
		if id == "chad":
			var left := skeleton.get_bone_pose_position(skeleton.find_bone("LeftBrow")).y - skeleton.get_bone_rest(skeleton.find_bone("LeftBrow")).origin.y
			var right := skeleton.get_bone_pose_position(skeleton.find_bone("RightBrow")).y - skeleton.get_bone_rest(skeleton.find_bone("RightBrow")).origin.y
			t.check(left > 0.01 and right < 0.0, "Chad should raise only his left eyebrow")
		body.face._hold = 0.0
		body.face._next_habit = 9.0
		for i in 120:
			body.face._process(1.0 / 60.0)
		t.check(absf(body.face.now["open"]) < 0.02 and absf(body.face.now["left_brow"]) < 0.02, "%s does not go back to a calm face" % id)
		body.queue_free()


func test_drawn_eyes_fit_the_sculpted_sockets(t: Node) -> void:
	var source := FileAccess.get_file_as_string("res://tools/sculpt/heroes.py")
	var finder := RegEx.create_from_string("eye=\\(([\\d.]+), ([\\d.]+)\\), tilt=(-?\\d+)")
	for hero: String in HeroLook.LOOKS:
		var look: Dictionary = HeroLook.LOOKS[hero]
		var made := finder.search(source, source.find("def %s(" % hero))
		if look.has("eye"):
			t.check(made != null, "%s has no eye sockets in heroes.py" % hero)
			var shape := Vector2(made.get_string(1).to_float(), made.get_string(2).to_float())
			t.check(shape.is_equal_approx(look["eye"]), "%s: sockets are %s, eyes %s" % [hero, shape, look["eye"]])
			t.check(is_equal_approx(made.get_string(3).to_float(), look["tilt"]), "%s: the sockets tilt by another angle" % hero)


func test_hero_pictures_stay_small(t: Node) -> void:
	for hero: String in HeroLook.LOOKS:
		var bumps: Texture2D = load("res://assets/models/%s_1.png" % hero)
		t.check(bumps.get_width() <= 512, "%s's bump picture is %d wide, 512 is enough" % [hero, bumps.get_width()])


func test_chad_grins_scowls_and_shouts(t: Node) -> void:
	var body := HeroBody.new()
	t.add_child(body)
	var mouth := body.look.faces
	t.check(mouth != null, "Chad should have a real mouth")
	for face: Array in [[HeroFace.NEUTRAL, 0.0, 0.0], [HeroFace.SHOUT, 0.0, 1.0], [HeroFace.SHOOT, 0.7, 0.0]]:
		body.face.show_face(face[0], 9.0)
		for i in 120:
			body.face._process(1.0 / 60.0)
		t.check(absf(mouth.get("blend_shapes/calm") - face[1]) < 0.15, "calm should be near %.1f, got %.2f" % [face[1], mouth.get("blend_shapes/calm")])
		t.check(absf(mouth.get("blend_shapes/shout") - face[2]) < 0.1, "shout should be near %.1f, got %.2f" % [face[2], mouth.get("blend_shapes/shout")])
	body.queue_free()


func test_tools_on_the_belt_swing_and_hang_down_again(t: Node) -> void:
	var body := HeroBody.new()
	t.add_child(body)
	var springs: Swinging = body.find_children("*", "Swinging", true, false)[0]
	t.check(springs.setting_count == 3, "the hammer and two pouches should swing, got %d" % springs.setting_count)
	var belt := springs.get_skeleton()
	var hammer := belt.find_bone("Phys_Hammer_01")
	var swing := [0.0]
	springs.modification_processed.connect(func() -> void:
		swing[0] = belt.get_bone_pose_rotation(hammer).angle_to(belt.get_bone_rest(hammer).basis.get_rotation_quaternion()))
	var most := 0.0
	for i in 90:
		body.velocity = Vector2(0, 5.5 if i % 40 < 20 else -5.5)
		body.position.z += body.velocity.y / 60.0
		await t.get_tree().process_frame
		most = maxf(most, swing[0])
	t.check(most > 0.03 and most < 1.6, "the hammer should swing a little, got %.2f" % most)
	body.velocity = Vector2.ZERO
	for i in 180:
		await t.get_tree().process_frame
	t.check(swing[0] < 0.35, "the hammer should hang down again, got %.2f" % swing[0])
	body.queue_free()


func test_marks_hood_and_cords_swing_and_take_the_locker_colour(t: Node) -> void:
	var body := HeroBody.new()
	body.model = "res://assets/models/mark.glb"
	t.add_child(body)
	var springs: Swinging = body.find_children("*", "Swinging", true, false)[0]
	t.check(springs.setting_count == 3, "the hood and two cords should swing, got %d" % springs.setting_count)
	var hood := springs.get_skeleton()
	var bone := hood.find_bone("Phys_Hood_02")
	var swing := [0.0]
	springs.modification_processed.connect(func() -> void:
		swing[0] = hood.get_bone_pose_rotation(bone).angle_to(hood.get_bone_rest(bone).basis.get_rotation_quaternion()))
	var most := 0.0
	for i in 90:
		body.velocity = Vector2(0, 5.5 if i % 40 < 20 else -5.5)
		body.position.z += body.velocity.y / 60.0
		await t.get_tree().process_frame
		most = maxf(most, swing[0])
	t.check(most > 0.01 and most < 0.9, "the hood should swing a little, got %.2f" % most)
	var cloth: MeshInstance3D = body.find_children("OwnChest", "", true, false)[0]
	body.look.dye({"main": "d8342c"})
	t.check(cloth.material_override != null, "the hood should take the colour of the hoodie")
	body.queue_free()
