class_name Main
extends Node3D
## Runs the game from the title card to the ending, and owns the speed test.

enum State { TITLE, ROSTER, BENCH, MALL, PLAY, CHOICE, PAUSED, DEAD, ENDED }

const CAMERA_OFFSET := Vector3(0, 17, 10.5)
const FALL_TIME := 1.1  # Seconds to see the fall before the card covers it
const STRESS_COUNTS: Array[int] = [0, 80, 150, 300]

var state := State.TITLE
var player: Player
var hero := "chad"
var swarm: Swarm
var citizens: Citizens
var mission: Mission
var causes: CauseDirector
var levels: Levels
var cells := BrainCells.new()
var chests := Chests.new(self)
var coins := AuraCoins.new()
## Aura Coins picked up in this run. They are saved whenever the fight stops.
var purse := 0
var kills := 0
var stress := 0

var _fx := Fx.new()
var _gun_fx: GunFx
var _hud := Hud.new()
var _choice := Choice.new()
var _roster := Roster.new()
var _menus := Menus.new()
var _camera := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _world := Environment.new()
var _mall_set: MallSet
## Where leaving the mall leads.
var _mall_from := State.TITLE
var _banked := 0
var _marker := MeshInstance3D.new()
var _meter := SpeedMeter.new()
var _shake := 0.0
var _speed_wait := 0.0


func _ready() -> void:
	var half := float(Db.row("missions", "test_arena")["arena_half_size"])
	_build_world(half)
	swarm = Swarm.new(half)
	citizens = Citizens.new(swarm)
	player = Player.new()
	player.swarm = swarm
	_gun_fx = GunFx.new(player, swarm, _fx)
	for node: Node in [swarm, citizens, cells, coins, _fx, _hud, _choice, _roster, _menus, player, _gun_fx, chests, _camera,
			GameSounds.new(self), GunSounds.new(player, _gun_fx)]:
		add_child(node)
	_camera.fov = 45.0
	swarm.killed.connect(_on_killed)
	swarm.popped.connect(_fx.pop)
	swarm.touched_player.connect(player.take_damage)
	citizens.saved.connect(_on_citizen_saved)
	citizens.bitten.connect(func(at: Vector2) -> void: _fx.number(at, "ACTUALLY...", CitizenMarkers.VIOLET))
	citizens.turned.connect(func(at: Vector2, look: float) -> void: swarm.spawn("follower", at, look))
	player.died.connect(_end.bind(false))
	player.hurt.connect(_hud.show_hurt)
	player.hurt.connect(func() -> void: _shake = 0.35)
	for source: Signal in [_gun_fx.shaken, chests.shaken]:
		source.connect(func(amount: float) -> void: _shake = maxf(_shake, amount))
	player.swung.connect(_on_swung)
	player.crit.connect(func(at: Vector2, amount: float) -> void: _fx.number(at, "%d!" % roundi(amount)))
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
	_menus.resume.connect(_enter.bind(State.PLAY))
	_menus.restart.connect(start)
	_menus.change_hero.connect(_open_roster)
	_menus.quit.connect(_open_title)
	cells.collected.connect(func(amount: int) -> void: levels.add_cells(amount))
	coins.collected.connect(func(amount: int) -> void: purse += amount)
	_choice.picked.connect(_on_picked)
	_choice.reroll_asked.connect(func() -> void:
		if levels.reroll():
			_choice.offer(levels, levels.offers()))
	_open_title()


func start(id := hero) -> void:
	hero = id
	_reset()
	_enter(State.PLAY)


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
	_camera.position = player.position + CAMERA_OFFSET + jolt
	_camera.look_at(player.position + jolt)
	_meter.add(delta)
	_hud.show_coins(purse, delta)
	_hud.refresh(player, mission, levels, causes, kills, delta)
	_hud.show_citizens(citizens, mission, player.flat(), state == State.PLAY)
	_place_marker()
	_speed_wait -= delta
	if _speed_wait <= 0.0:
		_speed_wait = 0.5
		_hud.show_speed(_meter.describe(swarm.count, STRESS_COUNTS[stress]), stress > 0)


