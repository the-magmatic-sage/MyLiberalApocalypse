extends RefCounted
## Walls, mascots, both bosses and checkpoints of Pleasant Acres. The whole mission is played by tools/playbot/.

const TICK := 1.0 / 60.0


func test_zombies_walk_around_walls(t: Node) -> void:
	var swarm := Swarm.new(30.0)
	swarm.nav.block(Rect2(-8, 0, 16, 2), Nav.Kind.TALL)
	swarm.spawn("follower", Vector2(0, 8))
	t.check(swarm.damage_ray(Vector2(0, -5), Vector2(0, 1), 18, 1000, 0, 1).y < 1.0 and swarm.count == 1, "a wall should stop shots")
	var inside := false
	for i in 900:
		swarm.step(TICK, Vector2(0, -5))
		inside = inside or not swarm.nav.is_open(swarm.position_of(0))
	t.check(not inside, "nobody should walk into a wall")
	t.check(swarm.position_of(0).distance_to(Vector2(0, -5)) < 2.0, "the zombie should find its way around")
	swarm.free()


func test_every_objective_can_be_reached(t: Node) -> void:
	var game := await _game(t)
	var row: Dictionary = game.mission.row
	var nav := game.swarm.nav
	nav.reach = 1000
	nav._goal = -1
	nav._working = false
	nav.follow(Vector2(row["start"][0], row["start"][1]), 1 << 20)
	for goal: Dictionary in row["objectives"]:
		var at := Vector2(goal["at"][0], goal["at"][1])
		t.check(nav.is_open(at) and nav.is_reachable(at), "%s should be reachable on foot" % goal["text"])
	await _end(t, game)


func test_a_mascot_cannot_be_rushed(t: Node) -> void:
	var game := await _game(t)
	var mascot := game.stage.mascot
	var rules: Dictionary = game.mission.row["mascots"]
	for i in 600:
		mascot.step(TICK, Vector2.ZERO)
	t.check(mascot.phase == Mascot.Phase.ASLEEP, "nothing should happen while the hero is far away")
	var seconds := 0.0
	while game.mission.index == 0 and seconds < 200.0:
		mascot.step(TICK, mascot.at)
		mascot.take_hit(1e6)
		seconds += TICK
	var least := float(rules["layers"]) * float(rules["shield_seconds"])
	t.check(seconds >= least - 0.1 and seconds < least + 1.0, "endless damage should still take %.0f s, took %.1f" % [least, seconds])
	t.check(game.mission.index == 1 and game.has_checkpoint(), "a flat mascot should move the mission on")
	await _end(t, game)


func test_planters_stun_larry(t: Node) -> void:
	var game := await _game(t, 2)
	var larry := game.stage.boss as Larry
	t.check(larry != null, "stepping on the green should start the fight")
	larry.at = Vector2(0, 11)
	var before := larry.health
	larry.take_hit(100.0)
	t.check(is_equal_approx(before - larry.health, 25.0), "the mower should shrug off most damage")
	# The hero stands behind the planter at (0, 17).
	for i in 240:
		if larry.move != Larry.Move.STUNNED:
			larry.step(TICK, Vector2(0, 20.5))
	t.check(larry.move == Larry.Move.STUNNED, "a planter in the way should stun him")
	before = larry.health
	larry.take_hit(100.0)
	t.check(is_equal_approx(before - larry.health, 100.0), "a stunned Larry should take full damage")
	larry.take_hit(1e6)
	t.check(game.mission.index == 3 and game.stage.boss == null, "beating him should move the mission on")
	await _end(t, game)


