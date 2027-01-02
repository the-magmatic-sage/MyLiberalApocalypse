extends RefCounted
## Plays the real scene: title, fight, ending, death and replay.


func test_full_loop(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	await _frames(t, 3)
	t.check(game.state == Main.State.TITLE, "it should open on the title")
	game.start()
	await _frames(t, 30)
	t.check(game.swarm.count > 0, "zombies should arrive")
	game.player.invincible = true
	for i in 60:
		game.mission.add_kill()
	while game.state == Main.State.PLAY and game.mission.elapsed < 90.0:
		game.player.position = Vector3(game.mission.target().x, 0, game.mission.target().y)
		game.mission.tick(0.5, game.mission.target())
		await _frames(t, 1)
	t.check(game.state == Main.State.ENDED, "holding the circles should reach the ending")
	game.start()
	t.check(game.mission.index == 0 and game.kills == 0, "replay should start clean")
	game.player.invincible = false
	game.player.take_damage(1000.0)
	t.check(game.state == Main.State.DEAD, "no health should end the run")
	game.queue_free()
	await _frames(t, 2)


func test_saving_a_citizen_pays(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	game.start()
	game.player.invincible = true
	await _frames(t, 2)
	game.citizens.add(game.player.flat() + Vector2(1.5, 0))
	await _frames(t, 130)
	t.check(game.citizens.saved_count == 1, "standing close should save the citizen")
	t.check(game.levels.cells + game.cells.count >= int(Db.table("citizens")["cells"]), "a saved citizen should drop Brain Cells")
	game.start()
	t.check(game.citizens.saved_count == 0 and game.citizens.alive() == 0, "a new run should start without citizens")
	game.queue_free()
	await _frames(t, 2)


func test_dodge_distance(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	game.start()
	await _frames(t, 2)
	var from := game.player.flat()
	t.check(game.player.start_dodge(Vector2(1, 0)), "the first dodge should work")
	t.check(not game.player.start_dodge(Vector2(1, 0)), "a second dodge should have to wait")
	await _frames(t, 30)
	var distance := game.player.flat().distance_to(from)
	t.check(absf(distance - 4.0) < 0.1, "dodge should cover 4 m, got %.2f" % distance)
	game.queue_free()
	await _frames(t, 2)


func test_speed_test_reaches_300(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	game.start()
	game.set_stress(3)
	await _frames(t, 120)
	t.check(game.swarm.count == 300, "expected 300 zombies, got %d" % game.swarm.count)
	t.check(game.player.health == 100.0, "the speed test should not hurt Chad")
	game.queue_free()
	await _frames(t, 2)


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().physics_frame
