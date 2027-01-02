class_name Main
extends Node3D
## Runs the game from the title card to the ending, and owns the speed test.

enum State { TITLE, ROSTER, BENCH, MALL, PLAY, CHOICE, PAUSED, DEAD, ENDED }

const CAMERA_OFFSET := Vector3(0, 17, 10.5)
## How near the camera's middle may come to the edge of the map: sides, north, south.
## Closer than this, the land outside the walls fills the screen.
const EDGE_SIDE := 10.0
const EDGE_NORTH := 8.0
const EDGE_SOUTH := 6.0
const FALL_TIME := 1.1  # Seconds to see the fall before the card covers it
const STRESS_COUNTS: Array[int] = [0, 80, 150, 300]

## The stops of the route that can be played, in order.
const ROUTE: Array[String] = ["pleasant_acres", "unlearning"]

## Set before the scene starts. Tests use the small grey "test_arena".
var mission_id := "pleasant_acres"
var state := State.TITLE
var player: Player
var hero := "chad"
var swarm: Swarm
var citizens: Citizens
var mission: Mission
var stage: Stage
var causes: CauseDirector
var levels: Levels
var cells := BrainCells.new()
var chests := Chests.new(self)
var coins := AuraCoins.new()
## Aura Coins picked up in this run. They are saved whenever the fight stops.
var purse := 0
var music := Music.new()
var kills := 0
var stress := 0

var _fx := Fx.new()
var _gun_fx: GunFx
var _elites: Elites
var _hud := Hud.new()
var _choice := Choice.new()
var _jackpot := Jackpot.new()
## The cards of this level-up, while the slot machine shows them.
var _dealt: Array[Levels.Offer] = []
var _roster := Roster.new()
var _menus := Menus.new()
var _camera := Camera3D.new()
var _mall_set: MallSet
## Where leaving the mall leads.
var _mall_from := State.TITLE
var _banked := 0
var _air: Atmosphere
var _shadows: SoftShadows
var _marker := MeshInstance3D.new()
var _meter := SpeedMeter.new()
var _shake := 0.0
var _speed_wait := 0.0
## Where a death restarts: the objective, time, kills and everything learned. Empty before the first one.
var _checkpoint: Dictionary = {}


