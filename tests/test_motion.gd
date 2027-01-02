extends RefCounted
## How bodies move: footsteps, weight, hit reactions and ragdolls.

const TICK := 1.0 / 60.0


func _feet() -> Footwork:
	var feet := Footwork.new()
	for side in 2:
		feet.feet[side].home = Vector3(0.18 if side == 0 else -0.18, 0.1, 0)
		feet.feet[side].toe = Vector3(0, -0.06, 0.13)
	return feet


func test_planted_feet_never_slide(t: Node) -> void:
	for speed: float in [1.0, 3.0, 6.0, 12.0]:
		var feet := _feet()
		var at := Vector3.ZERO
		var was := [Vector3.ZERO, Vector3.ZERO]
		var held := [false, false]
		var worst := 0.0
		var steps := 0
		for i in 180:
			# He runs in a wide curve while turning on the spot, which used to make the feet skate.
			var velocity := Vector2.from_angle(i * 0.01) * speed
			at += Vector3(velocity.x, 0, velocity.y) * TICK
			feet.step(TICK, Transform3D(Basis(Vector3.UP, i * 0.02), at), i * 0.02, velocity, false, 0.0)
			for side in 2:
				var foot := feet.feet[side]
				if foot.planted and held[side]:
					worst = maxf(worst, foot.at.distance_to(was[side]))
				elif foot.planted:
					steps += 1
				held[side] = foot.planted
				was[side] = foot.at
		t.check(worst < 0.001, "at %.0f m/s a planted foot slid %.3f m" % [speed, worst])
		t.check(steps >= 4, "at %.0f m/s he should keep stepping, got %d steps" % [speed, steps])


func test_steps_stretch_with_speed(t: Node) -> void:
	t.check(Footwork.stride(6.0) > Footwork.stride(2.0) * 1.5, "faster should mean longer steps")
	t.check(Footwork.contact(1.0) > 0.5 and Footwork.contact(6.0) < 0.5, "slow is a walk, fast is a run")


func test_feet_and_hero_follow_a_slope(t: Node) -> void:
	# A plane that climbs 0.3 m per metre along x.
	var heights := PackedFloat32Array()
	for z in 21:
		for x in 21:
			heights.append((x - 10) * 0.3)
	Ground.set_heights(10.0, 1.0, heights)
	var feet := _feet()
	for i in 30:
		feet.step(TICK, Transform3D(Basis.IDENTITY, Vector3(2, 0.6, 0)), 0.0, Vector2.ZERO, false, 0.0)
	var wanted := Vector3(-0.3, 1, 0).normalized()
	for foot in feet.feet:
		t.check(absf(foot.at.y - foot.at.x * 0.3) < 0.001, "a foot should stand on the slope")
		t.check(foot.ankle.basis.y.angle_to(wanted) < 0.02, "a foot should lie flat on the slope")
	var stood := SwarmView.place(Vector2(1, 0), Vector2(0, 1))
	t.check(absf(stood.origin.y - 0.3) < 0.001 and stood.basis.y.angle_to(wanted) < 0.02, "a zombie should stand on the slope")
	Ground.clear()
	t.check(Ground.height(Vector2(5, 5)) == 0.0, "the ground should be flat again")


func test_a_dodge_crouches_hangs_and_lands(t: Node) -> void:
	var weight := BodyWeight.new()
	weight.jump()
	var lowest := 0.0
	var high := 0
	var ticks := 0
	for i in 90:
		weight.step(TICK, Vector2.ZERO)
		lowest = maxf(lowest, weight.crouch.value.y)
		high += 1 if weight.height > BodyWeight.HOP * 0.8 else 0
		ticks += 1 if weight.airborne() else 0
	t.check(lowest > 0.1, "the knees should bend to take the landing, got %.2f m" % lowest)
	t.check(high * 2 > ticks, "he should hang: over half of %d ticks near the top, got %d" % [ticks, high])
	t.check(weight.height == 0.0 and absf(weight.crouch.value.y) < 0.01, "he should stand up again")


