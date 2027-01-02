extends RefCounted
## The crowd setting, what it does to balance, and the zombie display.


func test_the_setting_is_the_crowd_at_its_fullest(t: Node) -> void:
	var old := Settings.crowd
	for size: int in [40, 150, 300]:
		Settings.crowd = size
		t.check(CrowdSize.scaled(int(CrowdSize.PLANNED)) == size, "the last stand should have %d zombies" % size)
		t.check(CrowdSize.scaled(18) < CrowdSize.scaled(38), "a mission should still grow")
	t.check(size_ok(), "no mission should plan more than PLANNED")
	Settings.crowd = 300
	t.check(CrowdSize.scaled(70) <= Swarm.MAX, "the biggest crowd should fit")
	Settings.crowd = 80
	var small := [CrowdSize.toughness(), CrowdSize.harm(), CrowdSize.pay()]
	Settings.crowd = 250
	var big := [CrowdSize.toughness(), CrowdSize.harm(), CrowdSize.pay()]
	for i in 3:
		t.check(small[i] > big[i], "one of few zombies should count for more than one of many")
	Settings.crowd = old


func size_ok() -> bool:
	for id: String in Db.table("missions"):
		for goal: Dictionary in Db.row("missions", id)["objectives"]:
			if int(goal.get("alive", 0)) > CrowdSize.PLANNED:
				return false
	return true


func test_presets(t: Node) -> void:
	var old := [Settings.crowd, Settings.sharpness, Settings.effects, Settings.smooth]
	for id in Settings.PRESETS:
		Settings.use_preset(id)
		t.check(Settings.preset() == id, "%s should be recognised" % id)
	Settings.crowd = 130
	t.check(Settings.preset() == "", "an own mix is no preset")
	Settings.crowd = old[0]
	Settings.sharpness = old[1]
	Settings.effects = old[2]
	Settings.smooth = old[3]
	t.check(Settings.preset() == "NORMAL" and Settings.crowd == 150, "150 zombies should be the usual crowd")


func test_hits_are_written_down(t: Node) -> void:
	var swarm := Swarm.new(30.0)
	var marks := ZombieMarks.new()
	swarm.struck.connect(marks.struck)
	swarm.spawn("follower", Vector2(3, 0), 0.42)
	swarm.damage_arc(Vector2(3, 0), Vector2.RIGHT, 360.0, 1.0, 5.0, 0.0)
	var row := swarm.nearest(Vector2(3.2, 0), 1.0)
	t.check(row == 0 and swarm.health_share(0) < 1.0 and is_equal_approx(swarm.seed_of(0), 0.42), "the one aimed at should be found, hurt")
	swarm.damage_arc(Vector2(3, 0), Vector2.RIGHT, 360.0, 1.0, 5.0, 0.0)
	t.check(marks._numbers.size() == 1 and marks._numbers[0].amount == 10.0, "pellets of one shot should add up to one number")
	for i in 60:
		swarm.spawn("follower", Vector2(-20 + i * 0.7, 10))
	swarm.damage_arc(Vector2(0, 10), Vector2.RIGHT, 360.0, 30.0, 5.0, 0.0)
	t.check(marks._numbers.size() <= ZombieMarks.MOST_NUMBERS, "numbers should never pile up")
	t.check(ZombieMarks.name_of(0.42) == ZombieMarks.name_of(0.42) and ZombieMarks.name_of(0.999999).length() > 5, "everybody has a name")
	marks.free()
	swarm.free()


func test_big_things_say_what_to_do(t: Node) -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	game.start("chad")
	var mascot := game.stage.mascot
	t.check(mascot.title() != "" and mascot.hint() == "GET CLOSE" and mascot.stages() == Vector2i(3, 3), "a mascot should call the hero over")
	mascot.step(0.1, mascot.at)
	t.check(mascot.hint().begins_with("STAY CLOSE") and mascot.share() > 0.9, "its shield should count down at the mascot")
	game._pause()
	game._menus.pause.settings.emit()
	var screen := game._menus.settings
	screen._presets["SLOW PC"].pressed.emit()
	screen.age = 1.0
	screen._presets["SLOW PC"].pressed.emit()
	t.check(Settings.crowd == 80 and not Atmosphere.pretty and t.get_viewport().scaling_3d_scale < 0.8, "a preset should work at once, also on a break")
	screen._presets["NORMAL"].pressed.emit()
	t.check(Settings.crowd == 150 and Atmosphere.pretty, "and back")
	game.queue_free()
	await t.get_tree().physics_frame
