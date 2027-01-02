extends RefCounted
## Guns, attachments, reloads, the two hands on the gun, and what a shot shows.


func test_every_gun_is_complete(t: Node) -> void:
	for id: String in Armoury.ids():
		var row := Db.row("weapons", id)
		var look := Armoury.look(id)
		t.check(row.has("magazine") != row.has("heat_per_shot"), "%s should either reload or run hot" % id)
		t.check(SoundTable.ROWS.has(look["sound"]), "%s needs a shot sound" % id)
		t.check(look["move"] in ReloadMoves.HANDS if look.has("move") else true, "%s has no reload of that kind" % id)
		for slot: String in look["slots"]:
			t.check(not Armoury.options(slot).is_empty(), "nothing fits the %s of %s" % [slot, id])
	for kind: String in ReloadMoves.SOUNDS:
		for cue: Array in ReloadMoves.SOUNDS[kind]:
			var sound: String = (cue[1] as String).trim_prefix("!")
			t.check(sound == "cases" or SoundTable.ROWS.has(sound), "%s is not in the sound table" % sound)


## New guns are other ways to play, not better ones. Aimed at a wall of 20-health zombies, reloads counted.
func test_no_gun_is_far_ahead(t: Node) -> void:
	for id: String in Armoury.ids():
		var weapon := Weapon.new(id)
		var total := 0.0
		for i in 60 * 60:
			weapon.tick(1.0 / 60.0)
			if weapon.try_fire():
				# A blast usually catches a few of them.
				total += float(weapon.stats["damage"]) * weapon.power * _crits(weapon.stats) * float(weapon.stats["pellets"]) * (2.5 if weapon.stats.has("blast") else 1.0)
		print("%s: %.0f damage a second" % [id, total / 60.0])
		if weapon.has_magazine():
			t.check(total / 60.0 > 40.0 and total / 60.0 < 95.0, "%s deals %.0f a second" % [id, total / 60.0])


func _crits(stats: Dictionary) -> float:
	return 1.0 + float(stats["crit"]) * (float(stats.get("crit_power", Player.CRIT_DAMAGE)) - 1.0)


func test_bursts_and_special_rounds(t: Node) -> void:
	var none := [] as Array[String]
	var burst := Weapon.new("peer_review", Boosts.new(), none)
	t.check(burst.try_fire() and burst.is_bursting(), "the first round should start a burst")
	var shots := 1
	while burst.is_bursting():
		burst.tick(1.0 / 60.0)
		shots += int(burst.try_fire())
	t.check(shots == 3, "a burst should be three rounds, got %d" % shots)
	var last := Weapon.new("mic_drop", Boosts.new(), none)
	var first := Weapon.new("opening_argument", Boosts.new(), none)
	first.try_fire()
	t.check(first.power == 3.0, "its first round should count three times")
	for i in last.magazine():
		last.tick(1.0)
		last.try_fire()
		t.check(last.power == (4.0 if i == last.magazine() - 1 else 1.0), "only the last round should count four times")
	var spun := Weapon.new("comment_section", Boosts.new(), none)
	var early := 0
	var late := 0
	for i in 120:
		spun.tick(1.0 / 60.0)
		if spun.try_fire():
			early += int(i < 30)
			late += int(i >= 90)
	t.check(late > early * 1.5, "it should speed up: %d rounds at first, %d later" % [early, late])


func test_reloading(t: Node) -> void:
	var gun := Weapon.new("pistol", Boosts.new(), [] as Array[String])
	var full := gun.magazine()
	t.check(not gun.reload(), "a full gun should not reload")
	while gun.rounds > 0:
		gun.tick(0.05)
		gun.try_fire()
	for i in 10:
		gun.tick(0.05)
	t.check(gun.is_reloading() and not gun.try_fire(), "an empty gun should reload by itself and not shoot")
	gun.tick(5.0)
	t.check(gun.rounds == full, "the magazine should be full again")
	var pump := Weapon.new("shotgun", Boosts.new(), [] as Array[String])
	pump.rounds = 2
	pump.reload()
	pump.tick(float(pump.stats["reload"]))
	t.check(pump.rounds == 3 and pump.is_reloading(), "shells should go in one at a time")
	t.check(pump.try_fire() and not pump.is_reloading() and pump.rounds == 2, "a shot should interrupt the loading")


func test_attachments_change_the_numbers(t: Node) -> void:
	var plain := Armoury.stats("carbine", [] as Array[String])
	var fitted := Armoury.stats("carbine", ["silencer", "scope", "grip", "big_mag"] as Array[String])
	t.check(int(fitted["magazine"]) == 42 and int(plain["magazine"]) == 30, "the bigger magazine should hold 42")
	t.check(is_equal_approx(fitted["range"], 21.0 * 1.13), "silencer and scope should add up to +13%% range")
	t.check(is_equal_approx(fitted["crit"], 0.1) and float(fitted["spread_degrees"]) < 3.0, "crits and aim should improve")
	t.check(Db.row("weapons", "carbine")["magazine"] == 30.0, "the table itself should not change")


