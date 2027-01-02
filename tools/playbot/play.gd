extends Node
## Plays a mission by itself, through the real input actions, and prints how long each part took.
## It is for timing and for catching dead ends. It cannot say whether the game is fun.
##   godot --headless --fixed-fps 60 res://tools/playbot/play.tscn -- [seed] [immortal] [hero=dot] [minutes=25] [crowd=150] [mission=unlearning] [from=2]

var game: Main
var deaths := 0

var _path: Nav
var _path_age := 99.0
var _clock := 0.0
var _index := 0
var _index_since := 0.0
var _minutes := 25.0
var _heading := Vector2.ZERO
var _spin := 1.0
var _stuck := 0.0


func _ready() -> void:
	var hero := "chad"
	var from := 0
	game = load("res://scenes/main.tscn").instantiate()
	for word in OS.get_cmdline_user_args():
		if word.is_valid_int():
			seed(int(word))
		elif word.begins_with("hero="):
			hero = word.trim_prefix("hero=")
		elif word.begins_with("minutes="):
			_minutes = float(word.trim_prefix("minutes="))
		elif word.begins_with("crowd="):
			Settings.crowd = int(word.trim_prefix("crowd="))
		elif word.begins_with("mission="):
			game.mission_id = word.trim_prefix("mission=")
		elif word.begins_with("from="):
			from = int(word.trim_prefix("from="))
	add_child(game)
	game.start(hero)
	if from > 0:
		_skip_to(from)
	game.player.invincible = "immortal" in OS.get_cmdline_user_args()
	game.stage.boss_met.connect(func(row: Dictionary) -> void: _say("met " + row["name"]))
	game.stage.boss_left.connect(func() -> void: _say("boss gone"))
	game.stage.said.connect(func(_at: Vector2, text: String) -> void:
		if "TIE" in text or "QUORUM" in text or "PETUNIAS" in text or "RECESS" in text or "PFFT" in text or "FOUND" in text or "CALM" in text or "TERM" in text or "PROJECT" in text or "SHORTCUT" in text or "SPACE" in text or "LEAD" in text or "BOOKS" in text:
			_say("  " + text))
	_path = Nav.new(game.swarm.half_size)
	_path.reach = 400


func _physics_process(delta: float) -> void:
	_clock += delta
	match game.state:
		Main.State.CHOICE:
			game._choice.picked.emit(game.levels.offers()[0])
			return
		Main.State.DEAD:
			deaths += 1
			_say("DIED in %d" % _index)
			if deaths >= 12:
				get_tree().quit(1)
			game.start()
			return
		Main.State.ENDED:
			_say("FINISHED after %d deaths, %d kills, mission clock %.0f s" % [deaths, game.kills, game.mission.elapsed])
			get_tree().quit()
			return
	if _clock > _minutes * 60.0:
		_say("GAVE UP")
		get_tree().quit(1)
		return
	if game.mission.index != _index:
		_say("finished %d in %.0f s" % [_index, _clock - _index_since])
		_index = game.mission.index
		_index_since = _clock
	_play(delta)


## Starts at a later objective, with the level a run has by then.
func _skip_to(index: int) -> void:
	for i in index * 3:
		game.levels.take(game.levels.offers()[0])
	var at: Array = game.mission.row["objectives"][index]["at"]
	game._checkpoint = {"index": index, "elapsed": 0.0, "kills": 0, "levels": game.levels.save(), "saved": 0, "lost": 0, "at": Vector2(at[0], at[1])}
	game.state = Main.State.DEAD
	game.start()
	_index = index


func _say(text: String) -> void:
	print("%5.0f s  level %2d  health %3.0f  zombies %3d  %s" % [_clock, game.levels.level, game.player.health, game.swarm.count, text])


func _play(delta: float) -> void:
	var me := game.player.flat()
	var goal := _goal(me)
	_path_age += delta
	if _path_age > 0.3:
		_path_age = 0.0
		_path._kind = game.swarm.nav._kind.duplicate()
		_path.empty = false
		_path._goal = -1
		_path.follow(goal, 1 << 20)
	var close := game.swarm.query_circle(me, 3.0)
	var danger := game.stage.warnings.is_danger(me)
	var to_goal := _path.way(me, goal) * clampf(me.distance_to(goal) / 3.0, 0.0, 1.0)
	var crowd := game.swarm.query_circle(me, 8.0)
	var wanted := Vector2.ZERO
	var best := INF
	for i in 17:
		# Standing still, or one of 16 directions: the one with the most room that still gets there.
		var way := Vector2.from_angle(TAU * i / 16.0) if i > 0 else Vector2.ZERO
		if not game.swarm.nav.is_clear(me, me + way * 2.5) or not _inside(me + way * 2.0):
			continue
		var cost := -way.dot(to_goal) * 1.6
		for step: float in [1.2, 3.0]:
			if game.stage.warnings.is_danger(me + way * step):
				cost += 12.0
			for zombie in crowd:
				var gap := (me + way * step).distance_to(game.swarm.position_of(zombie))
				if gap < 3.2:
					cost += (3.2 - gap) * 0.8
		if cost < best:
			best = cost
			wanted = way
	_heading = _heading.lerp(wanted, 0.35)
	_hold("move_left", "move_right", "move_up", "move_down", _heading)
	_stuck = _stuck + delta if game.player.velocity.length() < 0.5 and me.distance_to(goal) > 3.0 else 0.0
	if _stuck > 8.0:
		_say("STUCK at %s going to %s" % [me, goal])
		_stuck = 0.0
	_press("dodge", (danger or close.size() >= 4) and game.player.dodge_wait <= 0.0)
	var packed := game.swarm.query_circle(me, 4.5).size() >= 6
	for i in game.player.skills.size():
		_press("skill_%d" % (i + 1), game.player.skills[i].wait <= 0.0 and packed)
	_press("interact", game.chests.in_reach())
	var aim := _aim_at(me)
	var tight := game.swarm.query_circle(me, 2.8).size()
	_press("swing", tight >= 3)
	if aim != Vector2.INF:
		_hold("aim_left", "aim_right", "aim_up", "aim_down", (aim - me).normalized())
	var weapon := game.player.weapon()
	if game.player.hands_full:
		# Throw it in from the door, or at a crowd that is too close.
		_hold("aim_left", "aim_right", "aim_up", "aim_down", (_path.way(me, goal)).normalized())
		_press("shoot", tight >= 5 or (me.distance_to(goal) < 9.0 and game.swarm.nav.is_clear(me, goal)))
		return
	_hold_button("shoot", aim != Vector2.INF and aim.distance_to(me) < 17.0 and weapon.heat < weapon.heat_capacity() * 0.92)


