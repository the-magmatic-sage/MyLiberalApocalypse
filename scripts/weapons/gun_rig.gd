class_name GunRig
extends GunModel
## One gun in a hero's hands: its moving parts, attachments and paint, its recoil, and its reload.
## A figure asks it every frame where the hands go and how the body should follow. It never decides
## anything about the fight: Weapon keeps the time, this shows it. Right is -x, forward is +z.

## Something audible happened, such as "mag_in". Names are in the sound table.
signal sounded(what: String)
## A spent case left the gun: where, how fast, and "brass" or "shell".
signal ejected(at: Vector3, speed: Vector3, kind: String)
## The old magazine falls: what it looks like, and where it was.
signal dropped(part: MeshInstance3D)

const RIGHT := [Vector3(-0.03, -0.1, -0.19), Vector3(0.3, 0.05, 1), Vector3(-1, 0.3, 0)]
## How far a hero pulls the gun in while loading, so the left hand reaches all of it.
const PULL := {"pistol": Vector3(0.2, 0.14, -0.06), "smg": Vector3(0.12, 0.06, -0.1), "shotgun": Vector3(0.1, 0.06, -0.08),
	"assault": Vector3(0.05, 0.03, -0.09), "battle": Vector3(0.05, 0.03, -0.09), "heavy": Vector3(0.05, 0.03, -0.1),
	"sniper": Vector3(0.05, 0.03, -0.08)}
## For the moves that need the gun elsewhere, whatever it is.
const PULL_FOR := {"cylinder": Vector3(0.05, 0.03, -0.03), "break": Vector3(0.05, 0.03, -0.03), "fresh": Vector3.ZERO}
## How far a bolt, slide or pump travels, in metres.
const TRAVEL := {"slide": 0.07, "bolt": 0.075, "pump": 0.1}
const COVER_OPEN := 0.9
const BARREL_OPEN := 0.62
## The time it takes to work a pump or a bolt by hand.
const PUMPED := 0.55
const BOLTED := 0.45
## Where a fresh one comes from.
const HIP := Vector3(0.1, -0.3, -0.12)

## The left hand is needed elsewhere, as in a dodge or the heavy swing.
var hands_off := false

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
var _fired := false
var _loaded := true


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
	if move == "fresh":  # Down to the belt, and up again with the next one
		shown *= ReloadMoves.bump(_time, 0.05, 0.3, 0.5, 0.95)
	var tip_up := {"shells": -0.1, "cylinder": 0.1, "break": 0.15, "clip": -0.1, "tube": 0.1, "fresh": 0.5}.get(move, -0.3) as float
	var roll := {"shells": 0.9, "cylinder": 0.35, "break": 0.1, "belt": 0.25, "clip": 0.3, "speed": 0.3, "tube": 0.2, "fresh": 0.0}.get(move, 0.55) as float
	# A nudge as the magazine is slapped in.
	var slap := ReloadMoves.bump(_time, 0.64, 0.69, 0.69, 0.78) * shown if move != "fresh" else 0.0
	var turned := Basis(Vector3.UP, kick.x + 0.22 * shown) * Basis(Vector3.RIGHT, -kick.y + tip_up * shown - 0.1 * slap)
	turned = turned * Basis(Vector3.BACK, -roll * shown)
	var pull: Vector3 = PULL_FOR.get(move, PULL[look["class"]])
	if move == "fresh":
		pull = HIP
	elif move == "mag" and not is_short():  # With the magazine behind the grip, the gun goes forward instead
		pull.z += clampf(0.1 - _marks["mag"].z, 0.0, 0.22)
	return Transform3D(turned, pull * shown + Vector3(0, 0.025 * slap, -kick.z))


## The whole turn of the spine: side on to the target, and hunched over the gun while loading.
func spine() -> Basis:
	var side := 0.0 if move == "" else (-0.18 if is_short() else -0.42)
	return Basis(Vector3.UP, side - 0.12 * _busy) * Basis(Vector3.RIGHT, 0.14 * _busy - _recoil.value.y * 0.25)


