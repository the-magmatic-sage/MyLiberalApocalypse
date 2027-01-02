extends RefCounted
## Unlearning University: the scanner, the zombies with a job, both bosses and the shortcuts.
## The whole mission is played by tools/playbot/ with mission=unlearning.

const TICK := 1.0 / 60.0
const ID := "unlearning"


func test_every_objective_can_be_reached_with_the_shortcuts_shut(t: Node) -> void:
	var nav := Nav.new(54.0)
	var level := Campus.new(ID, nav)
	t.add_child(level)
	var row := Db.row("missions", ID)
	nav.reach = 1000
	for index in (row["objectives"] as Array).size():
		level.open_shortcuts(index)
		nav._goal = -1
		nav._working = false
		nav.follow(Vector2(row["start"][0], row["start"][1]), 1 << 20)
		var goal: Dictionary = row["objectives"][index]
		var at := Vector2(goal["at"][0], goal["at"][1])
		t.check(nav.is_open(at) and nav.is_reachable(at), "%s should be reachable on foot" % goal["text"])
	# Everything is open now. No closed pocket: a zombie that starts in one would never get out.
	var shut := 0
	for x in range(-52, 52):
		for y in range(-52, 52):
			var at := Vector2(x + 0.5, y + 0.5)
			shut += int(nav.is_open(at) and not nav.is_reachable(at))
	t.check(shut < 60, "%d metres of open ground are walled in" % shut)
	level.free()


func test_solid_things_keep_out_of_the_fights(t: Node) -> void:
	var nav := Nav.new(54.0)
	var level := Campus.new(ID, nav)
	t.add_child(level)
	var row := Db.row("missions", ID)
	for goal: Dictionary in row["objectives"]:
		if not goal.has("arena"):
			continue
		var a: Array = goal["arena"]
		for x in range(int(a[0]), int(a[2])):
			for y in range(int(a[1]), int(a[3])):
				t.check(nav.is_open(Vector2(x + 0.5, y + 0.5)), "something stands in the arena of %s at %d, %d" % [goal["boss"], x, y])
	for x in range(-3, 4):
		for y in range(38, 45):
			t.check(nav.is_open(Vector2(x, y)), "the hero starts at %d, %d" % [x, y])
	level.free()


func test_shortcuts_open_and_shut_with_the_checkpoint(t: Node) -> void:
	var game := await _game(t)
	var nav := game.swarm.nav
	var hedge := Vector2(24.5, 6.5)
	t.check(not nav.is_open(hedge), "the hedge should be shut at first")
	game.stage.level.open_shortcuts(1)
	t.check(nav.is_open(hedge), "scanning the canteen should open it")
	game.start("chad")
	t.check(not nav.is_open(hedge), "starting over should shut it again")
	await _end(t, game)


func test_the_scanner_is_carried_thrown_and_cannot_be_rushed(t: Node) -> void:
	var game := await _game(t)
	var stage := game.stage
	var scanner := stage.scanner
	var site := game.mission.target()
	scanner._wait = 0.0
	stage.step(TICK, scanner.at)
	t.check(scanner.where == Scanner.Where.CARRIED and game.player.hands_full, "walking over it should pick it up")
	stage.throw(Vector2(0, 30), Vector2(0, -1))
	t.check(scanner.where == Scanner.Where.FLYING and not game.player.hands_full, "throwing should free the hands")
	game.swarm.clear()
	game.swarm.spawn("follower", Vector2(0, 21))
	for i in 60:
		stage.step(TICK, Vector2(40, 40))
	t.check(scanner.where == Scanner.Where.LYING and scanner.at.distance_to(Vector2(0, 21.8)) < 1.0, "it should lie where it landed")
	t.check(game.swarm.count == 0, "whoever it lands on should go down")
	scanner._wait = 0.0
	stage.step(TICK, scanner.at)
	stage.step(TICK, site)
	stage.step(TICK, site)
	t.check(scanner.where == Scanner.Where.WORKING, "at the building it should start by itself")
	for i in 300:
		stage.step(TICK, site + Vector2(20, 0))
	t.check(game.mission.progress < 0.1, "nothing should happen while the hero is away")
	var seconds := 0.0
	while game.mission.index == 0 and seconds < 100.0:
		stage.step(TICK, site)
		seconds += TICK
	t.check(absf(seconds - float(game.mission.row["objectives"][0]["seconds"])) < 1.0, "the scan took %.1f s" % seconds)
	t.check(game.mission.index == 1 and game.has_checkpoint() and scanner.where == Scanner.Where.LYING, "then it should wait for the next building")
	await _end(t, game)