func _inside(at: Vector2) -> bool:
	var half := game.swarm.half_size - 1.0
	if game.stage.boss and not game.stage.boss.arena.grow(-0.6).has_point(at):
		return false
	return absf(at.x) < half and absf(at.y) < half


func _goal(me: Vector2) -> Vector2:
	var goal := game.mission.target()
	var boss := game.stage.boss
	if boss and boss.open and (not boss is Larry or (boss as Larry).move == Larry.Move.STUNNED):
		return boss.at + (me - boss.at).normalized() * 6.0  # Stunned: close in.
	if boss is Larry:
		# Stand behind the nearest standing planter, seen from Larry.
		var best := goal
		var closest := INF
		for thing in game.stage.level._planters:
			var middle: Vector2 = (thing["area"] as Rect2).get_center()
			if thing["standing"] and middle.distance_to(me) < closest and middle.distance_to(boss.at) > 4.0:
				closest = middle.distance_to(me)
				best = middle + (middle - boss.at).normalized() * 3.0
		return best.clamp(boss.arena.position + Vector2.ONE, boss.arena.end - Vector2.ONE)
	if boss is Tenure and not (boss as Tenure).standing().is_empty():
		var slates := (boss as Tenure).standing()
		slates.sort_custom(func(a: Foe, b: Foe) -> bool: return a.at.distance_to(me) < b.at.distance_to(me))
		return _circle(me, slates[0].at, 5.0)
	if boss is Occupation:
		# Keep a barricade between the hero and both of them.
		for thing in (boss as Occupation).barricades:
			var middle: Vector2 = (thing["area"] as Rect2).get_center()
			var spot := middle + (middle - boss.at).normalized() * 5.0
			if boss.arena.grow(-1.0).has_point(spot) and middle.distance_to(boss.at) > 3.0:
				return spot
	if boss:
		var around := (me - boss.at).normalized().rotated(0.5 * _spin) * 8.0
		var spot := (boss.at + around).clamp(boss.arena.position + Vector2.ONE, boss.arena.end - Vector2.ONE)
		if spot.distance_to(me) < 1.0:
			_spin = -_spin
		return spot
	match game.mission.objective()["kind"]:
		"mascot":
			if me.distance_to(goal) < 11.0:
				return _circle(me, goal, 6.0)
		"scan":
			var scanner := game.stage.scanner
			if scanner.where == Scanner.Where.LYING:
				return scanner.at
			if scanner.where == Scanner.Where.WORKING:
				return _circle(me, goal, 5.0)
		"hold":
			if me.distance_to(goal) < float(game.mission.objective()["radius"]):
				return _circle(me, goal, float(game.mission.objective()["radius"]) * 0.6)
		"boss":
			return goal
	return goal


func _circle(me: Vector2, middle: Vector2, radius: float) -> Vector2:
	for turn: float in [0.6, 0.3, 1.0, -0.6]:
		var spot := middle + (me - middle).normalized().rotated(turn * _spin) * radius
		if game.swarm.nav.is_open(spot) and absf(spot.x) < game.swarm.half_size - 1.5:
			return spot
	_spin = -_spin
	return middle


func _aim_at(me: Vector2) -> Vector2:
	var best := Vector2.INF
	for foe in game.swarm.foes:
		if foe.open and foe.at.distance_to(me) < minf(16.0, best.distance_to(me)) and game.swarm.nav.shot_length(me, (foe.at - me).normalized(), foe.at.distance_to(me)) >= foe.at.distance_to(me) - 0.5:
			best = foe.at
	if best != Vector2.INF and game.swarm.query_circle(me, 2.5).size() < 3:
		return best
	return game.swarm.closest_target(me, 14.0)


func _hold(left: String, right: String, up: String, down: String, way: Vector2) -> void:
	for pair: Array in [[left, -way.x], [right, way.x], [up, -way.y], [down, way.y]]:
		if pair[1] > 0.0:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _hold_button(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _press(action: String, now: bool) -> void:
	if now and not Input.is_action_pressed(action):
		Input.action_press(action)
	else:
		Input.action_release(action)