func test_hits_bend_and_new_moves_blend(t: Node) -> void:
	var motion := CrowdMotion.new(2)
	var still := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	var phase := PackedFloat32Array([0.5, 0.5])
	motion.hit(0, Vector2(6, 0))
	motion.step(TICK, 2, still, PackedInt32Array([0, 2]), phase)
	t.check(motion.fade[0] == 0.0 and motion.fade[1] == 1.0, "only a new move should start a blend")
	var most := 0.0
	for i in 120:
		motion.step(TICK, 2, still, PackedInt32Array([0, 2]), phase)
		most = maxf(most, motion.bend[0].x)
	t.check(most > 0.1, "a hit should bend the body, got %.2f" % most)
	t.check(motion.bend[0].length() < 0.01 and motion.fade[1] == 0.0, "both should settle")


func test_ragdoll_holds_together_and_rests(t: Node) -> void:
	var joints: CrowdJoints = load("res://assets/models/crowd_joints.res")
	t.check(joints.joints.size() == CrowdLook.BODY_FRAMES * Ragdoll.JOINTS, "every baked frame needs its joints")
	for frame: int in [0, 20, 45, 60]:
		for push: Vector3 in [Vector3(1, 2, 0), Vector3(-6, 5, 6)]:
			var body := Ragdoll.new()
			var start := joints.of(frame, 0.3)
			body.start(start, push)
			var same := body.moves()
			t.check(same.all(func(m: Transform3D) -> bool: return m.is_equal_approx(Transform3D.IDENTITY)), "a body must start in the pose it was hit in")
			for i in 150:
				body.step(TICK)
			var worst := 0.0
			for part in range(3, Ragdoll.PARTS):
				var a := Ragdoll.PART_FROM[part]
				var b := Ragdoll.PART_TO[part]
				worst = maxf(worst, absf(body.at[a].distance_to(body.at[b]) / start[a].distance_to(start[b]) - 1.0))
			t.check(worst < 0.12, "limbs stretched by %.0f%%" % (worst * 100))
			for at in body.at:
				t.check(at.is_finite() and at.y > -0.01, "a joint went through the floor: %s" % at)
			t.check(body.at[Ragdoll.Joint.NECK].y < 0.7, "it should be lying down, neck at %.2f m" % body.at[0].y)


func test_every_felled_zombie_pops_once(t: Node) -> void:
	Settings.gore = Settings.Blood.OFF
	var swarm := Swarm.new()
	t.add_child(swarm)
	var counts := [0, 0]
	swarm.killed.connect(func(_at: Vector2) -> void: counts[0] += 1)
	swarm.popped.connect(func(_at: Vector3) -> void: counts[1] += 1)
	for i in 20:
		swarm.spawn("follower", Vector2(3 + i * 0.4, 0))
	swarm.step(TICK, Vector2.ZERO)
	swarm.damage_arc(Vector2.ZERO, Vector2(1, 0), 360.0, 20.0, 999.0, 10.0)
	t.check(counts[0] == 20 and counts[1] == 20 - Fallen.MOST_MOVING, "20 kills should leave %d falling, got %s" % [Fallen.MOST_MOVING, counts])
	for i in 120:
		swarm.step(TICK, Vector2.ZERO)
	t.check(counts[1] == 20, "every body should pop once, got %d" % counts[1])
	Settings.gore = Settings.Blood.RED
	swarm.queue_free()


func test_citizens_do_not_take_the_zombies_material(t: Node) -> void:
	var swarm := Swarm.new()
	t.add_child(swarm)
	t.add_child(Citizens.new(swarm))
	var view: SwarmView = swarm.find_children("*", "SwarmView", true, false)[0]
	var paint: ShaderMaterial = view.multimesh.mesh.surface_get_material(0)
	t.check(paint.get_shader_parameter("falls") != null, "without the picture of falls, knocked-out zombies are crushed flat")
	t.get_child(-1).queue_free()
	swarm.queue_free()


