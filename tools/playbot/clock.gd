extends Node
## Times the game's own work per tick, without drawing: the grey speed test against Mission 1's last stand.
func _ready() -> void:
	for id: String in ["test_arena", "pleasant_acres"]:
		var game: Main = load("res://scenes/main.tscn").instantiate()
		game.mission_id = id
		add_child(game)
		game.start("chad")
		game.set_stress(1)
		for i in 400:
			await get_tree().physics_frame
		game.set_physics_process(false)
		var worst := 0
		var total := 0
		for i in 600:
			# Keep the hero moving, so the way around the walls is always being worked out again.
			game.player.position.x = sin(i * 0.02) * 6.0
			var from := Time.get_ticks_usec()
			game._physics_process(1.0 / 60.0)
			var spent := Time.get_ticks_usec() - from
			total += spent
			worst = maxi(worst, spent)
			await get_tree().physics_frame
		print("%s: %d zombies, %.2f ms per tick, worst %.2f ms" % [id, game.swarm.count, total / 600000.0, worst / 1000.0])
		game.queue_free()
		await get_tree().physics_frame
	get_tree().quit()