func _ready() -> void:
	var place: Dictionary = Db.row("missions", mission_id)
	var half := float(Db.row("maps", place["map"])["half"] if place.has("map") else place["arena_half_size"])
	swarm = Swarm.new(half)
	stage = Stage.new(swarm)
	if place.has("map"):
		stage.level = Campus.new(place["map"], swarm.nav) if Db.row("maps", place["map"]).get("style") == "campus" else Level.new(place["map"], swarm.nav)
		add_child(stage.level)
	else:
		add_child(Arena.new(half))
	_build_world(half)
	citizens = Citizens.new(swarm)
	player = Player.new()
	player.swarm = swarm
	_gun_fx = GunFx.new(player, swarm, _fx)
	_elites = Elites.new(swarm, player)
	for node: Node in [swarm, _elites, stage, citizens, cells, coins, _fx, _hud, _choice, _jackpot, _roster, _menus, player, _gun_fx, chests, _camera,
			GameSounds.new(self), GunSounds.new(player, _gun_fx), music, Conductor.new(self)]:
		add_child(node)
	_camera.fov = 45.0
	swarm.killed.connect(_on_killed)
	swarm.popped.connect(_fx.pop)
	swarm.touched_player.connect(player.take_damage)
	citizens.saved.connect(_on_citizen_saved)
	citizens.bitten.connect(func(at: Vector2) -> void: _fx.number(at, "ACTUALLY...", CitizenMarkers.VIOLET))
	citizens.turned.connect(func(at: Vector2, look: float) -> void: swarm.spawn("follower", at, look))
	stage.hero_struck.connect(player.take_damage)
	stage.hero_shoved.connect(player.shove)
	stage.hands_changed.connect(func(full: bool) -> void: player.hands_full = full)
	player.threw.connect(stage.throw)
	_elites.said.connect(func(at: Vector2, text: String) -> void: _fx.number(at, text, Elites.RED))
	stage.shook.connect(func(amount: float) -> void: _shake = maxf(_shake, amount))
	stage.said.connect(func(at: Vector2, text: String) -> void: _fx.number(at, text, Color.WHITE))
	stage.burst.connect(func(at: Vector2, radius: float) -> void:
		_fx.ring(at, radius, Color(1.0, 0.9, 0.7))
		_fx.pop(Vector3(at.x, 1.0, at.y)))
	stage.boss_met.connect(func(row: Dictionary) -> void: _hud.boss.open(row["name"], row["line"], int(row["phases"])))
	stage.boss_hurt.connect(_hud.boss.set_share)
	stage.boss_left.connect(_hud.boss.close)
	player.died.connect(_end.bind(false))
	player.hurt.connect(_hud.show_hurt)
	player.hurt.connect(func() -> void: _shake = 0.35)
	for source: Signal in [_gun_fx.shaken, chests.shaken]:
		source.connect(func(amount: float) -> void: _shake = maxf(_shake, amount))
	player.swung.connect(_on_swung)
	swarm.struck.connect(_hud.marks.struck)
	player.crit.connect(func(at: Vector2, _amount: float) -> void: _hud.marks.critical(at))
	player.companion_fired.connect(func(from: Vector2, to: Vector2) -> void: _fx.line(from, to))
	player.skill_shown.connect(_on_skill_shown)
	_roster.picked.connect(start)
	_roster.shown.connect(_show_hero)
	_roster.closed.connect(_open_title)
	_roster.bench.connect(_open_bench)
	_menus.leave_bench.connect(_open_roster)
	_menus.play.connect(_open_roster)
	_menus.shop.connect(_open_mall)
	_roster.shop.connect(_open_mall)
	_menus.leave_mall.connect(func() -> void:
		hero = _menus.mall.hero
		if _mall_from == State.TITLE:
			_open_title()
		else:
			_open_roster())
	_menus.next_stop.connect(func() -> void: travel.call_deferred(next_stop(), true))
	_menus.change_stop.connect(func() -> void: travel.call_deferred(ROUTE[(ROUTE.find(mission_id) + 1) % ROUTE.size()], false))
	_menus.resume.connect(_enter.bind(State.PLAY))
	_menus.restart.connect(start)
	_menus.change_hero.connect(_open_roster)
	_menus.quit.connect(_open_title)
	cells.collected.connect(func(amount: int) -> void: levels.add_cells(amount))
	coins.collected.connect(func(amount: int) -> void: purse += amount)
	_choice.picked.connect(_on_picked)
	_choice.reroll_asked.connect(func() -> void:
		if levels.reroll():
			_choice.close()
			_show_cards(levels.offers()))
	_jackpot.done.connect(func() -> void: _choice.offer(levels, _dealt))
	_open_title()


## With a hero it starts the mission over. Without one, after a death, it goes back to the checkpoint.
func start(id := "") -> void:
	if id != "" or state != State.DEAD:
		_checkpoint = {}
	if id != "":
		hero = id
	_reset()
	_enter(State.PLAY)


## Where the van goes after this mission, or nothing when the road ends here for now.
func next_stop() -> String:
	var index := ROUTE.find(mission_id) + 1
	return ROUTE[index] if index > 0 and index < ROUTE.size() else ""


## Another place is another Main: nothing of this one is kept but the hero.
func travel(to: String, straight_in: bool) -> void:
	_bank()
	var road := get_parent()
	var tree := get_tree()
	var was_scene := tree.current_scene == self
	var next: Main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	next.mission_id = to
	next.hero = hero
	road.remove_child(self)
	road.add_child(next)
	if was_scene:
		tree.current_scene = next
	if straight_in:
		next.start(next.hero)
	queue_free()


func has_checkpoint() -> bool:
	return not _checkpoint.is_empty()


func set_stress(level: int) -> void:
	stress = level
	player.invincible = level > 0
	swarm.clear()
	citizens.clear()
	cells.clear()
	coins.clear()
	_meter.reset()


func _unhandled_input(event: InputEvent) -> void:
	if state == State.PLAY and event.is_action_pressed("pause"):
		_pause()
	elif state == State.PLAY and event.is_action_pressed("speed_test"):
		set_stress((stress + 1) % STRESS_COUNTS.size())
	if event.is_action_pressed("effects"):
		_air.toggle()
		_meter.reset()