func test_chad_falls_over(t: Node) -> void:
	var body := HeroBody.new()
	t.add_child(body)
	await t.get_tree().process_frame
	body.fall(Vector2(0, -5))
	for i in 150:
		await t.get_tree().process_frame
	var skeleton := body.ik.skeleton
	var seen := [0.0, 0.0]
	skeleton.skeleton_updated.connect(func() -> void:
		seen[0] = skeleton.get_bone_global_pose(skeleton.find_bone("Head")).origin.y
		seen[1] = skeleton.get_bone_global_pose(skeleton.find_bone("LeftHand")).origin.distance_to(body.ik.targets["LeftHand"].position))
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check(seen[0] < 0.6, "his head should be near the floor, got %.2f m" % seen[0])
	t.check(seen[1] < 0.08, "his arm should follow the ragdoll, off by %.2f m" % seen[1])
	body.queue_free()


func test_moves_start_and_end_at_rest(t: Node) -> void:
	var act := Act.new()
	act.start("no such move")
	t.check(act.now == "", "an unknown move should do nothing")
	for move: String in Act.MOVES:
		act.start(move)
		var moved := 0.0
		for i in 90:
			act.step(TICK)
			moved = maxf(moved, act.spine.length() + absf(act.spin) + absf(act.tumble))
			t.check(act.hand.length() < 2.0 and act.drop < 0.6 and act.hop < 0.5, "%s goes too far" % move)
		t.check(moved > 0.1, "%s should move the body" % move)
		t.check(act.now == "" and act.whole_body().is_equal_approx(Transform3D.IDENTITY) and act.spine == Vector3.ZERO
			and act.hand.w + act.left.w + act.right.w == 0.0, "%s should end at rest" % move)


func test_a_move_never_jumps(t: Node) -> void:
	# Also when one move cuts another short, as with a row of kicks.
	var act := Act.new()
	var was := Transform3D.IDENTITY
	var bent := Vector3.ZERO
	var moves: Array = Act.MOVES.keys()
	for i in 1200:
		if i % 13 == 0:
			act.start(moves[(i / 13) % moves.size()])
		act.step(TICK)
		var body := act.whole_body()
		t.check(body.basis.get_rotation_quaternion().angle_to(was.basis.get_rotation_quaternion()) < 0.75, "%s spins too far in one tick" % act.now)
		t.check(act.spine.distance_to(bent) < 0.6, "%s bends too far in one tick" % act.now)
		was = body
		bent = act.spine


func test_heroes_each_move_their_own_way(t: Node) -> void:
	var seen := {}
	for hero: String in Player.SCULPTED:
		var style := HeroStyle.of(hero)
		t.check(HeroStyle.STYLES.has(hero) and style.size() == HeroStyle.USUAL.size(), "%s needs a style, with no misspelt entries" % hero)
		t.check(Act.MOVES.has(style["dodge"]), "%s dodges with an unknown move" % hero)
		seen[[style["stride"], style["lift"], style["bounce"]]] = true
	t.check(seen.size() == Player.SCULPTED.size(), "no two heroes should walk alike")


func test_zombies_turn_and_limp(t: Node) -> void:
	var facing := Vector2(0, 1)
	var first := CrowdMotion.face(facing, Vector2(0, -3), TICK)
	t.check(absf(facing.angle_to(first)) < 0.3, "a zombie should not snap round")
	for i in 60:
		facing = CrowdMotion.face(facing, Vector2(0.1, -3), TICK)
	t.check(absf(facing.angle_to(Vector2(0.1, -3))) < 0.03 and is_equal_approx(facing.length(), 1.0), "a zombie should get all the way round")
	var limps := 0
	for i in 100:
		limps += 1 if CrowdMotion.limp(i / 100.0) != 0.0 else 0
	t.check(limps > 30 and limps < 80, "some should limp and some not, got %d of 100" % limps)
