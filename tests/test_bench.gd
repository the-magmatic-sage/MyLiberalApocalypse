extends RefCounted
## The weapon bench: from hero select and back, with the choices taken into the fight.


func test_gear_up_and_fight(t: Node) -> void:
	Armoury.path = "user://test_weapons.cfg"
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	game._open_roster()
	game._roster.show_hero(1)
	game._roster.bench.emit()
	var bench := game._menus.bench
	t.check(game.state == Main.State.BENCH and bench.visible and not game._roster.visible, "WEAPONS should open the bench")
	await _frames(t, 30)
	for id: String in Armoury.ids():
		bench.show_gun(id)
		t.check(game.player.weapon().id == id, "the hero should hold the %s on the bench" % id)
		for slot: String in Armoury.slots(id):
			bench.turn(slot)
		t.check(Armoury.parts(id).size() == Armoury.slots(id).size(), "every slot of the %s should fill" % id)
		await _frames(t, 2)
	bench.show_gun("shotgun")
	var full := game.player.weapon().rounds
	bench._try.button_pressed = true
	bench._try.set_pressed_no_signal(true)
	game.player.practise(0.1, true)
	t.check(game.player.weapon().rounds == full - 1, "trying the gun should really fire it")
	bench._carry_as(1)
	t.check(Armoury.carried[1] != "shotgun", "a gun that was not found cannot be carried")
	for kind in Finds.ODDS:
		for id in Finds.all(kind):
			Progress.unlock(kind, id)
	bench._carry_as(1)
	bench._paint(Color.HOT_PINK, 0)
	bench.turn_wrap()
	bench.show_swing("khopesh")
	var chosen := Armoury.melee("dot")
	t.check(chosen != Melee.OWN["dot"] and game.player.figure.melee.id == chosen, "the hero should swing the next thing")
	await _frames(t, 30)
	t.check(bench._swing_in <= 0.0 and game.player.figure.melee._blow > 0.0, "the bench should show the swing")
	bench.leave()
	t.check(game.state == Main.State.ROSTER and not game.player.practising, "DONE should go back to hero select")
	await _frames(t, 30)
	game._roster.pick(1)
	t.check(game.state == Main.State.PLAY and game.hero == "dot", "the hero should still be Dot")
	t.check(game.player.weapons[1].id == "shotgun" and game.player.weapons.size() == 2, "the shotgun should come along")
	t.check(game.player.figure.melee.id == chosen, "so should the choice for the heavy swing")
	game.queue_free()
	DirAccess.remove_absolute(Armoury.path)
	Armoury.reset()
	Progress.reset()
	await _frames(t, 2)


func test_mixing_paint(t: Node) -> void:
	var row := PaintRow.new("Main")
	t.add_child(row)
	var got: Array[Color] = []
	row.painted.connect(func(colour: Color) -> void: got.append(colour))
	row._light.value = 0.5
	row._hue.value = 0.6
	t.check(got.size() >= 1 and absf(got[-1].h - 0.6) < 0.02 and got[-1].s > 0.7, "the sliders should mix a strong blue")
	row._light.value = 1.0
	t.check(got[-1].s < 0.05 and got[-1].v > 0.9, "the far end should be white")
	row.queue_free()


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().process_frame
