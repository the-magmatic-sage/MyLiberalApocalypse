extends RefCounted
## Blood and torn limbs: what comes off, that pieces stay whole, and that it can be turned off.

const TICK := 1.0 / 60.0


func test_what_a_hit_tears_off(t: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen := 0
	for n in 300:
		t.check(Wounds.cuts(Wounds.Kind.HEADSHOT, 0.0, 1.0, true, 0, rng) == Wounds.HEAD, "a critical kill takes the head")
		var left := Wounds.cuts(Wounds.Kind.SHOT, 0.4, 1.0, true, 0, rng)
		t.check(left & (Wounds.HEAD | Wounds.R_ARM | Wounds.R_FOREARM | Wounds.R_LEG | Wounds.R_SHIN) == 0, "a shot on the left only takes left limbs")
		var alive := Wounds.cuts(Wounds.Kind.SHOT, -0.4, 9.0, false, 0, rng)
		t.check(alive & ~(Wounds.R_ARM | Wounds.R_FOREARM) == 0, "a living zombie only loses the arm that was hit")
		t.check(Wounds.cuts(Wounds.Kind.BLAST, 0.0, 9.0, true, Wounds.EVERYTHING, rng) == 0, "what is gone cannot come off again")
		seen |= left
	t.check(seen == Wounds.L_ARM | Wounds.L_FOREARM | Wounds.L_LEG | Wounds.L_SHIN, "every left limb should come off sometimes, got %d" % seen)


func test_torn_pieces_fly_off_whole(t: Node) -> void:
	var joints: CrowdJoints = load("res://assets/models/crowd_joints.res")
	for cuts: int in [Wounds.HEAD, Wounds.L_ARM, Wounds.R_FOREARM | Wounds.L_SHIN, Wounds.HEAD | Wounds.R_LEG | Wounds.R_SHIN | Wounds.L_ARM]:
		var body := Ragdoll.new()
		var start := joints.of(20, 0.3)
		body.start(start, Vector3(5, 3, 0), Vector3.ZERO, cuts)
		t.check(body.moves().all(func(m: Transform3D) -> bool: return m.is_equal_approx(Transform3D.IDENTITY)), "a torn body must start in the pose it was hit in")
		for i in 150:
			body.step(TICK)
			body.moves()
		for part in range(2, Ragdoll.PARTS):
			if cuts & (1 << part):
				var away := body.stump(part, true).distance_to(body.stump(part, false))
				t.check(away > 0.15, "part %d should have left the body, but is %.2f m away" % [part, away])
		for move in body.moves():
			t.check(move.is_finite() and absf(move.basis.determinant() - 1.0) < 0.01, "a piece was bent out of shape")


func test_bodies_lie_then_go(t: Node) -> void:
	var was := Settings.gore
	for mode: Settings.Blood in [Settings.Blood.RED, Settings.Blood.OFF]:
		Settings.gore = mode
		var swarm := Swarm.new()
		t.add_child(swarm)
		var fallen := swarm._casualties.fallen
		var pops := [0]
		swarm.popped.connect(func(_at: Vector3) -> void: pops[0] += 1)
		for i in 5:
			swarm.spawn("follower", Vector2(3 + i, 0))
		swarm.damage_arc(Vector2.ZERO, Vector2(1, 0), 360.0, 20.0, 999.0, 10.0, Wounds.Kind.BLAST)
		for i in 180:
			swarm.step(TICK, Vector2.ZERO)
		var torn := fallen.cuts[0]
		if mode == Settings.Blood.OFF:
			t.check(pops[0] == 5 and fallen.count() == 0 and torn == 0, "with gore off they pop like toys, whole")
		else:
			t.check(pops[0] == 0 and fallen.count() == 5 and torn > 0, "with gore on they lie there in pieces")
			for i in 480:
				swarm.step(TICK, Vector2.ZERO)
			t.check(fallen.count() == 0, "bodies should sink away")
		swarm.queue_free()
	Settings.gore = was


func test_an_arm_comes_off_and_it_walks_on(t: Node) -> void:
	var was := Settings.gore
	Settings.gore = Settings.Blood.RED
	var swarm := Swarm.new()
	t.add_child(swarm)
	for i in 40:
		swarm.spawn("follower", Vector2(5, 1.5 * i - 29))
		swarm.damage_ray(Vector2(0, 1.5 * i - 29 + 0.35), Vector2(1, 0), 9.0, 1.0, 1.0, 1)
	var lost := 0
	for i in swarm.count:
		lost += 1 if swarm._motion.lost[i] else 0
	t.check(swarm.count == 40 and lost > 5 and lost < 30, "some of 40 should walk on without an arm, got %d" % lost)
	t.check(swarm._casualties.fallen.count() > 0, "the arms should fly off")
	swarm.step(TICK, Vector2.ZERO)
	swarm.queue_free()
	Settings.gore = was