func test_broken_seats_stun_the_board(t: Node) -> void:
	var game := await _game(t, 4)
	var board := game.stage.boss as Board
	for n in 200:
		board._call_vote()
		var votes: Array = board.seats.map(func(seat: Board.Seat) -> String: return seat.vote)
		t.check(votes[0] == votes[1] or votes[1] == votes[2] or votes[0] == votes[2], "a full table should never tie")
	game.player.position = Vector3(0, 0, -20)
	game._physics_process(TICK)
	t.check(board.arena.grow(0.01).has_point(game.player.flat()), "the tape should keep the hero in the fight")
	board._rest()
	t.check(not board.open, "the table should be safe at first")
	board.seats[0].take_hit(float(board.row["seat_health"]))
	t.check(board.standing().size() == 2 and not board.open, "one broken seat should leave two votes")
	board.seats[2].take_hit(float(board.row["seat_health"]))
	t.check(board.move == Board.Move.TIED and board.open, "two broken seats should stun the table")
	board.take_hit(1e6)
	t.check(board.health > 0.0 and board.move == Board.Move.RECESS, "no hit should skip a phase")
	for n in 2:
		board.open = true
		board._left = 0.0
		board.step(TICK, Vector2(0, -36))
		board.take_hit(1e6)
	t.check(game.mission.index == 5, "three phases should end it")
	await _end(t, game)


func test_a_seat_that_returns_during_a_vote_does_not_count(t: Node) -> void:
	var board := Board.new()
	board.warnings = Warnings.new()
	board._call_vote()
	for seat in board.seats:
		seat.vote = "slam"
	board.seats[1].vote = ""
	board._count_votes(Vector2.ZERO)
	t.check(board.motion == "slam", "the empty vote should be left out")
	board.seats.map(func(seat: Board.Seat) -> void: seat.vote = "")
	board._count_votes(Vector2.ZERO)
	t.check(board.move == Board.Move.PAUSE, "with no votes at all they should start again")
	board.warnings.free()
	board.free()


func test_death_goes_back_to_the_checkpoint(t: Node) -> void:
	var game := await _game(t)
	game.levels.add_cells(200)
	var offer := game.levels.offers()[0]
	game.levels.take(offer)
	game.levels.waiting = 0
	var level := game.levels.level
	for i in 3:
		game.mission.add_part()
	var bonus := game.player.boosts.bonus(Db.row("boosts", "boosts")[offer.id]["stat"])
	game.player.invincible = false
	game.player._safe_for = 0.0
	game.player.take_damage(1e6)
	t.check(game.state == Main.State.DEAD, "the hero should be down")
	game.start()
	t.check(game.mission.index == 1 and game.levels.level == level, "the objective and level should be kept")
	t.check(is_equal_approx(game.player.boosts.bonus(Db.row("boosts", "boosts")[offer.id]["stat"]), bonus), "Gains should be kept")
	t.check(game.player.health == game.player.max_health(), "health should be full again")
	game.start("chad")
	t.check(game.mission.index == 0 and not game.has_checkpoint(), "picking a hero should start over")
	await _end(t, game)


## The real scene, on the given objective with the hero standing at it.
func test_the_view_stays_inside_the_walls(t: Node) -> void:
	var game := await _game(t)
	for at: Vector2 in [Vector2(-53, 34), Vector2(53, 0), Vector2(-47, -53), Vector2(-12, 53)]:
		game.player.position = Vector3(at.x, 0, at.y)
		var middle := game.view_middle()
		t.check(absf(middle.x) <= 44.0 and middle.y >= -46.0 and middle.y <= 48.0, "the camera should hold back from the wall")
		t.check(middle.distance_to(at) < 11.0, "the hero should stay on screen")
		game.swarm.clear()
		for i in 40:
			game._spawn()
		for i in game.swarm.count:
			t.check(game.swarm.position_of(i).distance_to(middle) > 14.0, "nobody should appear on screen")
	game.player.position = Vector3(5, 0, 5)
	t.check(game.view_middle() == Vector2(5, 5), "away from the walls the hero is in the middle")
	game.free()


func _game(t: Node, index := 0) -> Main:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	game.start("chad")
	if index > 0:
		game._checkpoint = {"index": index, "elapsed": 0.0, "kills": 0, "levels": game.levels.save(), "saved": 0, "lost": 0,
			"at": Vector2(game.mission.row["objectives"][index]["at"][0], game.mission.row["objectives"][index]["at"][1])}
		game.state = Main.State.DEAD
		game.start()
	game.player.invincible = true
	for i in 3:
		await t.get_tree().physics_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	return game


func _end(t: Node, game: Main) -> void:
	game.queue_free()
	await t.get_tree().physics_frame
