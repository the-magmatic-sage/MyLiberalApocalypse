extends RefCounted
## Brain Cells, levels, the choice of Gains, and what Gains do to Chad.


func test_levels_cost_more_each_time(t: Node) -> void:
	var levels := Levels.new(Boosts.new())
	levels.add_cells(15)
	t.check(levels.level == 1, "15 cells should not be enough")
	levels.add_cells(1)
	t.check(levels.level == 2 and levels.cells == 0, "16 cells should reach level 2")
	levels.add_cells(22 + 28 + 5)
	t.check(levels.level == 4 and levels.waiting == 3 and levels.cells == 5, "extra cells should carry over")


func test_offers_respect_slots_and_run_out(t: Node) -> void:
	var levels := Levels.new(Boosts.new(), 5)
	for pick in 16:
		levels.waiting += 1
		var offers := levels.offers()
		var ids := {}
		for offer in offers:
			ids[offer.id] = true
		t.check(ids.size() == offers.size() and not ids.has(""), "cards should be different Gains")
		levels.take(offers[0])
	t.check(levels.owned.size() == 4, "only four Gains fit, got %d" % levels.owned.size())
	t.check(levels.owned.values().all(func(at: int) -> bool: return at == 4), "no Gain goes past level 4")
	var last := levels.offers()
	t.check(last.size() == 1 and last[0].id == "", "with nothing left it should offer a heal")


func test_every_gain_is_complete(t: Node) -> void:
	var table := Db.table("boosts")
	var seen := {}
	for id: String in table["boosts"]:
		var row: Dictionary = table["boosts"][id]
		t.check(table["caps"].has(row["stat"]), "%s needs a cap" % id)
		t.check(((row["effect"] as String) % 8).contains("8%"), "%s should show its number" % id)
		seen[row["stat"]] = true
	t.check(seen.size() == (table["caps"] as Dictionary).size(), "every stat should have one Gain")


func test_luck_improves_rarity(t: Node) -> void:
	var counts := [0, 0]
	for lucky in 2:
		var boosts := Boosts.new()
		boosts.add("luck", 1.0 * lucky)
		var levels := Levels.new(boosts, 9)
		for i in 2000:
			if levels.offers()[0].rarity != "mid":
				counts[lucky] += 1
	t.check(absf(counts[0] / 2000.0 - 0.30) < 0.04, "about 30%% should be better than Mid, got %d" % counts[0])
	t.check(counts[1] > counts[0] * 1.3, "luck should raise that, got %d" % counts[1])


func test_gains_change_the_player_and_stop_at_the_cap(t: Node) -> void:
	var player := Player.new()
	for stat: String in Db.table("boosts")["caps"]:
		player.boosts.add(stat, 9.0)
	t.check(is_equal_approx(player.max_health(), 200.0), "max health should stop at double")
	t.check(is_equal_approx(player.pickup_radius(), 7.5), "pickup radius should stop at triple")
	t.check(is_equal_approx(player.weapon().heat_capacity(), 175.0), "heat should stop at +75%")
	player.health = 100.0
	player.take_damage(8.0)
	t.check(is_equal_approx(player.health, 96.0), "armour should halve a hit at most")
	player.start_dodge(Vector2.RIGHT)
	t.check(is_equal_approx(player.dodge_wait, 0.72), "dodge wait should stop at -40%")
	player.weapons[0] = Weapon.new("nail_gun", player.boosts)
	var shots := 0
	player.weapon().locked_for = 0.0
	for i in 60:
		player.weapon().tick(1.0 / 60.0)
		player.weapon().heat = 0.0
		if player.weapon().try_fire():
			shots += 1
	t.check(shots >= 12 and shots <= 14, "fire rate should stop at +50%%, got %d shots" % shots)
	player.free()


func test_cells_are_pulled_in_and_never_lost(t: Node) -> void:
	var cells := BrainCells.new()
	var got := [0]
	cells.collected.connect(func(amount: int) -> void: got[0] += amount)
	cells.drop(Vector2(2, 0))
	cells.drop(Vector2(9, 0))
	for i in 60:
		cells.step(1.0 / 60.0, Vector2.ZERO, 2.5)
	t.check(got[0] == 1 and cells.count == 1, "only the near cell should arrive")
	for i in 300:
		cells.drop(Vector2(1, 1))
	for i in 60:
		cells.step(1.0 / 60.0, Vector2.ZERO, 20.0)
	t.check(got[0] == 302 and cells.count == 0, "a full ground should lose nothing, got %d" % got[0])
	cells.free()


func test_level_up_stops_the_fight_until_a_pick(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	game.start()
	await _frames(t, 30)
	game.levels.add_cells(16 + 22)
	await _frames(t, 2)
	t.check(game.state == Main.State.CHOICE, "a level should open the choice")
	var elapsed := game.mission.elapsed
	game._choice.pick(0)
	t.check(game.levels.waiting == 2, "a click meant for the fight should not pick")
	await _frames(t, 40)
	t.check(game.mission.elapsed == elapsed, "the mission should wait")
	await _past_jackpot(t, game)
	game._choice._ask_reroll()
	t.check(game.levels.rerolls == 1, "a reroll should be spent")
	for left: int in [1, 0]:
		await _frames(t, 40)
		await _past_jackpot(t, game)
		game._choice.pick(1)
		t.check(game.levels.waiting == left, "two levels should mean two picks")
	t.check(game.state == Main.State.PLAY and not game._choice.visible, "the fight should go on")
	game.player.take_damage(5.0)
	t.check(game.player.health == game.player.max_health(), "Chad should be safe for a moment after a pick")
	await _frames(t, 5)
	t.check(game.player.can_process() and game.mission.elapsed > elapsed, "Chad should move again")
	game.start()
	t.check(game.levels.owned.is_empty() and game.player.max_health() == 100.0, "a new run should start without Gains")
	game.queue_free()
	await _frames(t, 2)


## A lucky card brings the slot machine first.
func _past_jackpot(t: Node, game: Main) -> void:
	if game._jackpot.visible:
		game._jackpot.skip()
		game._jackpot.skip()
		await _frames(t, 40)


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().physics_frame


## Boss fights hold up the 35-minute minimum, so gear plus Gains must not outgrow this.
func test_strongest_build_stays_under_its_limit(t: Node) -> void:
	for id: String in Db.table("weapons"):
		var full := Boosts.new()
		for stat: String in Db.table("boosts")["caps"]:
			full.add(stat, 9.0)
		var ratio := _damage_in_a_minute(id, full) / _damage_in_a_minute(id, Boosts.new())
		print("%s: strongest build deals %.2f times the damage" % [id, ratio])
		t.check(ratio < 3.2, "%s grew %.2f times" % [id, ratio])


func _damage_in_a_minute(id: String, boosts: Boosts) -> float:
	var weapon := Weapon.new(id, boosts)
	var total := 0.0
	for i in 60 * 60:
		weapon.tick(1.0 / 60.0)
		if weapon.try_fire():
			total += boosts.raised(float(weapon.stats["damage"]) * float(weapon.stats["pellets"]), "damage")
	# A critical hit deals double, so on average its chance is the extra damage.
	total *= 1.0 + boosts.bonus("crit")
	return total