func test_a_lantern_makes_its_neighbours_tougher(t: Node) -> void:
	var swarm := Swarm.new(30.0)
	swarm.spawn("lantern_bearer", Vector2(0, 0))
	swarm.spawn("follower", Vector2(3, 0))
	swarm.spawn("follower", Vector2(20, 0))
	swarm.step(TICK, Vector2(0, 25))
	var before := [swarm._hp[1], swarm._hp[2]]
	swarm._hit(1, 10.0, Vector2.ZERO, Wounds.Kind.BLUNT, 0.0)
	swarm._hit(2, 10.0, Vector2.ZERO, Wounds.Kind.BLUNT, 0.0)
	t.check(is_equal_approx(before[0] - swarm._hp[1], 5.0), "beside the lantern half the harm should land")
	t.check(is_equal_approx(before[1] - swarm._hp[2], 10.0), "far away all of it should")
	swarm.free()


func test_a_fact_checker_disputes_one_gun(t: Node) -> void:
	var game := await _game(t)
	game.swarm.clear()
	game.player.position = Vector3(0, 0, 41)
	game.swarm.spawn("fact_checker", Vector2(0, 34))
	game._elites.step(game.player.flat())
	t.check(game.player.disputed == 0 and is_equal_approx(game.player.gun_power(), 0.5), "the gun in hand should be disputed")
	game.player.draw_gun(1)
	game._elites.step(game.player.flat())
	t.check(is_equal_approx(game.player.gun_power(), 1.0), "the other gun should still work")
	game.swarm.clear()
	game._elites.step(game.player.flat())
	t.check(game.player.disputed == -1, "without the Fact Checker nothing is disputed")
	await _end(t, game)


func test_orders_follow_the_zombie_not_the_row(t: Node) -> void:
	var swarm := Swarm.new(30.0)
	swarm.spawn("follower", Vector2(-10, 0))
	swarm.spawn("student", Vector2(0, 0), -1.0, 7)
	swarm.damage_arc(Vector2(-10, 0), Vector2.DOWN, 360.0, 1.0, 1000.0, 0.0)
	t.check(swarm.tagged(7) == 0, "the student should have moved up")
	t.check(swarm.command(7, Vector2(10, 0), 10.0), "and still take orders")
	for i in 120:
		swarm.step(TICK, Vector2(-20, 0))
	t.check(swarm.position_of(0).distance_to(Vector2(10, 0)) < 0.7, "it should go where it is sent")
	swarm.release(7)
	t.check(swarm.tagged(7) == -1 and swarm.rows_of(Swarm.Kind.STUDENT).is_empty(), "a freed student is nobody's")
	swarm.free()


func test_tenure_falls_in_two_lessons(t: Node) -> void:
	var game := await _game(t, 2)
	var boss := game.stage.boss as Tenure
	t.check(boss != null and not boss.open, "he should be safe while his boards stand")
	var hero := Vector2(36, 8)
	for i in 900:
		game.swarm.step(TICK, hero)
		boss.step(TICK, hero)
	t.check(game.swarm.rows_of(Swarm.Kind.STUDENT).size() <= 12 and boss._everyone().size() >= 6, "the class should fill, up to twelve")
	boss.move = Tenure.Move.TEACH
	for lesson in 2:
		for slate in boss.slates:
			slate.take_hit(1e6)
		t.check(boss._everyone().is_empty(), "smashed boards should free the students")
		boss._left = 9.0
		boss.step(TICK, hero)
		t.check(boss.move == Tenure.Move.STARE and not boss.open, "without boards he should try the hero")
		for i in 130:
			boss.step(TICK, hero)
		t.check(boss.move == Tenure.Move.STUNNED and boss.open, "and lose")
		boss.take_hit(1e6)
		if lesson == 0:
			t.check(boss.health > 0.0 and boss.phase == 2, "no hit should skip the second lesson")
			for i in 60:
				boss.step(TICK, hero)
			t.check(boss.standing().size() == 3 and not boss.open, "then the boards should be back")
	t.check(game.mission.index == 3 and game.stage.boss == null, "two lessons should end it")
	await _end(t, game)


