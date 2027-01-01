class_name GunRig
extends Node3D
## One gun in a hero's hands: its moving parts, attachments and paint, its recoil, and its reload.
## A figure asks it every frame where the hands go and how the body should follow. It never decides
## anything about the fight: Weapon keeps the time, this shows it. Right is -x, forward is +z.

## Something audible happened, such as "mag_in". Names are in the sound table.
signal sounded(what: String)
## A spent case left the gun: where, how fast, and "brass" or "shell".
signal ejected(at: Vector3, speed: Vector3, kind: String)
## The old magazine falls: what it looks like, and where it was.
signal dropped(part: MeshInstance3D)

const PARTS := preload("res://assets/weapons/parts.glb")
const PAINT := preload("res://shaders/gun.gdshader")
const NAIL_GUN := preload("res://assets/models/nail_gun.glb")
## Right palm, from the Weapon bone. Every pack gun hangs from here by its pistol grip.
const PALM := Vector3(0.0, -0.095, -0.1)
## Long guns sit further out and closer, with the stock beside the ribs.
const LONG := Vector3(-0.14, 0.05, -0.02)
const RIGHT := [Vector3(-0.03, -0.1, -0.19), Vector3(0.3, 0.05, 1), Vector3(-1, 0.3, 0)]
## The nail gun's own left hand place.
const NAIL_LEFT := Vector3(0.01, -0.09, 0.17)
const POUCH := Vector3(0.24, -0.34, -0.2)
## Furthest in front of the right palm that the left hand can hold on.
const REACH := 0.4
## How far a hero pulls the gun in while loading, so the left hand reaches all of it.
const PULL := {"pistol": Vector3(0.2, 0.14, -0.06), "smg": Vector3(0.12, 0.06, -0.1), "shotgun": Vector3(0.1, 0.06, -0.08),
	"carbine": Vector3(0.05, 0.03, -0.09), "rifle": Vector3(0.05, 0.03, -0.09), "lmg": Vector3(0.05, 0.03, -0.1),
	"sniper": Vector3(0.05, 0.03, -0.08)}
## How far a bolt, slide or pump travels, in metres.
const TRAVEL := {"slide": 0.07, "bolt": 0.075, "pump": 0.1}
const COVER_OPEN := 0.9
const BARREL_OPEN := 0.62

var id: String
var look: Dictionary
var move := ""
## Muzzle, after any silencer, and the laser's lens.
var tip := Vector3.ZERO
var laser_at := Vector3.ZERO
var silenced := false
var braked := false
var has_laser := false
## The left hand is needed elsewhere, as in a dodge or the heavy swing.
var hands_off := false

var _model: Node3D
var _parts: Dictionary[String, Node3D] = {}
var _home: Dictionary[String, Transform3D] = {}
var _marks: Dictionary[String, Vector3] = {}
var _material := ShaderMaterial.new()
var _loose: Node3D
var _base := Vector3.ZERO
var _time := 0.0
var _busy := 0.0
var _loading := false
var _cycle := 1.0
var _cycle_time := 0.1
var _trigger := 0.0
var _turned := 0.0
var _turn_to := 0.0
var _recoil := Spring.new(420.0, 0.45)
var _from_empty := false


func _init(gun: String, parts := Armoury.parts(gun), paint := Armoury.paint(gun)) -> void:
	id = gun
	look = Armoury.look(gun)
	move = look.get("move", "")
	if move == "":
		_model = NAIL_GUN.instantiate()
		for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
			tip.z = maxf(tip.z, part.get_aabb().end.z)
		_marks["left"] = NAIL_LEFT
	else:
		_model = (load("res://assets/weapons/%s.glb" % look["model"]) as PackedScene).instantiate()
		_base = PALM + (Vector3.ZERO if gun == "pistol" else LONG)
		_read_model()
		_fit(parts)
		repaint(paint)
	add_child(_model)
	_model.position = _base


