extends RefCounted
## Every effect has a file, the crowd stays within the limits, and the game plays what it should.


func test_every_sound_loads(t: Node) -> void:
	var used := {}
	for id: String in SoundTable.ROWS:
		t.check(not (Sfx._files[id] as Array).is_empty(), "%s should have a file" % id)
		for stream: AudioStream in Sfx._files[id]:
			used[stream.resource_path.get_file()] = true
			t.check(stream.get_length() > 0.02 and stream.get_length() < 3.0, "%s has an odd length" % id)
			t.check(((stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED) == id.ends_with("_loop"), "%s should repeat only if it is a loop" % id)
	for file in DirAccess.get_files_at("res://assets/audio/sfx"):
		if file.ends_with(".wav"):
			t.check(used.has(file), "%s is not in the sound table" % file)


func test_a_big_crowd_stays_within_the_voices(t: Node) -> void:
	Sfx.stop_all()
	await _frames(t, 10)
	for i in 300:
		Sfx.play("pop", Sfx.ear)
	t.check(Sfx.busy("pop") == 1, "pops at the same moment should play once, got %d" % Sfx.busy("pop"))
	var fullest := 0
	for i in 60:
		for id: String in SoundTable.ROWS:
			Sfx.play(id)
		fullest = maxi(fullest, Sfx.busy())
		await _frames(t, 1)
		t.check(Sfx.busy("pop") <= 6, "no more than six pops at once")
	t.check(fullest == Sfx.VOICES, "a flood should fill every voice, got %d" % fullest)
	Sfx.stop_all()
	await _frames(t, 30)
	for i in Sfx.VOICES:
		Sfx._ids[i] = "groan"
		Sfx._ends[i] = Sfx._clock + 5.0
	t.check(not Sfx.play("hit"), "chatter should not push out chatter")
	t.check(Sfx.play("hurt"), "an important sound should take a groan's voice")
	t.check(not Sfx.play("pop", Sfx.ear + Vector2(Sfx.FAR + 1.0, 0)), "far away should be silent")
	Sfx.stop_all()


func test_the_game_plays_them(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	await _frames(t, 40)
	Sfx.started.clear()
	game.start()
	game.player.invincible = true
	await _frames(t, 5)
	game.swarm.spawn("follower", game.player.flat() + game.player.aim * 2.0)
	game.player._fire()
	game.player.start_dodge(Vector2(1, 0))
	game.player.skill.use()
	game.player.health = 10.0
	game.causes.tick(game.causes.next_in - 1.0)
	game.causes.tick(1.5)
	game.mission.index = 1
	game.cells.drop(game.player.flat())
	game.player.weapon_index = 1
	await _frames(t, 40)
	game.player._fire()
	await _frames(t, 40)
	for id: String in ["hero_pick", "nail_shot", "boom_shot", "boom_pump", "pop", "dodge", "skill_blast", "heartbeat",
			"cause_siren", "cause_start", "objective_done", "cell_pickup", "weapon_swap"]:
		t.check(Sfx.started.get(id, 0) > 0, "%s should have played" % id)
	game.player.invincible = false
	game.player._safe_for = 0.0
	game.player.take_damage(1000.0)
	await _frames(t, 3)
	t.check(Sfx.started.get("player_down", 0) == 1, "falling should play once")
	game.queue_free()
	await _frames(t, 2)


func test_buttons_click(t: Node) -> void:
	Sfx.started.clear()
	var button := Button.new()
	t.add_child(button)
	await _frames(t, 10)
	button.pressed.emit()
	t.check(Sfx.started.get("ui_click", 0) == 1, "any button should click")
	button.queue_free()


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().process_frame
