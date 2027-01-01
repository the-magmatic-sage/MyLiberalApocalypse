extends RefCounted
## The six heroes: their data, their own strengths, and the select screen.


func test_every_character_is_complete(t: Node) -> void:
	var caps: Dictionary = Db.table("boosts")["caps"]
	for id: String in Db.table("characters"):
		var row := Db.row("characters", id)
		for stat: String in (row["bonuses"] as Dictionary).keys() + row["favours"]:
			t.check(caps.has(stat), "%s uses an unknown stat, %s" % [id, stat])
		for weapon: String in row["weapons"]:
			t.check(Db.table("weapons").has(weapon), "%s has no weapon %s" % [id, weapon])
		var player := Player.new()
		player.become(id)
		t.check(player.health == player.max_health(), "%s should start with full health" % id)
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


func test_johns_bot_fights_alone(t: Node) -> void:
	var game := await _game(t, "john")
	game.player.invincible = true
	game.swarm.clear()
	game.swarm.spawn("follower", Vector2(5, 0))
	await _frames(t, 90)
	t.check(game.kills > 0, "the bot should pop a zombie on its own")
	game.start("dot")
	t.check(game.player.bot == null, "the bot should leave with John")
	await _close(t, game)


func test_crits_follow_their_chance(t: Node) -> void:
	var player := Player.new()
	player.become("dot")
	var crits := 0
	for i in 4000:
		if player._rolled(10.0) > 15.0:
			crits += 1
	t.check(absf(crits / 4000.0 - 0.1) < 0.03, "Dot should crit about 10%% of the time, got %d" % crits)
	player.free()


func test_aleika_eats_and_kevin_comes_prepared(t: Node) -> void:
	var game := await _game(t, "aleika")
	game.player.health = 50.0
	game.kills = 18
	game._on_killed(Vector2.ZERO)
	t.check(game.player.health == 50.0, "19 kills should not be enough")
	game._on_killed(Vector2.ZERO)
	t.check(game.player.health == 58.0, "the 20th kill should heal 8")
	game.start("kevin")
	await _frames(t, 40)
	t.check(game.state == Main.State.CHOICE and game.levels.rerolls == 4, "Kevin should open with a choice")
	game._choice.pick(0)
	t.check(game.state == Main.State.PLAY and game.levels.level == 1, "the free Gain should not cost a level")
	await _close(t, game)


func test_select_screen_starts_the_picked_hero(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	game._open_roster()
	game._roster.pick(1)
	t.check(game.state == Main.State.ROSTER, "the click that opened it should not pick")
	await _frames(t, 30)
	game._roster.pick(1)
	t.check(game.state == Main.State.PLAY and game.hero == "dot", "the second card should be Dot")
	t.check(game.player.weapon().stats["name"] == "Nail Gun", "Dot should start with the Nail Gun")
	t.check(is_equal_approx(game.player.max_health(), 80.0), "Dot should have less health")
	game.player.take_damage(1000.0)
	game.start()
	t.check(game.hero == "dot", "trying again should keep the hero")
	await _close(t, game)


func _game(t: Node, id: String) -> Main:
	var game: Main = load("res://scenes/main.tscn").instantiate()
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