func _read_model() -> void:
	_material.shader = PAINT
	for node: Node3D in _model.find_children("*", "Node3D", true, false):
		if node is MeshInstance3D:
			(node as MeshInstance3D).material_override = _material
			_parts[node.name] = node
			_home[node.name] = node.transform
		elif node.name.begins_with("at_"):
			_marks[node.name.trim_prefix("at_")] = node.position
	_marks["left"].z = minf(_marks["left"].z, REACH)
	_marks["pouch"] = POUCH - _base
	_marks["out"] = _marks["mag"] + Vector3(0.05, -0.13, -0.05)
	tip = _marks["muzzle"] + _base
	if move in ["shells", "cylinder", "break"]:
		_loose = _take("grenade" if move == "cylinder" else "shell")
		_loose.visible = false


func _take(part: String) -> MeshInstance3D:
	var all := PARTS.instantiate()
	var found := all.find_child(part, true, false) as MeshInstance3D
	found.get_parent().remove_child(found)
	all.free()
	found.owner = null
	found.transform = Transform3D.IDENTITY
	found.material_override = _material
	_model.add_child(found)
	return found


func _fit(parts: Array[String]) -> void:
	for part in parts:
		var slot: String = Db.row("attachments", part)["slot"]
		if slot == "magazine":
			var size := 1.35 if part == "big_mag" else 0.85
			if _parts.has("mag"):
				_home["mag"] = _home["mag"].scaled_local(Vector3(1.0 if move == "mag" else size, size, 1.0))
				_parts["mag"].transform = _home["mag"]
			continue
		var node := _take(part)
		node.position = _marks[slot]
		if id == "pistol":
			node.scale = Vector3.ONE * 0.85
		if slot == "muzzle":
			tip.z += node.get_aabb().end.z * node.scale.z
			silenced = part == "silencer"
			braked = part == "brake"
		elif part == "laser":
			has_laser = true
			laser_at = _base + node.position + Vector3(0, -0.012, node.get_aabb().end.z)


func repaint(paint: Array) -> void:
	if paint.size() == 2:
		_material.set_shader_parameter("main_paint", paint[0])
		_material.set_shader_parameter("second_paint", paint[1])


# What the figure asks

## Where a wrist goes, in the Weapon bone's space: the place, and a basis that looks along the knuckles.
func grip(hand: String) -> Transform3D:
	if hand == "RightHand":
		return _hold(RIGHT[0] + (_base - PALM if move != "" else Vector3.ZERO), RIGHT)
	var rest := _station("left")
	if _busy <= 0.0 or move == "":
		return rest
	var way := ReloadMoves.at(move, _time)
	var there := _station(way[0]).interpolate_with(_station(way[1]), way[2])
	return rest.interpolate_with(there, smoothstep(0.0, 1.0, _busy))


## Recoil, and how the gun tips towards the left hand during a reload.
func gun_offset() -> Transform3D:
	var kick := _recoil.value
	var shown := smoothstep(0.0, 1.0, _busy)
	var tip_up := {"shells": -0.1, "cylinder": 0.1, "break": 0.15}.get(move, -0.3) as float
	var roll := {"shells": 0.9, "cylinder": 0.35, "break": 0.1, "belt": 0.25}.get(move, 0.55) as float
	# A nudge as the magazine is slapped in.
	var slap := ReloadMoves.bump(_time, 0.64, 0.69, 0.69, 0.78) * shown
	var turned := Basis(Vector3.UP, kick.x + 0.22 * shown) * Basis(Vector3.RIGHT, -kick.y + tip_up * shown - 0.1 * slap)
	turned = turned * Basis(Vector3.BACK, -roll * shown)
	var pull: Vector3 = PULL.get(id, Vector3(0.05, 0.03, -0.03))
	return Transform3D(turned, pull * shown + Vector3(0, 0.025 * slap, -kick.z))


