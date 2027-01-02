class_name Stage
extends Node3D
## Puts the mission's objectives into the world: the place, mascots, boss doors, warnings and the van.
## Main steps it once a tick and listens to its signals.

signal boss_met(row: Dictionary)
signal boss_hurt(share: float)
signal boss_left
signal hero_struck(damage: float)
signal shook(amount: float)
signal said(at: Vector2, text: String)
signal burst(at: Vector2, radius: float)

const BOSSES := {"larry": preload("res://scripts/boss/larry.gd"), "board": preload("res://scripts/boss/board.gd")}
const TAPE_HEIGHT := 1.0

var mission: Mission
var level: Level
var boss: Boss
var mascot: Mascot
var warnings := Warnings.new()

var _swarm: Swarm
var _mascots: Dictionary[int, Mascot] = {}
var _tape: Node3D
var _van: Van


func _init(swarm: Swarm) -> void:
	_swarm = swarm


func _ready() -> void:
	add_child(warnings)
	warnings.hero_struck.connect(hero_struck.emit)
	warnings.struck.connect(func(at: Vector2, _damage: float) -> void:
		burst.emit(at, 2.0)
		shook.emit(0.15))


## Sets the place up for a mission, at whatever objective it is on.
func enter(new_mission: Mission) -> void:
	mission = new_mission
	_drop_boss()
	for old: Mascot in _mascots.values():
		_swarm.foes.erase(old)
		old.queue_free()
	_mascots.clear()
	mascot = null
	if mission.row.has("map"):
		_enter_place()
	mission.objective_changed.connect(_open)
	_open("")


func _enter_place() -> void:
	if _van == null:
		_van = Van.new()
		add_child(_van)
	_van.jump(mission.index == 0)
	_van.here = false
	level.restore_green()
	var rows: Array = mission.row["objectives"]
	for i in rows.size():
		if rows[i]["kind"] == "mascot":
			var one := Mascot.new(rows[i]["mascot"], mission.row["mascots"])
			one.at = Vector2(rows[i]["at"][0], rows[i]["at"][1])
			# They all look towards the middle of the map, where the hero comes from.
			one.rotation.y = atan2(-signf(one.at.x) * 0.9, 1.0)
			add_child(one)
			_mascots[i] = one
			if i < mission.index:
				one.flatten()


func step(delta: float, hero: Vector2) -> void:
	warnings.step(delta, hero)
	for one: Mascot in _mascots.values():
		one.step(delta, hero) if one == mascot or one.phase != Mascot.Phase.ASLEEP else one.step(delta, Vector2.INF)
	if mascot:
		mission.note = mascot.status()
	if boss:
		boss.step(delta, hero)
	elif not mission.done and mission.objective()["kind"] == "boss" and mission.arena().grow(-1.5).has_point(hero):
		_meet(hero)
	if _van:
		if mission.done or mission.objective()["kind"] == "reach":
			_van.here = true
		elif mission.objective()["kind"] == "hold" and mission.goal() - mission.progress < 3.0:
			_van.here = true
		_van.step(delta)


func lay_shadows(shadows: SoftShadows) -> void:
	for one: Mascot in _mascots.values():
		if one.phase != Mascot.Phase.FLAT:
			shadows.add(one.at, Vector2(1.5, 3.4))
	if boss:
		shadows.add(boss.at, Vector2(boss.radius, 2.0))
	if _van:
		for z: float in [-1.6, 0.0, 1.6]:
			shadows.add(Vector2(_van.position.x, _van.position.z + z), Vector2(1.2, 2.4))


## How many zombies should be alive now.
func wanted_alive() -> int:
	if boss:
		return CrowdSize.scaled(int(mission.objective()["boss_alive"]) + boss.extra_alive)
	var extra := 0
	if mascot and mascot.phase == Mascot.Phase.SHIELD:
		extra = int(mission.row["mascots"]["shield_extra_alive"])
	return CrowdSize.scaled(mission.wanted_alive() + extra)


func _open(_text: String) -> void:
	mascot = _mascots.get(mission.index)
	mission.note = ""
	if mascot == null:
		return
	_swarm.foes.append(mascot)
	mascot.layer_popped.connect(func(left: int) -> void:
		burst.emit(mascot.at, 4.0)
		shook.emit(0.5)
		said.emit(mascot.at, "PFFFT!" if left > 0 else "BROADCAST OVER")
		var flat := mascot
		if left == 0:
			_swarm.foes.erase(flat)
			mascot = null
		mission.add_part())


func _meet(hero: Vector2) -> void:
	var row := mission.objective()
	boss = (BOSSES[row["boss"]] as GDScript).new() as Boss
	boss.swarm = _swarm
	boss.level = level
	boss.warnings = warnings
	boss.arena = mission.arena()
	# It starts on the far side of its arena.
	var middle := boss.arena.get_center()
	boss.at = (middle + (middle - hero)).clamp(boss.arena.position + Vector2(4, 4), boss.arena.end - Vector2(4, 4))
	add_child(boss)
	boss.hurt.connect(boss_hurt.emit)
	boss.hit_hero.connect(hero_struck.emit)
	boss.said.connect(said.emit)
	boss.shook.connect(shook.emit)
	boss.beaten.connect(_on_beaten)
	boss.begin()
	_tape = _build_tape(boss.arena)
	add_child(_tape)
	mission.fighting = true
	boss_met.emit(boss.row)


func _on_beaten() -> void:
	burst.emit(boss.at, 6.0)
	shook.emit(0.8)
	_drop_boss()
	mission.add_part()


func _drop_boss() -> void:
	warnings.clear()
	if boss == null:
		return
	boss.leave()
	boss.queue_free()
	boss = null
	_tape.queue_free()
	_tape = null
	mission.fighting = false
	boss_left.emit()


## Caution tape that keeps the hero in the fight. Zombies do not respect it.
func _build_tape(arena: Rect2) -> Node3D:
	var holder := Node3D.new()
	var mason := Mason.new()
	var middle := arena.get_center()
	for side: float in [-1.0, 1.0]:
		for upright: bool in [false, true]:
			var length := arena.size.y if upright else arena.size.x
			var spot := middle + (Vector2(side * (arena.size.x * 0.5 + 0.25), 0) if upright else Vector2(0, side * (arena.size.y * 0.5 + 0.25)))
			var body := StaticBody3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(0.5, 2, length + 1.0) if upright else Vector3(length + 1.0, 2, 0.5)
			var collider := CollisionShape3D.new()
			collider.shape = shape
			body.add_child(collider)
			body.position = Vector3(spot.x, 1, spot.y)
			holder.add_child(body)
			for i in int(length / 1.0):
				var along := i + 0.5 - length * 0.5
				var at := Vector3(spot.x, TAPE_HEIGHT, spot.y) + (Vector3(0, 0, along) if upright else Vector3(along, 0, 0))
				mason.box(at, Vector3(0.05, 0.22, 1) if upright else Vector3(1, 0.22, 0.05), Color("ffd24a") if i % 2 == 0 else Color("25202c"))
	holder.add_child(mason.finish(true))
	return holder
