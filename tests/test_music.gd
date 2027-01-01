extends RefCounted
## The soundtrack: every file exists, layers match, and the game picks the right track.


func test_files_and_layers(t: Node) -> void:
	for id: String in Music.TRACKS:
		var lengths: Array[float] = []
		for file: String in Music.TRACKS[id]:
			var stream: AudioStreamOggVorbis = load(Music.FOLDER + "music/%s.ogg" % file)
			t.check(stream != null, "%s should load" % file)
			lengths.append(stream.get_length())
		t.check(absf(lengths.min() - lengths.max()) < 0.0001, "%s: layers must be the same length to stay in step" % id)
	for file: String in Music.AMBIENCE.values():
		t.check(ResourceLoader.exists(Music.FOLDER + "ambience/%s.ogg" % file), "%s should exist" % file)
	for id: String in ["level_up", "boss_arrives", "victory", "defeat"]:
		t.check(ResourceLoader.exists(Music.FOLDER + "stings/%s.ogg" % id), "%s should exist" % id)
	for bus: String in ["Music", "Ambience", "Sfx", "Voice"]:
		t.check(AudioServer.get_bus_index(bus) > 0, "the %s bus should exist" % bus)


func test_crossfade_heat_and_duck(t: Node) -> void:
	var music := Music.new()
	t.add_child(music)
	music.play("texas")
	music.heat = 0.0
	await _frames(t, 120)
	var deck: Music.Deck = music._decks["music/texas_calm"]
	t.check(deck.players.size() == 2 and deck.players[0].stream.loop, "Texas should have two looping layers")
	t.check(is_equal_approx(deck.players[0].volume_linear, Music.LEVEL), "the calm layer should be at full level")
	t.check(deck.players[1].volume_linear < 0.001, "the fight layer should be silent when calm")
	music.heat = 3.0
	await _frames(t, 120)
	t.check(is_equal_approx(deck.players[1].volume_linear, Music.LEVEL), "the fight layer should reach full level, and no more")
	t.get_tree().call_group("music", "duck", 1.0)
	await _frames(t, 30)
	t.check(deck.players[0].volume_linear < Music.LEVEL * 0.4, "ducking should dip the music")
	music.play("boss")
	music.play("boss")
	await _frames(t, 120)
	t.check(music._decks.keys() == ["music/boss"], "the old track and its ambience should be gone after the crossfade")
	music.play("")
	await _frames(t, 120)
	t.check(music._decks.is_empty(), "silence should free every player")
	music.queue_free()
	await _frames(t, 1)


func test_game_picks_tracks(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	await _frames(t, 2)
	t.check(game.music.track == "title", "the title should have its theme")
	game.start()
	await _frames(t, 2)
	t.check(game.music.track == "texas", "the mission should play Texas")
	game._open_choice()
	await _frames(t, 2)
	t.check(game.music.track == "texas" and game.music.hushed, "level-up cards should only dip the music")
	game.state = Main.State.PLAY
	game.music.play("boss")
	game._open_choice()
	await _frames(t, 2)
	game.state = Main.State.PLAY
	await _frames(t, 2)
	t.check(game.music.track == "boss", "a menu should not replace the boss music")
	t.check(not game.music.hushed, "the dip should end with the menu")
	game.mission.index = game.mission.row["objectives"].size() - 1
	await _frames(t, 2)
	t.check(game.music.track == "last_stand", "the final hold should play the last stand")
	game.player.died.emit()
	await _frames(t, 2)
	t.check(game.music.track == "", "dying should stop the track")
	game.queue_free()
	await _frames(t, 2)


func test_last_hold_need_not_be_the_final_objective(t: Node) -> void:
	var mission := Mission.new("test_arena")
	mission.row = {"objectives": [{"kind": "kill"}, {"kind": "hold"}, {"kind": "mascot"}, {"kind": "hold"}, {"kind": "reach"}]}
	var heard: Array[String] = []
	for i in 5:
		mission.index = i
		heard.append(Conductor.scene_for(mission))
	t.check(heard == ["texas", "texas", "texas", "last_stand", "last_stand"], "only the last hold and what follows should play the last stand, got %s" % [heard])


func _frames(t: Node, count: int) -> void:
	for i in count:
		await t.get_tree().process_frame