## Looking away from the game takes a break instead of losing the run.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAY and stress == 0:
		_pause()


func _physics_process(delta: float) -> void:
	if state in [State.TITLE, State.ROSTER, State.BENCH, State.MALL, State.PLAY]:
		swarm.step(delta, player.flat())
	if state != State.PLAY:
		return
	citizens.step(delta, player.flat())
	_spawn()
	causes.tick(delta)
	if stress == 0:
		stage.step(delta, player.flat())
		_elites.step(player.flat())
		if mission.fighting:
			# Whatever shoves the hero, the tape holds.
			var inside := player.flat().clamp(mission.arena().position, mission.arena().end)
			player.position = Vector3(inside.x, player.position.y, inside.y)
		# A boss or a warning may just have ended the run.
		if state != State.PLAY:
			return
		mission.tick(delta, player.flat())
		cells.step(delta, player.flat(), player.pickup_radius())
		coins.step(delta, player.flat(), player.pickup_radius())
	# Chad may have died or finished during this tick.
	if levels.waiting > 0 and state == State.PLAY:
		_open_choice()


func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 1.6)
	if state == State.BENCH:
		return Showcase.bench(_camera, player, _menus.bench.turned)
	if state == State.MALL:
		return Showcase.mall(_camera, player, _menus.mall.turned)
	if state in [State.TITLE, State.ROSTER]:
		return Showcase.place(_camera, player, Showcase.TITLE_SIDE if state == State.TITLE else Showcase.FILE_SIDE)
	var jolt := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * _shake * Settings.shake
	var middle := view_middle()
	_camera.position = Vector3(middle.x, player.position.y, middle.y) + CAMERA_OFFSET + jolt
	_camera.look_at(_camera.position - CAMERA_OFFSET)
	RenderingServer.global_shader_parameter_set("hero_at", player.flat())
	_meter.add(delta)
	_hud.show_coins(purse, delta)
	_hud.refresh(player, mission, levels, causes, kills, delta)
	_hud.show_world(self, delta)
	_lay_shadows()
	_place_marker()
	_speed_wait -= delta
	if _speed_wait <= 0.0:
		_speed_wait = 0.5
		var eased := _air.watch(_meter.average(), 0.5) if state == State.PLAY else ""
		if eased != "":
			_meter.reset()
			_hud.notice(eased, "To keep the game fast. Change it in Settings.")
		_hud.show_speed(_meter.describe(swarm.count, STRESS_COUNTS[stress]) + _air.describe(), stress > 0)


func _reset() -> void:
	mission = Mission.new(mission_id, _checkpoint.get("index", 0))
	mission.elapsed = _checkpoint.get("elapsed", 0.0)
	mission.finished.connect(_end.bind(true))
	mission.objective_changed.connect(func(_text: String) -> void: _reach_checkpoint())
	causes = CauseDirector.new()
	causes.announced.connect(_hud.show_banner)
	causes.started.connect(func(cause: Dictionary) -> void: swarm.cause = cause)
	kills = _checkpoint.get("kills", 0)
	_bank()
	if not has_checkpoint():
		purse = 0
		_banked = 0
	swarm.cause = {}
	_hud.clear_banner()
	set_stress(0)
	player.become(hero)
	levels = Levels.new(player.boosts, 0, player.character["favours"])
	var prepared: Dictionary = player.character.get("prepared", {})
	levels.rerolls += int(prepared.get("rerolls", 0))
	levels.waiting = int(prepared.get("gains", 0))
	if has_checkpoint():
		levels.restore(_checkpoint["levels"])
		player.health = player.max_health()
		citizens.saved_count = _checkpoint["saved"]
		citizens.lost_count = _checkpoint["lost"]
	var from: Vector2 = _checkpoint.get("at", Vector2(mission.row["start"][0], mission.row["start"][1]) if mission.row.has("start") else Vector2.ZERO)
	player.position = Vector3(from.x, 0, from.y)
	swarm.foes.clear()
	player.hands_full = false
	player.disputed = -1
	player.burden = float(mission.row.get("scanner", {}).get("carry_speed", 1.0))
	stage.enter(mission)
	_air.daylight()


