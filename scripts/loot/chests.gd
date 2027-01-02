class_name Chests
extends Node3D
## Supply crates: dropped from above during a mission, opened with F next to them.
## They are where new guns, attachments and melee weapons come from. What is inside was decided, and its
## models made, as the run started, so nothing is built during the fight.

## A crate was opened: what was inside, and where it went ("hands", "gun" or "bench").
signal opened(find: Finds.Find, went: String)
signal shaken(amount: float)

enum Step { WAITING, FALLING, CLOSED, OPEN }

## Crates in one run, and the kills that bring one. An objective done brings one too.
const AMOUNT := 4
const FIRST_KILLS := 20
const MORE_KILLS := 70
## Metres from the hero, so it lands in sight.
const NEAR := 5.0
const FAR := 7.0
const FALL_FROM := 18.0
const FALL_TIME := 0.8
const TOUCH := 2.2
const LID_OPEN := 1.9
## The empty crate stays this long.
const LEFT_OPEN := 2.5
const GLOW := Color(1.0, 0.78, 0.25)
const MODEL := preload("res://assets/weapons/crate.glb")

var stage := Step.WAITING
## On the ground.
var at := Vector2.ZERO
var finds: Array[Finds.Find] = []
## How many crates have been dropped in this run.
var dropped := 0

var _game: Main
var _mission: Mission
var _rng := RandomNumberGenerator.new()
var _objective := 0
var _due := 0
var _next_kills := FIRST_KILLS
var _age := 0.0
var _crate := MODEL.instantiate() as Node3D
var _lid: Node3D
var _beam := MeshInstance3D.new()
var _pool := MeshInstance3D.new()
var _smoke := Smoke.new()
## Guns and melee weapons made for this run's finds, by their place in `finds`.
var _made: Dictionary[int, Node3D] = {}
var _card := FindCard.new()


func _init(game: Main) -> void:
	_game = game


func _ready() -> void:
	_lid = _crate.find_child("lid", true, false)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = false
	paint.roughness = 0.75
	for part: MeshInstance3D in _crate.find_children("*", "MeshInstance3D", true, false):
		part.material_override = paint
	_beam.mesh = _light_shaft()
	_beam.material_override = Smoke.glowing()
	_pool.mesh = Smoke.soft_disc(1.9, Color(GLOW, 0.6))
	_pool.material_override = Smoke.glowing()
	_pool.rotation.x = -PI * 0.5
	for view: MeshInstance3D in [_beam, _pool]:
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node: Node in [_crate, _beam, _pool, _smoke, _card]:
		add_child(node)
	opened.connect(_card.tell)
	_show(Step.WAITING)


func _exit_tree() -> void:
	_forget()


func _physics_process(delta: float) -> void:
	_card.follow(_game, self)
	if _game.mission != _mission:
		_begin()
	if _game.state != Main.State.PLAY or _game.stress > 0:
		return
	if finds.is_empty():
		_prepare()
	_watch_for_drops()
	_age += delta
	match stage:
		Step.WAITING:
			if _due > 0 and dropped < finds.size():
				var place := _landing_place()
				if place != Vector2.INF:
					_due -= 1
					drop(place)
		Step.FALLING:
			_fall()
		Step.CLOSED:
			_beam.transparency = 0.25 + 0.12 * sin(_age * 3.0)
			if in_reach() and Input.is_action_just_pressed("interact"):
				_open()
		Step.OPEN:
			_lid.rotation.x = -LID_OPEN * ease(minf(1.0, _age / 0.3), 0.35)
			_beam.transparency = minf(1.0, _age / 0.6)
			_crate.position.y = Ground.height(at) - maxf(0.0, _age - LEFT_OPEN) * 1.6
			if _age > LEFT_OPEN + 0.7:
				_show(Step.WAITING)


## Whether the hero stands next to a closed crate.
func in_reach() -> bool:
	return stage == Step.CLOSED and _game.player.flat().distance_to(at) < TOUCH


## Starts a crate falling towards a place.
func drop(place: Vector2) -> void:
	at = place
	dropped += 1
	_crate.rotation.y = _rng.randf() * TAU
	_crate.position = Vector3(at.x, FALL_FROM, at.y)
	_pool.position = Vector3(at.x, Ground.height(at) + 0.06, at.y)
	_beam.position = _pool.position
	_lid.rotation.x = 0.0
	_show(Step.FALLING)
	Sfx.play("beacon_beep", at)


func _begin() -> void:
	_mission = _game.mission
	# Back at a checkpoint, the run goes on: the crates already opened stay opened.
	if _game.has_checkpoint():
		if stage in [Step.FALLING, Step.CLOSED]:
			dropped -= 1
			_due += 1
		_objective = _mission.index
		_card.clear()
		return _show(Step.WAITING)
	finds.clear()
	_forget()
	_objective = 0
	_due = 0
	dropped = 0
	_next_kills = FIRST_KILLS
	_card.clear()
	_show(Step.WAITING)