## The whole turn of the spine: side on to the target, and hunched over the gun while loading.
func spine() -> Basis:
	var side := 0.0 if move == "" else (-0.18 if id == "pistol" else -0.42)
	return Basis(Vector3.UP, side - 0.12 * _busy) * Basis(Vector3.RIGHT, 0.14 * _busy - _recoil.value.y * 0.25)


## He glances down at the gun while loading it.
func nod() -> float:
	return 0.38 * _busy


## The muzzle in world space.
func muzzle() -> Vector3:
	return global_transform * tip


## Pointing at the target with both hands, not loading or busy with something else.
func is_ready() -> bool:
	return _busy < 0.15 and not hands_off


# What the player script tells it

func fire() -> void:
	var power := float(look["recoil"])
	_recoil.speed += Vector3(randf_range(-0.9, 0.9), 2.1, 1.3) * power
	_trigger = 1.0
	_cycle = 0.0
	_cycle_time = {"shells": 0.55, "mag": 0.09 if id != "sniper" else 0.3, "belt": 0.08}.get(move, 0.1)
	if move == "cylinder":
		_turn_to += TAU / 6.0
	if move in ["mag", "belt"]:
		_eject()


func step(delta: float, weapon: Weapon) -> void:
	_recoil.step(delta)
	_recoil.value = _recoil.value.clamp(Vector3(-0.1, -0.1, -0.03), Vector3(0.1, 0.34, 0.13))
	_trigger = move_toward(_trigger, 0.0, delta * 9.0)
	var hot := weapon.locked_for > 0.0
	var loading := weapon.is_reloading() or (hot and move == "break")
	if loading:
		var lock := float(Db.table("player")["heat"]["overheat_lock"])
		_advance(weapon.reload_share() if not hot else 1.0 - weapon.locked_for / lock, weapon)
	elif _loading:
		_finish(weapon)
	_loading = loading
	_busy = move_toward(_busy, 1.0 if loading and not hands_off and move != "" else 0.0, delta * 7.0)
	_run_cycle(delta)
	if move != "":
		_place_parts(delta)


func _advance(time: float, weapon: Weapon) -> void:
	_from_empty = weapon.from_empty()
	if not _loading and move == "cylinder":
		sounded.emit("cylinder_open")
	var before := _time if _loading and time >= _time else -1.0
	_time = time
	for row: Array in ReloadMoves.SOUNDS.get(move, []):
		if before < float(row[0]) and time >= float(row[0]):
			var what: String = row[1]
			if what == "cases":
				_eject()
				_eject()
			elif not what.begins_with("!"):
				sounded.emit(what)
			elif _from_empty:
				sounded.emit(what.trim_prefix("!"))
	var gone: float = ReloadMoves.MAG.get(move, [9, 9])[1]
	if before < gone and time >= gone:
		dropped.emit(_parts["mag"])
	if move == "cylinder" and before < 0.7 and time >= 0.7:
		_turn_to += TAU / 6.0


func _finish(weapon: Weapon) -> void:
	_time = 1.0 if move in ["mag", "belt", "break"] else 0.0
	if move == "cylinder":
		sounded.emit("cylinder_close")
	if move == "shells" and _from_empty and weapon.rounds > 0:
		_cycle = 0.25  # Racks the first one in


## After a shot the action moves by itself, or the left hand pumps it.
func _run_cycle(delta: float) -> void:
	var before := _cycle
	_cycle = minf(1.0, _cycle + delta / _cycle_time)
	if move == "shells" and before < 0.4 and _cycle >= 0.4:
		sounded.emit("boom_pump")
		_eject()


func _eject() -> void:
	if look.has("case") and is_inside_tree():
		var side := Vector3(-1.0, 0.9, -0.25) if move != "break" else Vector3(randf_range(-0.5, 0.5), 0.9, -1.0)
		var speed := (global_basis.orthonormalized() * side.normalized()) * randf_range(2.4, 3.4)
		ejected.emit(global_transform * (_base + _marks["eject"]), speed, look["case"])


