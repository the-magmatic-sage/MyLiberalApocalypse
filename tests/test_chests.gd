extends RefCounted
## Crates: what they may hold, that it is kept, and that it reaches the hero's hands during a fight.


func test_a_plan_never_repeats_and_runs_dry(t: Node) -> void:
	_fresh()
	var rng := RandomNumberGenerator.new()
	for round in 20:
		rng.seed = round
		var finds := Finds.plan(90, "chad", rng)
		t.check(finds[0].kind == "gun" and finds[0].id in Finds.FIRST, "the first crate should hold an easy gun")
		var seen: Dictionary[String, bool] = {}
		for find in finds:
			if find.kind == "coins":
				continue
			var key := find.kind + find.id
			t.check(not seen.has(key) and not Finds.owns(find.kind, find.id, "chad"), "%s should come once" % key)
			seen[key] = true
			for other in find.more:
				t.check(not seen.has(find.kind + other) and not Finds.owns(find.kind, other, "chad"), "%s should come once" % other)
				seen[find.kind + other] = true
			t.check(find.onto == "" or Db.row("attachments", find.id)["slot"] in Armoury.slots(find.onto), "%s does not fit %s" % [find.id, find.onto])
			t.check(ResourceLoader.exists("res://assets/ui/guns/%s.png" % find.id), "%s has no picture" % find.id)
			t.check(Finds.title(find) != "" and Finds.about(find) != "", "%s has no words" % find.id)
		var everything := 0
		for kind in Finds.ODDS:
			everything += Finds.missing(kind, "chad").size()
		t.check(seen.size() == everything, "all %d things should turn up in the end, got %d" % [everything, seen.size()])
		t.check(finds[-1].kind == "coins", "after that it should be coins")


func test_only_finds_leave_the_bench(t: Node) -> void:
	_fresh()
	Armoury.carry(0, "lmg")
	Armoury.fit("lmg", "sight", "scope")
	Armoury.swung["dot"] = "khopesh"
	Armoury.drop_locked()
	t.check(Armoury.carried == (["nail_gun", "boomstick"] as Array[String]), "a gun that was not found should stay behind")
	t.check(Armoury.parts("lmg").is_empty() and Armoury.melee("dot") == Melee.OWN["dot"], "so should the rest")
	Progress.unlock("gun", "lmg")
	Progress.unlock("attachment", "scope")
	Armoury.carry(1, "lmg")
	Armoury.fit("lmg", "sight", "scope")
	Armoury.save()
	Armoury.load_saved()
	t.check(Armoury.carried[1] == "lmg" and Armoury.parts("lmg") == (["scope"] as Array[String]), "what was found should be kept")
	_fresh()


func test_crates_in_a_run(t: Node) -> void:
	_fresh()
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	game.start("dot")
	game.player.invincible = true
	await _frames(t, 2)
	var chests := game.chests
	t.check(chests.finds.size() == Chests.AMOUNT and chests.stage == Chests.Step.WAITING, "a run should start without a crate")
	chests.finds.assign([Finds.Find.new("gun", "smg"), Finds.Find.new("attachment", "silencer", "smg"),
		Finds.Find.new("melee", "axe"), Finds.Find.new("coins")])
	chests._forget()
	chests._make()
	# Saved citizens leave Brain Cells, and a level-up would stop the crates in the middle of this test.
	game.citizens.saved.connect(func(_at: Vector2) -> void: game.cells.clear.call_deferred())
	var coins := Progress.wealth()
	for i in Chests.AMOUNT:
		game.kills = chests._next_kills
		await _frames(t, 3)
		t.check(chests.stage == Chests.Step.FALLING and chests.dropped == i + 1, "crate %d should fall" % i)
		t.check(chests.at.distance_to(game.player.flat()) > Chests.TOUCH, "not on the hero's head")
		await _frames(t, 60)
		t.check(chests.stage == Chests.Step.CLOSED, "it should wait for the hero")
		game.player.global_position = Vector3(chests.at.x, 0, chests.at.y)
		await _frames(t, 3)
		t.check(chests.stage == Chests.Step.CLOSED and chests.in_reach(), "it should wait for the key")
		Input.action_press("interact")
		await _frames(t, 2)
		Input.action_release("interact")
		t.check(chests.stage == Chests.Step.OPEN and chests._card.is_up(), "F next to it should open it")
		game.player.global_position = Vector3.ZERO
		if i == 0:
			t.check(game.player.weapon().id == "smg" and game.player.rig().is_inside_tree(), "the new gun should be in hand")
			t.check(game.player.weapons.size() == 3 and game.player.rigs.size() == 3, "next to the two starter guns")
		if i == 1:
			t.check(game.player.rig().silenced and Armoury.parts("smg") == (["silencer"] as Array[String]), "the silencer should be on it")
		await _frames(t, 210)
		t.check(chests.stage == Chests.Step.WAITING, "the empty crate should go away")
	t.check(game.player.figure.melee.id == "axe", "the axe should be the new swing")
	t.check(Progress.wealth() == coins + Finds.COINS, "coins should be paid")
	t.check(Finds.owns("gun", "smg") and Finds.owns("attachment", "silencer") and Finds.owns("melee", "axe"), "finds should be kept")
	game.start("dot")
	await _frames(t, 2)
	t.check(game.player.weapons[2].id == "smg" and chests.dropped == 0, "the next run should start with them, and with new crates")
	game.queue_free()
	_fresh()
	await _frames(t, 2)


func test_crates_land_where_the_hero_can_go_and_outlive_a_death(t: Node) -> void:
	_fresh()
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	game.start("chad")
	game.player.invincible = true
	await _frames(t, 30)
	var chests := game.chests
	for i in 200:
		var place := chests._landing_place()
		if place != Vector2.INF and not (game.swarm.nav.is_open(place) and game.swarm.nav.is_reachable(place)):
			t.check(false, "a crate would land out of reach at %s" % place)
			break
	game.kills = Chests.FIRST_KILLS
	await _frames(t, 5)
	t.check(chests.dropped == 1, "the first crate should drop on the real map")
	for i in 3:
		game.mission.add_part()
	game.state = Main.State.DEAD
	game.start()
	t.check(game.has_checkpoint(), "there should be a checkpoint by now")
	await _frames(t, 30)
	t.check(chests.dropped == 1, "the crate that was not opened should come again, and no other, got %d" % chests.dropped)
	game.queue_free()
	_fresh()
	await _frames(t, 2)


func _fresh() -> void:
	Progress.reset()
	Armoury.reset()


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().physics_frame