func test_the_twins_can_be_turned_on_each_other(t: Node) -> void:
	var game := await _game(t, 4)
	var boss := game.stage.boss as Occupation
	boss._pause = 1e6
	for i in 2:
		boss.twins[i].at = Vector2(-2 + 4 * i, -30)
		boss.twins[i].start(Protester.Move.WALK, 0.0)
	var before := boss.health
	boss.twins[0].take_hit(100.0)
	t.check(is_equal_approx(before - boss.health, 50.0), "side by side they should shrug off half")
	boss._land(Vector2(0, -25))
	t.check(not game.swarm.nav.is_open(Vector2(0, -25)), "a barricade should stop feet")
	for i in 240:
		if boss.twins[0].move != Protester.Move.FIGHT:
			boss.step(TICK, Vector2(0, -19))
	t.check(boss.twins.all(func(twin: Protester) -> bool: return twin.move == Protester.Move.FIGHT), "both stuck at one barricade should start a fight")
	before = boss.health
	for i in 60:
		boss.step(TICK, Vector2(0, -19))
	t.check(before - boss.health > 50.0, "they should hurt each other")
	for i in 400:
		boss.step(TICK, Vector2(0, -19))
	t.check(boss.barricades.is_empty() and game.swarm.nav.is_open(Vector2(0, -25)), "the barricade should not survive it")
	boss.twins[0].take_hit(1e6)
	t.check(boss.up().size() == 1 and is_equal_approx(boss.health, float(boss.row["health"]) * 0.5), "at half one should fall and the other keep the rest")
	boss.up()[0].take_hit(1e6)
	t.check(game.mission.index == 5 and game.stage.boss == null, "without the second it should be over")
	await _end(t, game)


func test_a_sit_in_only_works_from_the_front(t: Node) -> void:
	var game := await _game(t, 4)
	var boss := game.stage.boss as Occupation
	boss._pause = 1e6
	var twin := boss.twins[0]
	twin.at = Vector2(0, -25)
	twin.facing = Vector2(0, 1)
	twin.start(Protester.Move.SIT, 5.0)
	boss._hero = Vector2(0, -18)
	var before := boss.health
	twin.take_hit(100.0)
	t.check(boss.health == before, "nothing should land from the front")
	boss._hero = Vector2(0, -32)
	twin.take_hit(100.0)
	t.check(is_equal_approx(before - boss.health, 160.0), "from behind more should")
	await _end(t, game)


func test_the_van_drives_on(t: Node) -> void:
	var holder := Node.new()
	t.add_child(holder)
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.hero = "dot"
	holder.add_child(game)
	t.check(game.next_stop() == ID, "Tennessee comes after Texas")
	game.travel(game.next_stop(), true)
	await t.get_tree().process_frame
	t.check(holder.get_child_count() == 1, "the old place should be gone")
	var next := holder.get_child(0) as Main
	t.check(next.mission_id == ID and next.hero == "dot" and next.state == Main.State.PLAY, "the same hero should be at the next stop")
	t.check(next.next_stop() == "", "the road ends here for now")
	holder.queue_free()
	await t.get_tree().physics_frame


## One shot goes through both. The first falls and leaves the list while the shot is still on its way.
func test_a_shot_through_a_falling_foe(t: Node) -> void:
	var swarm := Swarm.new(20)
	t.add_child(swarm)
	var behind := Frail.new()
	for foe: Frail in [Frail.new(), behind]:
		foe.swarm = swarm
		t.add_child(foe)
		foe.at = Vector2(0, 4.0 + swarm.foes.size() * 4.0)
		swarm.foes.append(foe)
	swarm.damage_ray(Vector2.ZERO, Vector2(0, 1), 18, 10, 0, 5)
	t.check(behind.hits == 1 and swarm.foes.is_empty(), "the one behind should be hit as well")
	behind.queue_free()
	swarm.queue_free()


class Frail:
	extends Foe
	var swarm: Swarm
	var hits := 0

	func take_hit(amount: float) -> void:
		super(amount)
		hits += 1
		swarm.foes.erase(self)


## The real scene, on the given objective with the hero standing at it.
func _game(t: Node, index := 0) -> Main:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = ID
	t.add_child(game)
	game.start("chad")
	if index > 0:
		var at: Array = game.mission.row["objectives"][index]["at"]
		game._checkpoint = {"index": index, "elapsed": 0.0, "kills": 0, "levels": game.levels.save(), "saved": 0, "lost": 0, "at": Vector2(at[0], at[1])}
		game.state = Main.State.DEAD
		game.start()
	game.player.invincible = true
	for i in 3:
		await t.get_tree().physics_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	return game


func _end(t: Node, game: Main) -> void:
	game.queue_free()
	await t.get_tree().physics_frame