func _reset() -> void:
	mission = Mission.new("test_arena")
	mission.finished.connect(_end.bind(true))
	causes = CauseDirector.new()
	causes.announced.connect(_hud.show_banner)
	causes.started.connect(func(cause: Dictionary) -> void: swarm.cause = cause)
	kills = 0
	_bank()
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
	player.position = Vector3.ZERO
	Showcase.light(_sun, _world, Color(1.0, 0.95, 0.88), Color(0.16, 0.14, 0.26))


func _spawn() -> void:
	var wanted := STRESS_COUNTS[stress] if stress > 0 else mission.wanted_alive()
	var missing := wanted - swarm.count
	for n in mini(missing, 6):
		var at := player.flat() + Vector2.from_angle(randf() * TAU) * randf_range(17, 22)
		at = at.clamp(Vector2.ONE * -swarm.half_size, Vector2.ONE * swarm.half_size)
		# Near a wall the point can be pushed on screen. Skip it and try next tick.
		if at.distance_to(player.flat()) > 14.0:
			swarm.spawn("follower", at)


func _on_killed(at: Vector2) -> void:
	kills += 1
	if stress == 0 and state == State.PLAY:
		cells.drop(at)
		if randf() < float(Db.table("mall")["pay"]["drop_chance"]):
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
	_hud.visible = state in [State.PLAY, State.CHOICE]
	_hud.calm(state == State.CHOICE)
	_gun_fx.set_deferred("process_mode", PROCESS_MODE_DISABLED if state in [State.PAUSED, State.CHOICE] else PROCESS_MODE_INHERIT)
	_marker.visible = false
	if _mall_set:
		_mall_set.visible = state == State.MALL
	Input.set_custom_mouse_cursor(Look.crosshair() if state == State.PLAY else null, Input.CURSOR_ARROW, Vector2(24, 24))
	# Deferred, because this can run in the middle of a physics tick. The later call always wins.
	player.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT if state == State.PLAY else Node.PROCESS_MODE_DISABLED)


func _open_title() -> void:
	_open_showcase(State.TITLE)
	_show_hero(hero)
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
	_menus.mall.tell(self, _mall_set)


func _open_showcase(new_state: State) -> void:
	_reset()
	_enter(new_state)
	if new_state == State.MALL:
		return Showcase.fill_mall(swarm, _sun, _world)
	Showcase.fill(swarm, _sun, _world)


func _show_hero(id: String) -> void:
	hero = id
	player.become(id)
	Showcase.pose(player)


func _pause() -> void:
	_enter(State.PAUSED)
	_menus.pause.tell(self)


func _open_choice() -> void:
	_enter(State.CHOICE)
	_choice.offer(levels, levels.offers())


func _on_picked(offer: Levels.Offer) -> void:
	var old_max := player.max_health()
	levels.take(offer)
	player.heal(float(Db.table("boosts")["rules"]["fallback_heal"]) if offer.id == "" else player.max_health() - old_max)
	if levels.waiting > 0:
		_open_choice()
	else:
		player.protect(float(Db.table("boosts")["rules"]["safe_after_pick"]))
		_enter(State.PLAY)


func _on_skill_shown(radius: float) -> void:
	_shake = 0.3
	_fx.ring(player.flat(), radius, Color(player.character["colour"] as String))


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
		Showcase.light(_sun, _world, Color(1.0, 0.72, 0.42), Color(0.98, 0.62, 0.4))
		swarm.clear()
		citizens.clear()


func _place_marker() -> void:
	var row := mission.objective()
	_marker.visible = row["kind"] == "hold" and stress == 0
	if _marker.visible:
		_marker.position = Vector3(mission.target().x, 0.03, mission.target().y)
		_marker.scale = Vector3(float(row["radius"]), 1, float(row["radius"]))


func _build_world(half: float) -> void:
	add_child(Arena.new(half))
	_marker.mesh = Arena.disc(Color(1.0, 0.8, 0.2, 0.35))
	add_child(_marker)
	_sun.rotation_degrees = Vector3(-55, 35, 0)
	add_child(_sun)
	add_child(Showcase.prepare(_world))