## He glances down at the gun while loading it.
func nod() -> float:
	return 0.38 * _busy


## Pointing at the target with both hands, not loading or busy with something else.
func is_ready() -> bool:
	return _busy < 0.15 and not hands_off


# What the player script tells it

func fire() -> void:
	var power := float(look["recoil"])
	_recoil.speed += Vector3(randf_range(-0.9, 0.9), 2.1, 1.3) * power
	_trigger = 1.0
	_cycle = 0.0
	_fired = true
	_cycle_time = PUMPED if _is_pumped() else (BOLTED if _is_bolted() else {"mag": 0.09, "belt": 0.08}.get(move, 0.1))
	if move in ["cylinder", "speed"]:
		_turn_to += TAU / 6.0
	if move in ["mag", "belt", "clip", "shells"] and not _is_pumped() and not _is_bolted():
		_eject()


func _is_pumped() -> bool:
	return move == "shells" and _parts.has("pump")


func _is_bolted() -> bool:
	return look.get("action", "") == "hand"


func step(delta: float, weapon: Weapon) -> void:
	_recoil.step(delta)
	_recoil.value = _recoil.value.clamp(Vector3(-0.1, -0.1, -0.03), Vector3(0.1, 0.34, 0.13))
	_trigger = move_toward(_trigger, 0.0, delta * 9.0)
	_loaded = weapon.rounds > 0
	if _fired and not _loaded and look.has("after"):
		sounded.emit(look["after"])
	_fired = false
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
				for i in (6 if move == "speed" else 2):
					_eject()
			elif not what.begins_with("!") or _from_empty:
				what = what.trim_prefix("!")
				sounded.emit("rack_bolt" if what == "rack" and look["class"] not in ["pistol", "smg"] else what)
	var gone: float = ReloadMoves.MAG.get(move, [9, 9])[1]
	if before < gone and time >= gone:
		dropped.emit(_parts["mag"])
	if move == "fresh" and not look.has("thrown") and before < ReloadMoves.GONE[0] and time >= ReloadMoves.GONE[0]:
		dropped.emit(_parts["body"])
	if move == "cylinder" and before < 0.7 and time >= 0.7:
		_turn_to += TAU / 6.0


func _finish(weapon: Weapon) -> void:
	_time = 1.0 if move in ["mag", "belt", "break"] else 0.0
	if move == "cylinder":
		sounded.emit("cylinder_close")
	if _is_pumped() and _from_empty and weapon.rounds > 0:
		_cycle = 0.25  # Racks the first one in


## After a shot the action moves by itself, or the left hand pumps it.
func _run_cycle(delta: float) -> void:
	var before := _cycle
	_cycle = minf(1.0, _cycle + delta / _cycle_time)
	if (_is_pumped() or _is_bolted()) and before < 0.4 and _cycle >= 0.4:
		sounded.emit("boom_pump" if _is_pumped() else "rack_bolt")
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
			var moves_by_itself := part != "bolt" or look.has("action")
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
	if _parts.has("round"):  # A rocket sticks out of its tube until it is fired
		_parts["round"].visible = _loaded or (_loading and _time > 0.72)
	if move == "fresh":
		var there: bool = _loaded or not look.has("thrown")
		if _loading:
			there = _time > ReloadMoves.GONE[1] or (there and _time < ReloadMoves.GONE[0])
		_model.visible = there
	if _loose:
		var ways: Array = ReloadMoves.LOOSE[move]
		_loose.visible = _loading and _busy > 0.4 and _time > ways[0] and _time < ways[1]
		_loose.position = _point_now()


func _back() -> float:
	return ReloadMoves.bump(_cycle, 0.35, 0.6, 0.65, 0.95) if _is_pumped() or _is_bolted() else ReloadMoves.bump(_cycle, 0.0, 0.3, 0.35, 1.0)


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