## Every finished objective is a checkpoint, with a breather.
func _reach_checkpoint() -> void:
	player.heal(float(mission.row.get("checkpoint_heal", 0)))
	_checkpoint = {"index": mission.index, "elapsed": mission.elapsed, "kills": kills, "levels": levels.save(),
		"at": player.flat(), "saved": citizens.saved_count, "lost": citizens.lost_count}


## The spot the camera looks at: the hero, held back from the edge of the map.
func view_middle() -> Vector2:
	var at := player.flat()
	var half := swarm.half_size
	return Vector2(clampf(at.x, EDGE_SIDE - half, half - EDGE_SIDE), clampf(at.y, EDGE_NORTH - half, half - EDGE_SOUTH))


func _spawn() -> void:
	var wanted := STRESS_COUNTS[stress] if stress > 0 else stage.wanted_alive()
	var missing := wanted - swarm.count
	for n in mini(missing, 6):
		# Around the view, which is not always around the hero, so nobody appears on screen.
		var at := view_middle() + Vector2.from_angle(randf() * TAU) * randf_range(17, 22)
		at = at.clamp(Vector2.ONE * -swarm.half_size, Vector2.ONE * swarm.half_size)
		# Near a wall the point can be pushed on screen. Skip it and try next tick.
		if minf(at.distance_to(player.flat()), at.distance_to(view_middle())) > 14.0 and swarm.nav.is_open(at) and swarm.nav.is_reachable(at):
			swarm.spawn(stage.next_enemy() if stress == 0 else "follower", at)


func _on_killed(at: Vector2) -> void:
	kills += 1
	if stress == 0 and state == State.PLAY:
		if randf() < float(mission.row.get("cell_chance", 1.0)) * CrowdSize.pay():
			cells.drop(at)
		if randf() < float(Db.table("mall")["pay"]["drop_chance"]) * CrowdSize.pay():
			coins.drop(at, int(Db.table("mall")["pay"]["coin"]))
		mission.add_kill()
		var healed := Skill.meal(player, kills)
		if healed > 0:
			_fx.number(player.flat(), "+%d" % healed, Color(0.45, 1.0, 0.5))


func _on_citizen_saved(at: Vector2) -> void:
	_fx.number(at, "THANK YOU!", CitizenMarkers.GREEN)
	_fx.ring(at, float(Db.table("citizens")["save_radius"]), CitizenMarkers.GREEN)
	var amount := 0 if stress > 0 else int(Db.table("citizens")["cells"])
	for i in amount:
		cells.drop(at + Vector2.from_angle(TAU * i / amount) * 0.9)
	if stress == 0:
		coins.drop(at, int(Db.table("mall")["pay"]["citizen"]))


## Puts what was picked up since the last time into the savings.
func _bank() -> void:
	if purse > _banked:
		Progress.earn(purse - _banked)
		_banked = purse


## Closes every screen, then shows what belongs to the new state.
func _enter(new_state: State) -> void:
	state = new_state
	if state not in [State.PLAY, State.CHOICE]:
		_bank()
	_menus.close_all()
	_roster.close()
	_choice.close()
	_jackpot.close()
	_hud.visible = state in [State.PLAY, State.CHOICE]
	_hud.calm(state == State.CHOICE)
	_gun_fx.set_deferred("process_mode", PROCESS_MODE_DISABLED if state in [State.PAUSED, State.CHOICE] else PROCESS_MODE_INHERIT)
	_marker.visible = false
	# The mall stands where the middle of the map is.
	stage.visible = state != State.MALL
	if stage.level:
		stage.level.visible = state != State.MALL
	if _mall_set:
		_mall_set.visible = state == State.MALL
	Input.set_custom_mouse_cursor(Look.crosshair() if state == State.PLAY else null, Input.CURSOR_ARROW, Vector2(24, 24))
	# Deferred, because this can run in the middle of a physics tick. The later call always wins.
	player.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT if state == State.PLAY else Node.PROCESS_MODE_DISABLED)


