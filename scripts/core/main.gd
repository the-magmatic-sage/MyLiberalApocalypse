class_name Main
extends Node3D
## Runs the game from the title card to the ending, and owns the speed test.

enum State { TITLE, ROSTER, PLAY, CHOICE, DEAD, ENDED }

const CAMERA_OFFSET := Vector3(0, 17, 10.5)
const STRESS_COUNTS: Array[int] = [0, 80, 150, 300]
const TITLE_TEXT := "MY LIBERAL APOCALYPSE\n\nWASD move   Mouse aim   Left click shoot\nRight click heavy swing   Space dodge\nR skill   F swap weapon\nT speed test\n\nClick to choose your hero"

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
var kills := 0
var stress := 0

var _fx := Fx.new()
var _hud := Hud.new()
var _choice := Choice.new()
var _roster := Roster.new()
var _camera := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _world := Environment.new()
var _marker := MeshInstance3D.new()
var _meter := SpeedMeter.new()
var _shake := 0.0
var _card_age := 0.0
var _speed_wait := 0.0
var _boss_bar := BossBar.new()
var _pointer := ObjectivePointer.new()
## Where a death restarts: the objective, time, kills and everything learned. Empty before the first one.
var _checkpoint: Dictionary = {}


func _ready() -> void:
	var place: Dictionary = Db.row("missions", mission_id)
	var half := float(Db.row("maps", place["map"])["half"] if place.has("map") else place["arena_half_size"])
	swarm = Swarm.new(half)
	stage = Stage.new(swarm)
	if place.has("map"):
		stage.level = Level.new(place["map"], swarm.nav)
		add_child(stage.level)
	else:
		add_child(Arena.new(half))
	_build_world()
	citizens = Citizens.new(swarm)
	player = Player.new()
	player.swarm = swarm
	for node: Node in [swarm, stage, citizens, cells, _fx, _hud, _choice, _roster, player, _camera]:
		add_child(node)
	_hud.add_child(_boss_bar)
	_hud.add_child(_pointer)
	_hud.move_child(_boss_bar, 0)
	_hud.move_child(_pointer, 0)
	_camera.fov = 45.0
	swarm.killed.connect(_on_killed)
	swarm.touched_player.connect(player.take_damage)
	citizens.saved.connect(_on_citizen_saved)
	citizens.bitten.connect(func(at: Vector2) -> void: _fx.number(at, "ACTUALLY...", CitizenMarkers.VIOLET))
	citizens.turned.connect(func(at: Vector2, look: float) -> void: swarm.spawn("follower", at, look))
	stage.hero_struck.connect(player.take_damage)
	stage.shook.connect(func(amount: float) -> void: _shake = maxf(_shake, amount))
	stage.said.connect(func(at: Vector2, text: String) -> void: _fx.number(at, text, Color.WHITE))
	stage.burst.connect(func(at: Vector2, radius: float) -> void:
		_fx.ring(at, radius, Color(1.0, 0.9, 0.7))
		_fx.pop(at))
	stage.boss_met.connect(func(row: Dictionary) -> void: _boss_bar.open(row["name"], row["line"], int(row["phases"])))
	stage.boss_hurt.connect(_boss_bar.set_share)
	stage.boss_left.connect(_boss_bar.close)
	player.died.connect(_on_died)
	player.hurt.connect(func() -> void: _shake = 0.35)
	player.shot.connect(_on_shot)
	player.swung.connect(_on_swung)
	player.crit.connect(func(at: Vector2, amount: float) -> void: _fx.number(at, "%d!" % roundi(amount)))
	player.companion_fired.connect(_fx.line)
	player.skill_shown.connect(_on_skill_shown)
	_roster.picked.connect(start)
	cells.collected.connect(func(amount: int) -> void: levels.add_cells(amount))
	_choice.picked.connect(_on_picked)
	_choice.reroll_asked.connect(_on_reroll)
	_reset()
	_show_card(State.TITLE, TITLE_TEXT)


## With a hero it starts the mission over. Without one, after a death, it goes back to the checkpoint.
func start(id := "") -> void:
	if id != "" or state != State.DEAD:
		_checkpoint = {}
	if id != "":
		hero = id
	_roster.close()
	_reset()
	state = State.PLAY
	# Deferred like the line that disables Chad, so the later call always wins.
	player.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT)
	_hud.hide_card()


func has_checkpoint() -> bool:
	return not _checkpoint.is_empty()


func set_stress(level: int) -> void:
	stress = level
	player.invincible = level > 0
	swarm.clear()
	citizens.clear()
	cells.clear()
	_meter.reset()