func _prepare() -> void:
	_rng.randomize()
	finds = Finds.plan(AMOUNT, _game.hero, _rng)
	_make()


## Every gun as it will be once its crate is opened, with the attachments found before it.
func _make() -> void:
	var parts: Dictionary[String, Array] = {}
	for gun in Armoury.carried:
		parts[gun] = Armoury.parts(gun)
	for i in finds.size():
		if finds[i].kind == "melee":
			_made[i] = Melee.new(finds[i].id)
		var gun := finds[i].id if finds[i].kind == "gun" else finds[i].onto
		if gun == "":
			continue
		if not parts.has(gun):
			parts[gun] = Armoury.parts(gun)
		if finds[i].kind == "attachment":
			parts[gun] = parts[gun] + [finds[i].id]
		_made[i] = GunRig.new(gun, Array(parts[gun], TYPE_STRING, "", null))


func _watch_for_drops() -> void:
	if _game.kills >= _next_kills:
		_next_kills += MORE_KILLS
		_due += 1
	if _mission.index > _objective:
		_objective = _mission.index
		_due += 1


## Vector2.INF if nothing suits right now.
func _landing_place() -> Vector2:
	var hero := _game.player.flat()
	var most := _game.swarm.half_size - 2.0
	for i in 12:
		var place := hero + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(NEAR, FAR)
		if absf(place.x) < most and absf(place.y) < most and _can_stand(place):
			return place
	return Vector2.INF


## Not in a house or behind a fence, and inside the tape during a boss fight.
func _can_stand(place: Vector2) -> bool:
	var nav := _game.swarm.nav
	return nav.is_open(place) and nav.is_reachable(place) and (not _mission.fighting or _mission.arena().grow(-1.5).has_point(place))


func _fall() -> void:
	var share := minf(1.0, _age / FALL_TIME)
	var ground := Ground.height(at)
	_crate.position.y = lerpf(FALL_FROM, ground, share * share)
	_beam.transparency = 1.0 - share * 0.75
	if share < 1.0:
		return
	_show(Step.CLOSED)
	Sfx.play("crate_land", at)
	shaken.emit(0.28)
	for i in 10:
		var out := Vector3(cos(TAU * i / 10.0), 0.12, sin(TAU * i / 10.0))
		_smoke.puff(Vector3(at.x, ground + 0.15, at.y) + out * 0.6, out * 5.0, 0.9, 0.6, Color(0.62, 0.56, 0.48, 0.4))


func _open() -> void:
	_show(Step.OPEN)
	var index := dropped - 1
	var find := finds[index]
	Sfx.play("crate_open", at)
	Sfx.play("loot_goated" if find.kind == "gun" else "loot_solid")
	var middle := Vector3(at.x, Ground.height(at) + 0.7, at.y)
	for i in 14:
		var out := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.8, 2.2), _rng.randf_range(-1, 1))
		_smoke.puff(middle, out * 3.0, 0.45, _rng.randf_range(0.35, 0.8), Color(GLOW, 0.5 if Settings.flashes else 0.25))
	opened.emit(find, _give(find, index))


## Keeps it for good, and puts it to use at once where there is room.
func _give(find: Finds.Find, index: int) -> String:
	if find.kind == "coins":
		Progress.earn(Finds.COINS)
		return "purse"
	Progress.unlock(find.kind, find.id)
	for other in find.more:
		Progress.unlock(find.kind, other)
	var player := _game.player
	var went := "bench"
	var slot := -1
	match find.kind:
		"gun":
			slot = Finds.spare_slot(Armoury.carried, player.weapon_index)
			if slot >= 0:
				Armoury.carry(slot, find.id)
				went = "hands"
		"attachment":
			slot = Armoury.carried.find(find.onto)
			if slot >= 0:
				Armoury.fit(find.onto, Db.row("attachments", find.id)["slot"], find.id)
				went = "gun"
		"melee":
			Armoury.swung[_game.hero] = find.id
			player.figure.arm(_made[index])
			_made.erase(index)
			went = "hands"
	if slot >= 0:
		Gunplay.hand_over(player, slot, _made[index])
		_made.erase(index)
	Armoury.save()
	return went


func _show(now: Step) -> void:
	stage = now
	_age = 0.0
	_crate.visible = now != Step.WAITING
	_beam.visible = now != Step.WAITING
	_pool.visible = now in [Step.FALLING, Step.CLOSED]


func _forget() -> void:
	for index in _made:
		_made[index].free()
	_made.clear()


## A cross of two upright sheets of light that fade out towards the sides and the top.
static func _light_shaft() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for across: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for side: float in [-0.55, 0.55]:
			var corners := [[Vector3.ZERO, 0.5], [across * side, 0.0], [across * side + Vector3.UP * 9.0, 0.0], [Vector3.UP * 9.0, 0.0]]
			for i: int in [0, 1, 2, 0, 2, 3]:
				tool.set_color(Color(GLOW, corners[i][1]))
				tool.add_vertex(corners[i][0])
	return tool.commit()
