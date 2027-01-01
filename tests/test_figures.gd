extends RefCounted
## Skeletons and full-body IK.

const RIGS: Array[String] = ["res://assets/models/chad.glb", "res://tools/rigs/zombie_rig.glb",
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


func test_chad_keeps_both_hands_on_the_gun(t: Node) -> void:
	var body := HeroBody.new()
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
	t.check(worst[0] < 0.03, "a hand left the gun by %.3f m" % worst[0])
	t.check(worst[1] < 0.06, "a foot missed its step by %.3f m" % worst[1])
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
	var body := HeroBody.new()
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
	t.check(worst < 0.005, "cloth went %.3f m into his body" % worst)
	var far := 0.0
	for point in cloth._now:
		t.check(point.is_finite(), "a cloth point is lost")
		far = maxf(far, point.distance_to(body.global_position))
	t.check(far < 1.6, "the cloth reaches %.2f m from him" % far)
	body.queue_free()