func _unhandled_input(event: InputEvent) -> void:
	if state in [State.TITLE, State.DEAD, State.ENDED] and _card_age > 0.6 and event.is_action_pressed("shoot"):
		if state == State.DEAD:
			start()
		else:
			_open_roster()
	elif state == State.PLAY and event.is_action_pressed("speed_test"):
		set_stress((stress + 1) % STRESS_COUNTS.size())


func _physics_process(delta: float) -> void:
	if state != State.PLAY:
		return
	swarm.step(delta, player.flat())
	citizens.step(delta, player.flat())
	_spawn()
	causes.tick(delta)
	if stress == 0:
		stage.step(delta, player.flat())
		if mission.fighting:
			# Whatever shoves the hero, the tape holds.
			var inside := player.flat().clamp(mission.arena().position, mission.arena().end)
			player.position = Vector3(inside.x, player.position.y, inside.y)
		# A boss or a warning may just have ended the run.
		if state != State.PLAY:
			return
		mission.tick(delta, player.flat())
		cells.step(delta, player.flat(), player.pickup_radius())
	# Chad may have died or finished during this tick.
	if levels.waiting > 0 and state == State.PLAY:
		_open_choice()


func _process(delta: float) -> void:
	_card_age += delta
	_shake = maxf(0.0, _shake - delta * 1.6)
	var jolt := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * _shake
	_camera.position = player.position + CAMERA_OFFSET + jolt
	_camera.look_at(player.position + jolt)
	_meter.add(delta)
	_hud.refresh(player, mission, levels, causes.next_in, delta)
	_hud.show_citizens(citizens, player.flat(), state == State.PLAY)
	_place_marker()
	_pointer.refresh(mission.target() if state == State.PLAY and mission.row.has("map") and not mission.fighting else Vector2.INF, player.flat())
	_speed_wait -= delta
	if _speed_wait <= 0.0:
		_speed_wait = 0.5
		_hud.show_speed("%.0f fps   slowest 1%%: %.0f   zombies: %d   draw calls: %d%s" % [
			_meter.average(), _meter.low(), swarm.count,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"\nSPEED TEST %d (T for next)" % STRESS_COUNTS[stress] if stress > 0 else ""])


func _reset() -> void:
	mission = Mission.new(mission_id, _checkpoint.get("index", 0))
	mission.elapsed = _checkpoint.get("elapsed", 0.0)
	mission.finished.connect(_on_finished)
	mission.objective_changed.connect(func(_text: String) -> void: _reach_checkpoint())
	causes = CauseDirector.new()
	causes.announced.connect(_hud.show_banner)
	causes.started.connect(func(cause: Dictionary) -> void: swarm.cause = cause)
	kills = _checkpoint.get("kills", 0)
	swarm.cause = {}
	swarm.clear()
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
	_choice.close()
	var from: Vector2 = _checkpoint.get("at", Vector2(mission.row["start"][0], mission.row["start"][1]) if mission.row.has("start") else Vector2.ZERO)
	player.position = Vector3(from.x, 0, from.y)
	swarm.foes.clear()
	stage.enter(mission)
	_sun.light_color = Color("ffc878") if stage.level else Color(1.0, 0.95, 0.88)
	_world.background_color = Color("b0754a") if stage.level else Color(0.16, 0.14, 0.26)


## Every finished objective is a checkpoint, with a breather.
func _reach_checkpoint() -> void:
	player.heal(float(mission.row.get("checkpoint_heal", 0)))
	_checkpoint = {"index": mission.index, "elapsed": mission.elapsed, "kills": kills, "levels": levels.save(),
		"at": player.flat(), "saved": citizens.saved_count, "lost": citizens.lost_count}


func _spawn() -> void:
	var wanted := STRESS_COUNTS[stress] if stress > 0 else stage.wanted_alive()
	var missing := wanted - swarm.count
	for n in mini(missing, 6):
		var at := player.flat() + Vector2.from_angle(randf() * TAU) * randf_range(17, 22)
		at = at.clamp(Vector2.ONE * -swarm.half_size, Vector2.ONE * swarm.half_size)
		# Near a wall the point can be pushed on screen. Skip it and try next tick.
		if at.distance_to(player.flat()) > 14.0 and swarm.nav.is_open(at) and swarm.nav.is_reachable(at):
			swarm.spawn("follower", at)