func _open_title() -> void:
	_open_showcase(State.TITLE)
	_show_hero(hero)
	_menus.title.name_stop(mission.row["name"])
	_menus.title.open()


func _open_roster() -> void:
	_open_showcase(State.ROSTER)
	_roster.open()


func _open_bench() -> void:
	_open_showcase(State.BENCH)
	_show_hero(hero)
	_menus.bench.tell(player)


func _open_mall() -> void:
	_mall_from = State.TITLE if state == State.TITLE else State.ROSTER
	_open_showcase(State.MALL)
	if _mall_set == null:
		_mall_set = MallSet.new()
		add_child(_mall_set)
	_mall_set.visible = true
	# From hero select it is about this hero.
	_menus.mall.tell(self, _mall_set, MallScreen.LOCKER if _mall_from == State.ROSTER else "")


func _open_showcase(new_state: State) -> void:
	_checkpoint = {}
	_reset()
	player.position = Vector3.ZERO if new_state == State.MALL else Showcase.SPOT
	_enter(new_state)
	if new_state == State.MALL:
		return Showcase.fill_mall(swarm, _air)
	Showcase.fill(swarm, _air)


func _show_hero(id: String) -> void:
	hero = id
	player.become(id)
	Showcase.pose(player)


func _pause() -> void:
	_enter(State.PAUSED)
	_menus.pause.tell(self)


func _open_choice() -> void:
	_enter(State.CHOICE)
	_show_cards(levels.offers())


## The best cards come out of a slot machine first. The others are dealt at once.
func _show_cards(offers: Array[Levels.Offer]) -> void:
	_dealt = offers
	if _dealt.any(Jackpot.is_best):
		_jackpot.spin(_dealt)
	else:
		_choice.offer(levels, _dealt)


func _on_picked(offer: Levels.Offer) -> void:
	var old_max := player.max_health()
	levels.take(offer)
	player.heal(float(Db.table("boosts")["rules"]["fallback_heal"]) if offer.id == "" else player.max_health() - old_max)
	if levels.waiting > 0:
		_open_choice()
	else:
		player.protect(float(Db.table("boosts")["rules"]["safe_after_pick"]))
		_enter(State.PLAY)


func _on_skill_shown(skill: Skill, at: Vector2, radius: float) -> void:
	_shake = maxf(_shake, 0.06 if skill.row["kind"] == "burn" else 0.3)
	if radius > 0.0:
		_fx.ring(at, radius, Color(player.character["colour"] as String))


func _on_swung(hits: int) -> void:
	if hits > 0:
		_shake = 0.4
		_fx.hit_stop()


func _end(won: bool) -> void:
	if not won:
		state = State.DEAD
		player.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
		await get_tree().create_timer(FALL_TIME).timeout
		if state != State.DEAD:
			return
	if won and stress == 0:
		purse += int(Db.table("mall")["pay"]["won"])
	_enter(State.ENDED if won else State.DEAD)
	_menus.results.tell(won, self)
	if won:
		_air.ending()
		swarm.clear()
		citizens.clear()


func _place_marker() -> void:
	var row := mission.objective()
	_marker.visible = (row["kind"] in ["hold", "reach"] or (row["kind"] == "scan" and not mission.scanning)) and stress == 0
	if _marker.visible:
		_marker.position = Vector3(mission.target().x, 0.03, mission.target().y)
		_marker.scale = Vector3(float(row["radius"]), 1, float(row["radius"]))


func _build_world(half: float) -> void:
	_marker.mesh = Arena.disc(Color(1.0, 0.8, 0.2, 0.35))
	add_child(_marker)
	if stage.level == null:
		Terrain.clear_air()
	_air = Atmosphere.new(stage.level != null, stage.level.map.get("hour", "dusk") if stage.level else "dusk")
	add_child(_air)
	_shadows = SoftShadows.new(half)
	add_child(_shadows)


func _lay_shadows() -> void:
	_shadows.begin()
	_shadows.add(player.flat())
	stage.lay_shadows(_shadows)
	for citizen in citizens.slots:
		if citizen:
			_shadows.add(citizen.at)
	for i in swarm.count:
		_shadows.add(swarm.position_of(i))
	_shadows.finish()
