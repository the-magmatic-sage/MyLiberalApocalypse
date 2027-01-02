extends RefCounted
## The way through the menus, the break, and the settings.


func test_title_to_fight_and_back(t: Node) -> void:
	var game := await _game(t)
	TitleScreen.clocked_in = false
	game._open_title()
	t.check(not game._hud.visible and game._menus.title.visible, "the title should show without the fight display")
	await _frames(t, 30)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	game._menus.title._input(click)
	t.check(TitleScreen.clocked_in and game.state == Main.State.TITLE, "the first click should only open the menu")
	await t.get_tree().process_frame
	t.check(absf(game.player.rotation.y) < 0.5, "the hero should face the camera on the title")
	game._menus.title.play.emit()
	t.check(game.state == Main.State.ROSTER and not game._menus.title.visible, "Play should open hero select")
	game._roster.show_hero(3)
	t.check(game.player.character["name"] == "Roxy" and game.state == Main.State.ROSTER, "looking at a hero should show them without starting")
	await _frames(t, 30)
	game._roster.pick(game._roster.chosen)
	t.check(game.state == Main.State.PLAY and game.hero == "roxy" and game._hud.visible, "clocking in should start as the shown hero")
	t.check(game.swarm.cause.is_empty() and game.swarm.count == 0, "the crowd of the title should not join the fight")
	await _close(t, game)


func test_break_stops_everything(t: Node) -> void:
	var game := await _game(t)
	game.start()
	await _frames(t, 20)
	game.player.health = 60.0
	game._pause()
	var before := [game.mission.elapsed, game.causes.next_in, game.player.flat()]
	await _frames(t, 30)
	t.check(game.state == Main.State.PAUSED and game._menus.pause.visible, "the break screen should show")
	t.check(before == [game.mission.elapsed, game.causes.next_in, game.player.flat()], "nothing should move on a break")
	game._menus.pause.settings.emit()
	t.check(game._menus.settings.visible and not game._menus.pause.visible, "settings should open over the break")
	game._menus.settings.close()
	game._menus.settings.closed.emit()
	t.check(game._menus.pause.visible, "leaving settings should return to the break")
	game._menus.pause.closed.emit()
	await _frames(t, 5)
	t.check(game.state == Main.State.PLAY and game.mission.elapsed > before[0] and game.player.health == 60.0, "work should go on where it stopped")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(game.state == Main.State.PAUSED, "leaving the window should take a break")
	game._menus.quit.emit()
	t.check(game.state == Main.State.TITLE and not game._menus.pause.visible, "quitting should go to the title")
	await _close(t, game)


func test_results_lead_on(t: Node) -> void:
	var game := await _game(t)
	game.start("dot")
	game.player.take_damage(1000.0)
	t.check(not game._menus.results.visible, "the fall should be seen before the receipt")
	await t.get_tree().create_timer(Main.FALL_TIME + 0.1).timeout
	t.check(game._menus.results.visible and not game._hud.visible, "dying should show the receipt")
	game._menus.results.again.emit()
	t.check(game.state == Main.State.PLAY and game.hero == "dot" and not game._menus.results.visible, "try again should keep the hero")
	game._end(true)
	game._menus.results.change_hero.emit()
	t.check(game.state == Main.State.ROSTER and game._roster.visible, "change hero should open hero select")
	await _close(t, game)


func test_credits_name_every_source_without_links(t: Node) -> void:
	var text := str(CreditsScreen.PARTS) + CreditsScreen.LAST + Engine.get_license_text()
	for source: String in ["pxltiger", "OBUR Games", "Erroratten", "Comrade1280", "FUD-UJEP", "ruslans3d", "jack.simmons", "Martel", "Frank Wen", "CC BY 4.0", "Changed by us", "Passion One", "Barlow Condensed", "Godot", "Claude"]:
		t.check(text.contains(source), "credits should name %s" % source)
	for link: String in ["http", "www.", ".com", ".org"]:
		t.check(not text.contains(link), "credits must not show a link: %s" % link)


func test_volume_reaches_the_bus(t: Node) -> void:
	var old := Settings.volume["Master"]
	Settings.set_volume("Master", 0.5)
	t.check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.5), "the slider should set the bus")
	Settings.set_volume("Master", old)


func _game(t: Node) -> Main:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	await _frames(t, 2)
	return game


func _close(t: Node, game: Main) -> void:
	game.queue_free()
	await _frames(t, 2)


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().physics_frame