func test_four_guns_on_four_keys(t: Node) -> void:
	for kind in Finds.ODDS:
		for id in Finds.all(kind):
			Progress.unlock(kind, id)
	Armoury.path = "user://test_weapons.cfg"
	Armoury.carry(3, "smg")
	Armoury.carry(3, "sniper")
	Armoury.carry(3, "sniper")
	t.check(Armoury.carried == (["nail_gun", "boomstick", "smg", "sniper"] as Array[String]), "empty slots should fill in order")
	Armoury.save()
	Armoury.load_saved()
	t.check(Armoury.carried.size() == 4 and Armoury.carried[3] == "sniper", "all four should be kept")
	t.check(Finds.spare_slot(Armoury.carried, 2) == 0, "with four guns a new one takes the place of a starter gun")
	var player := Player.new()
	t.check(player.weapons.size() == 4, "the hero should carry four")
	for i: int in [3, 1, 2, 0]:
		_press(player, KEY_1 + i)
		t.check(player.weapon_index == i, "key %d should bring up gun %d" % [i + 1, i + 1])
	for step: Array in [[MOUSE_BUTTON_WHEEL_DOWN, 1], [MOUSE_BUTTON_WHEEL_UP, 0], [MOUSE_BUTTON_WHEEL_UP, 3]]:
		var turn := InputEventMouseButton.new()
		turn.button_index = step[0]
		turn.pressed = true
		player._unhandled_input(turn)
		t.check(player.weapon_index == step[1], "the wheel should step to gun %d" % (step[1] + 1))
	player.free()
	Progress.reset()
	Armoury.drop_locked()
	t.check(Armoury.carried == (["nail_gun", "boomstick"] as Array[String]), "without the finds only the starter guns are left")
	DirAccess.remove_absolute(Armoury.path)
	Armoury.reset()


func _press(player: Player, key: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key as Key
	event.pressed = true
	player._unhandled_input(event)


func test_choices_are_kept(t: Node) -> void:
	for kind in Finds.ODDS:
		for id in Finds.all(kind):
			Progress.unlock(kind, id)
	Armoury.path = "user://test_weapons.cfg"
	Armoury.carry(0, "launcher")
	Armoury.carry(1, "launcher")
	t.check(Armoury.carried[0] != "launcher", "the same gun should not be carried twice")
	Armoury.fit("smg", "under", "laser")
	Armoury.set_paint("smg", 0, Color.HOT_PINK)
	Armoury.wrapped["smg"] = 6
	Armoury.save()
	Armoury.reset()
	t.check(Armoury.parts("smg").is_empty(), "reset should take everything off")
	Armoury.load_saved()
	t.check(Armoury.carried[1] == "launcher" and Armoury.parts("smg") == (["laser"] as Array[String]), "the bench should remember")
	t.check((Armoury.paint("smg")[0] as Color).is_equal_approx(Color.HOT_PINK), "and the paint too")
	t.check(Armoury.wrap("smg") == 6 and Armoury.wrap("pistol") == 0, "and the pattern")
	DirAccess.remove_absolute(Armoury.path)
	Armoury.reset()
	Progress.reset()


## Both hands follow the real gun through every reload, and the gun never leaves the hero's right.
func test_hands_stay_on_the_gun_while_reloading(t: Node) -> void:
	for id: String in Armoury.ids():
		Armoury.carried.assign([id, "nail_gun" if id != "nail_gun" else "pistol"])
		var player := Player.new()
		t.add_child(player)
		player.set_physics_process(false)
		var skeleton := player.body.ik.skeleton
		var worst := [0.0]
		skeleton.skeleton_updated.connect(func() -> void:
			for hand in FullBodyIK.HANDS:
				var at := skeleton.get_bone_global_pose(skeleton.find_bone(hand)).origin
				worst[0] = maxf(worst[0], at.distance_to(player.body.ik.targets[hand].position)))
		await _frames(t, 20)
		worst[0] = 0.0
		if player.weapon().has_magazine():
			player.weapon().rounds = 0
		else:
			player.weapon().locked_for = 1.5
		for i in 130:
			player.weapon().tick(1.0 / 60.0)
			await t.get_tree().process_frame
		t.check(worst[0] < 0.035, "%s: a hand is %.3f m away from where it should be" % [id, worst[0]])
		player.queue_free()
	Armoury.reset()
	await _frames(t, 2)


func test_shots_show_and_sound(t: Node) -> void:
	Armoury.carried.assign(["launcher", "smg"])
	Armoury.fit("smg", "muzzle", "silencer")
	Armoury.fit("smg", "under", "laser")
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	game.start()
	game.player.invincible = true
	await _frames(t, 30)
	Sfx.started.clear()
	game.swarm.clear()
	var ahead := game.player.flat() + game.player.aim * 6.0
	for x: float in [-0.8, 0.0, 0.8]:
		game.swarm.spawn("follower", ahead + game.player.aim.orthogonal() * x)
	var before := game.kills
	game.player._fire()
	t.check(game._gun_fx._grenades.flying() == 1, "a grenade should be in the air")
	await _frames(t, 60)
	t.check(game.kills - before >= 3, "the blast should pop all three, got %d" % (game.kills - before))
	game.player.draw_gun(1)
	await _frames(t, 30)
	t.check(game._gun_fx._beam.visible, "the laser sight should be on")
	game.player._fire()
	t.check(not game._gun_fx._smoke._flame.visible, "a silencer should hide the flash")
	game.player.weapon().rounds = 1
	game.player.weapon().reload()
	await _frames(t, 20)
	t.check(not game._gun_fx._beam.visible, "no beam while the gun is being loaded")
	await _frames(t, 100)
	for id: String in ["shot_launcher", "explosion", "shot_quiet", "laser_on", "mag_out", "mag_in", "case_brass", "mag_drop"]:
		t.check(Sfx.started.get(id, 0) > 0, "%s should have played" % id)
	game.queue_free()
	Armoury.reset()
	await _frames(t, 2)


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().process_frame