func _place_parts(delta: float) -> void:
	var shown := smoothstep(0.0, 1.0, _busy)
	var racked := ReloadMoves.bump(_time, 0.82, 0.86, 0.87, 0.9) if move == "mag" else ReloadMoves.bump(_time, 0.89, 0.92, 0.93, 0.95)
	racked *= shown if _from_empty and move in ["mag", "belt"] else 0.0
	for part: String in TRAVEL:
		if _parts.has(part):
			var moves_by_itself := part != "bolt" or id in ["rifle", "sniper", "lmg"]
			var back := maxf(_back() if moves_by_itself else 0.0, racked)
			_parts[part].position = _home[part].origin - Vector3(0, 0, TRAVEL[part] * back)
	if _parts.has("trigger"):
		_parts["trigger"].basis = Basis(Vector3.RIGHT, 0.35 * _trigger)
	if _parts.has("mag"):
		_parts["mag"].visible = not ReloadMoves.no_mag(move, _time) or not _loading
		var carried := _loading and ReloadMoves.has_mag(move, _time)
		_parts["mag"].position = _home["mag"].origin + ((_point_now() - _marks["mag"]) * shown if carried else Vector3.ZERO)
		if _parts.has("belt"):
			_parts["belt"].visible = not _loading or _time < 0.28 or _time > 0.68
	if _parts.has("cover"):
		_parts["cover"].basis = Basis(Vector3.RIGHT, COVER_OPEN * _cover() * shown)
	if _parts.has("barrel"):
		_parts["barrel"].basis = Basis(Vector3.RIGHT, BARREL_OPEN * _barrel() * shown)
		_parts["lever"].basis = Basis(Vector3.UP, 0.5 * _barrel() * shown)
	if _parts.has("cylinder"):
		_turned = move_toward(_turned, _turn_to, delta * 9.0)
		_parts["cylinder"].transform = Transform3D(Basis(Vector3.BACK, _turned), _home["cylinder"].origin + Vector3(0.1, -0.02, 0) * shown)
	if _loose:
		var ways := [0.1, 0.72] if move != "break" else [0.4, 0.62]
		_loose.visible = _loading and _busy > 0.4 and _time > ways[0] and _time < ways[1]
		_loose.position = _point_now()


func _back() -> float:
	return ReloadMoves.bump(_cycle, 0.35, 0.6, 0.65, 0.95) if move == "shells" else ReloadMoves.bump(_cycle, 0.0, 0.3, 0.35, 1.0)


func _cover() -> float:
	return ReloadMoves.bump(_time, 0.07, 0.16, 0.76, 0.84)


func _barrel() -> float:
	return ReloadMoves.bump(_time, 0.04, 0.16, 0.74, 0.82)


## The place on the gun that the left hand is at now, in the model's space.
func _point_now() -> Vector3:
	var way := ReloadMoves.at(move, _time)
	return _point(way[0]).lerp(_point(way[1]), way[2])


## A station's place, carried along by the part it sits on.
func _point(station: String) -> Vector3:
	var at := _marks[station]
	if station == "cover":
		return _home["cover"].origin + _parts["cover"].basis * (at - _home["cover"].origin)
	if station in ["left", "load"] and _parts.has("barrel"):
		return _home["barrel"].origin + _parts["barrel"].basis * (at - _home["barrel"].origin)
	if station == "left" and _parts.has("pump"):
		return at + _parts["pump"].position - _home["pump"].origin
	if station == "bolt":
		var part := "slide" if _parts.has("slide") else "bolt"
		return at + (_parts[part].position - _home[part].origin if _parts.has(part) else Vector3.ZERO)
	return at


func _station(station: String) -> Transform3D:
	var hold: Array = ReloadMoves.HOLDS[station]
	return _hold(_base + _point(station) + hold[0] if move != "" else _marks[station] + hold[0], hold)


static func _hold(place: Vector3, hold: Array) -> Transform3D:
	return Transform3D(Basis.looking_at(hold[1], hold[2]), place)