func _on_killed(at: Vector2) -> void:
	kills += 1
	_fx.pop(at)
	if stress == 0 and state == State.PLAY:
		if randf() < float(mission.row.get("cell_chance", 1.0)):
			cells.drop(at)
		mission.add_kill()
		var meal: Dictionary = player.character.get("meal", {})
		if not meal.is_empty() and kills % int(meal["kills"]) == 0:
			player.heal(float(meal["heal"]))
			_fx.number(player.flat(), "+%d" % int(meal["heal"]), Color(0.45, 1.0, 0.5))


func _on_citizen_saved(at: Vector2) -> void:
	_fx.number(at, "THANK YOU!", CitizenMarkers.GREEN)
	_fx.ring(at, float(Db.table("citizens")["save_radius"]), CitizenMarkers.GREEN)
	if stress > 0:
		return
	var amount := int(Db.table("citizens")["cells"])
	for i in amount:
		cells.drop(at + Vector2.from_angle(TAU * i / amount) * 0.9)


func _open_roster() -> void:
	state = State.ROSTER
	_hud.hide_card()
	_roster.open()


func _open_choice() -> void:
	state = State.CHOICE
	player.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	_choice.open(levels, levels.offers())


func _on_picked(offer: Levels.Offer) -> void:
	var old_max := player.max_health()
	levels.take(offer)
	player.heal(float(Db.table("boosts")["rules"]["fallback_heal"]) if offer.id == "" else player.max_health() - old_max)
	if levels.waiting > 0:
		_open_choice()
		return
	_choice.close()
	player.protect(float(Db.table("boosts")["rules"]["safe_after_pick"]))
	state = State.PLAY
	player.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT)


func _on_reroll() -> void:
	if levels.reroll():
		_choice.open(levels, levels.offers())


func _on_shot(ends: PackedVector2Array) -> void:
	_shake = maxf(_shake, 0.16 if ends.size() > 1 else 0.05)
	for end in ends:
		_fx.line(player.muzzle(), end)


func _on_skill_shown(radius: float) -> void:
	_shake = 0.3
	_fx.ring(player.flat(), radius, Color(player.character["colour"] as String))


func _on_swung(hits: int) -> void:
	if hits == 0:
		return
	_shake = 0.4
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.06, true, false, true).timeout
	Engine.time_scale = 1.0


func _on_died() -> void:
	_show_card(State.DEAD, "%s HAS BEEN REASONED WITH\n\n%d zombies popped     %d citizens saved\n\n%s" % [(player.character["name"] as String).to_upper(), kills, citizens.saved_count,
		"Click to restart from the checkpoint" if has_checkpoint() else "Click to try again"])


func _on_finished() -> void:
	var saved := citizens.saved_count
	var lost := citizens.lost_count
	swarm.clear()
	citizens.clear()
	_sun.light_color = Color(1.0, 0.72, 0.42)
	_world.background_color = Color(0.98, 0.62, 0.4)
	var seconds := int(mission.elapsed)
	_show_card(State.ENDED, "%s\n\n%s\n\nTime %d:%02d     Zombies popped %d     Level %d\nCitizens saved %d     Turned %d\n\nClick to choose your hero" % [
		mission.row.get("ending", "SUNRISE"), (mission.row.get("ending_line", "%s turns the radio off.") as String) % player.character["name"], floori(seconds / 60.0), seconds % 60, kills, levels.level, saved, lost])


func _show_card(new_state: State, text: String) -> void:
	state = new_state
	_card_age = 0.0
	player.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	_hud.show_card(text)


func _place_marker() -> void:
	var row := mission.objective()
	_marker.visible = row["kind"] in ["hold", "reach"] and stress == 0
	if _marker.visible:
		_marker.position = Vector3(mission.target().x, 0.03, mission.target().y)
		_marker.scale = Vector3(float(row["radius"]), 1, float(row["radius"]))


func _build_world() -> void:
	var ring := CylinderMesh.new()
	ring.top_radius = 1.0
	ring.bottom_radius = 1.0
	ring.height = 0.02
	ring.material = Arena.paint(Color(1.0, 0.8, 0.2, 0.35))
	_marker.mesh = ring
	add_child(_marker)
	# Low sun from the west at dusk, but never so low that the south sides go dark.
	_sun.rotation_degrees = Vector3(-42, -60, 0) if stage.level else Vector3(-55, 35, 0)
	add_child(_sun)
	_world.background_mode = Environment.BG_COLOR
	_world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_world.ambient_light_color = Color("93a6c4") if stage.level else Color(0.7, 0.75, 1.0)
	_world.ambient_light_energy = 0.75 if stage.level else 0.55
	var holder := WorldEnvironment.new()
	holder.environment = _world
	add_child(holder)
