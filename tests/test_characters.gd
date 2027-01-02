extends RefCounted
## The six heroes: their data, their own strengths, and the select screen.


func test_every_character_is_complete(t: Node) -> void:
	var caps: Dictionary = Db.table("boosts")["caps"]
	for id: String in Db.table("characters"):
		var row := Db.row("characters", id)
		for stat: String in (row["bonuses"] as Dictionary).keys() + row["favours"]:
			t.check(caps.has(stat), "%s uses an unknown stat, %s" % [id, stat])
		var player := Player.new()
		player.become(id)
		t.check(player.health == player.max_health(), "%s should start with full health" % id)
		for gun: String in Armoury.ids():
			Armoury.carry(0, gun)
			player.take_guns()
			t.check(player.weapon().id == gun, "%s should be able to use every weapon" % id)
		Armoury.reset()
		player.free()


func test_roxy_hurts_what_she_dodges_through(t: Node) -> void:
	for id: String in ["chad", "roxy"]:
		var game := await _game(t, id)
		game.swarm.clear()
		for x: float in [1.0, 2.0, 3.0]:
			game.swarm.spawn("follower", Vector2(x, 0))
		var before := game.kills
		game.player.start_dodge(Vector2.RIGHT)
		await _frames(t, 20)
		t.check((game.kills - before == 3) == (id == "roxy"), "%s popped %d" % [id, game.kills - before])
		await _close(t, game)


func test_marks_bot_fights_alone(t: Node) -> void:
	var game := await _game(t, "mark")
	game.player.invincible = true
	game.swarm.clear()
	game.swarm.spawn("follower", Vector2(5, 0))
	await _frames(t, 90)
	t.check(game.kills > 0, "the bot should pop a zombie on its own")
	game.start("dot")
	t.check(game.player.companions.is_empty(), "the bot should leave with Mark")
	await _close(t, game)


func test_crits_follow_their_chance(t: Node) -> void:
	var player := Player.new()
	player.become("dot")
	var crits := 0
	for i in 4000:
		if player.rolled(10.0) > 15.0:
			crits += 1
	t.check(absf(crits / 4000.0 - 0.15) < 0.03, "Dot should crit about 15%% of the time, got %d" % crits)
	player.free()


func test_aleika_eats_and_red_comes_prepared(t: Node) -> void:
	var game := await _game(t, "aleika")
	game.player.health = 50.0
	game.kills = 18
	game._on_killed(Vector2.ZERO)
	t.check(game.player.health == 50.0, "19 kills should not be enough")
	game._on_killed(Vector2.ZERO)
	t.check(game.player.health == 58.0, "the 20th kill should heal 8")
	game.start("red")
	await _frames(t, 40)
	t.check(game.state == Main.State.CHOICE and game.levels.rerolls == 2, "Red should open with a choice")
	if game._jackpot.visible:
		game._jackpot.skip()
		game._jackpot.skip()
		await _frames(t, 40)
	game._choice.pick(0)
	t.check(game.state == Main.State.PLAY and game.levels.level == 1, "the free Gain should not cost a level")
	await _close(t, game)


func test_skills_do_their_job_once_per_cooldown(t: Node) -> void:
	for id: String in Db.table("characters"):
		var game := await _game(t, id)
		game.levels.waiting = 0
		game._choice.close()
		game.state = Main.State.PLAY
		game.player.process_mode = Node.PROCESS_MODE_INHERIT
		game.player.invincible = true
		game.swarm.clear()
		game.player.health = 20.0
		for x: float in [-2.0, 2.0]:
			game.swarm.spawn("follower", Vector2(x, 0))
		var damage := game.player.boosts.bonus("damage")
		var speed := game.player.boosts.bonus("move_speed")
		t.check(game.player.skill.use(), "%s should be able to use the skill" % id)
		t.check(not game.player.skill.use(), "%s should have to wait for the next one" % id)
		match id:
			"chad", "roxy":
				t.check(game.swarm.count == 0, "%s should clear the zombies close by" % id)
			"dot":
				t.check(game.player.boosts.bonus("move_speed") > speed, "Dot should speed up")
			"mark":
				var from := game.swarm.position_of(0)
				await _frames(t, 30)
				t.check(game.swarm.position_of(0).distance_to(from) < 0.3, "Mark should switch zombies off")
			"aleika":
				t.check(game.player.health == 50.0 and game.player.boosts.bonus("damage") > damage, "the meal should heal and empower")
			"red":
				t.check(game.player.companions.size() == 2 and game.player.companions[0].active, "two temps should report")
				t.check(game.player.boosts.bonus("damage") > damage, "leading should make Red stronger")
		for i in 60 * 11:
			game.player.skill.tick(1.0 / 60.0)
		t.check(is_equal_approx(game.player.boosts.bonus("damage"), damage), "%s's boost should end" % id)
		t.check(is_equal_approx(game.player.boosts.bonus("move_speed"), speed), "%s's speed should end" % id)
		if id == "red":
			t.check(not game.player.companions[0].active, "the temps should clock out")
		await _close(t, game)


func test_marksmen_shoot_further(t: Node) -> void:
	for id: String in ["chad", "dot"]:
		var game := await _game(t, id)
		game.swarm.clear()
		game.swarm.spawn("follower", Vector2(0, 21))
		game.player.aim = Vector2(0, 1)
		var reached := 0
		for i in 40:
			game.player._fire()
			reached = maxi(reached, game.swarm.last_hits)
		t.check((reached > 0) == (id == "dot"), "%s at 21 m hit %d" % [id, reached])
		await _close(t, game)


func test_select_screen_starts_the_picked_hero(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	game._open_roster()
	game._roster.pick(1)
	t.check(game.state == Main.State.ROSTER, "the click that opened it should not pick")
	await _frames(t, 30)
	game._roster.pick(1)
	t.check(game.state == Main.State.PLAY and game.hero == "dot", "the second card should be Dot")
	t.check(is_equal_approx(game.player.max_health(), 80.0), "Dot should have less health")
	game.player.take_damage(1000.0)
	game.start()
	t.check(game.hero == "dot", "trying again should keep the hero")
	await _close(t, game)


func _game(t: Node, id: String) -> Main:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	game.start(id)
	await _frames(t, 2)
	return game


func _close(t: Node, game: Main) -> void:
	game.queue_free()
	await _frames(t, 2)


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().physics_frame
