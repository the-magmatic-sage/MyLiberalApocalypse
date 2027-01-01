class_name Citizens
extends Node3D
## People who are not infected yet. They run from the horde and towards the hero. Standing close
## saves them. If zombies hold on to one for too long, it turns into a zombie.
## They are not in the swarm, so no weapon or skill can hit them.

signal saved(at: Vector2)
signal bitten(at: Vector2)
signal turned(at: Vector2, look: float)

enum Mood { FREE, TURNING, LEAVING }

const LEAVE_TIME := 3.0


class Citizen:
	var mood := Mood.FREE
	var at := Vector2.ZERO
	var moving := Vector2.ZERO
	var facing := Vector2(0, 1)
	## Both run from 0 to 1.
	var saving := 0.0
	var infection := 0.0
	var left := 0.0
	var phase := 0.0
	var clip := CrowdLook.Clip.IDLE
	var look := 0.0


var saved_count := 0
var lost_count := 0
## A slot keeps its place while its citizen is here, so zombies can remember whom they chase. Empty slots are null.
var slots: Array[Citizen] = []

var _stats: Dictionary = Db.table("citizens")
var _swarm: Swarm
var _view: SwarmView
var _motion: CrowdMotion
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


func _init(swarm: Swarm) -> void:
	_swarm = swarm
	slots.resize(int(_stats["most"]))
	_motion = CrowdMotion.new(slots.size())
	clear()


func _ready() -> void:
	_view = SwarmView.new(slots.size(), _swarm.half_size, CrowdLook.citizen_mesh())
	add_child(_view)


func clear() -> void:
	slots.fill(null)
	saved_count = 0
	lost_count = 0
	_wait = float(_stats["first_at"])
	_share_prey()
	_draw()


func alive() -> int:
	return slots.size() - slots.count(null)


func add(at: Vector2) -> Citizen:
	var slot := slots.find(null)
	if slot < 0:
		return null
	var citizen := Citizen.new()
	citizen.at = at
	citizen.look = _rng.randf()
	citizen.phase = _rng.randf()
	slots[slot] = citizen
	_motion.reset(slot)
	return citizen


func step(delta: float, hero: Vector2) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait += float(_stats["every"])
		_arrive(hero)
	for i in slots.size():
		var citizen := slots[i]
		if citizen == null:
			continue
		match citizen.mood:
			Mood.FREE:
				_step_free(citizen, delta, hero)
			Mood.TURNING:
				citizen.moving = Vector2.ZERO
				citizen.left -= delta
				if citizen.left <= 0.0:
					slots[i] = null
					turned.emit(citizen.at, citizen.look)
			Mood.LEAVING:
				citizen.left -= delta
				if citizen.left <= 0.0:
					slots[i] = null
		_move(citizen, delta)
	_share_prey()
	_draw(delta)


func _step_free(citizen: Citizen, delta: float, hero: Vector2) -> void:
	var fear := float(_stats["fear_radius"])
	var away := Vector2.ZERO
	for row in _swarm.query_circle(citizen.at, fear):
		var gap := citizen.at - _swarm.position_of(row)
		away += gap.normalized() * (1.0 - gap.length() / fear)
	var to_hero := hero - citizen.at
	var distance := to_hero.length()
	var wanted := away.limit_length()
	# Close to the hero they trust the hero more than their legs.
	if distance < float(_stats["save_radius"]) * 0.7:
		wanted = Vector2.ZERO
	elif distance < float(_stats["trust_radius"]):
		wanted = wanted * 0.5 + _swarm.nav.way(citizen.at, hero)
	elif wanted.length() < 0.2:
		wanted = _swarm.nav.way(citizen.at, hero)
	citizen.moving = citizen.moving.lerp(wanted.limit_length() * float(_stats["speed"]), minf(1.0, 8.0 * delta))

	var near := distance <= float(_stats["save_radius"]) and _swarm.nav.is_clear(citizen.at, hero)
	citizen.saving = clampf(citizen.saving + (delta if near else -delta * 0.5) / float(_stats["save_time"]), 0.0, 1.0)
	citizen.infection = clampf(citizen.infection + (delta if _swarm.is_held(citizen.at) else -delta * 0.25) / float(_stats["bite_time"]), 0.0, 1.0)
	if citizen.saving >= 1.0:
		citizen.mood = Mood.LEAVING
		citizen.left = LEAVE_TIME
		var out := away if away.length() > 0.1 else -to_hero
		citizen.moving = (out.normalized() if out.length() > 0.1 else Vector2(0, -1)) * float(_stats["leave_speed"])
		saved_count += 1
		saved.emit(citizen.at)
	elif citizen.infection >= 1.0:
		citizen.mood = Mood.TURNING
		citizen.left = float(_stats["turn_time"])
		lost_count += 1
		bitten.emit(citizen.at)


func _move(citizen: Citizen, delta: float) -> void:
	var limit := Vector2.ONE * _swarm.half_size
	var before := citizen.at
	citizen.at = _swarm.nav.slide(before, before + citizen.moving * delta).clamp(-limit, limit)
	# Measured, not wanted: someone pressed against a wall cowers instead of running on the spot.
	var pace := before.distance_to(citizen.at) / delta
	if pace > 0.5:
		citizen.facing = citizen.moving.normalized()
		citizen.clip = CrowdLook.Clip.RUN
	elif citizen.mood == Mood.TURNING or citizen.saving > 0.0 or citizen.infection > 0.0:
		citizen.clip = CrowdLook.Clip.ATTACK  # The fourth clip is cowering in the citizens' pictures.
	else:
		citizen.clip = CrowdLook.Clip.IDLE
	citizen.phase = fposmod(citizen.phase + CrowdLook.turns(citizen.clip, pace) / _motion.warp[slots.find(citizen)] * delta, 1.0)


## A group arrives out of sight, at the spot with the fewest zombies out of eight.
func _arrive(hero: Vector2) -> void:
	var limit := Vector2.ONE * _swarm.half_size
	var best := Vector2.INF
	var fewest := INF
	for n in 8:
		var at := (hero + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(17, 20)).clamp(-limit, limit)
		var crowd := _swarm.query_circle(at, 6.0).size()
		if at.distance_to(hero) > 15.0 and crowd < fewest and _swarm.nav.is_open(at) and _swarm.nav.is_reachable(at):
			best = at
			fewest = crowd
	if best == Vector2.INF:
		return
	for n in int(_stats["group"]):
		add(_swarm.nav.slide(best, best + Vector2.from_angle(_rng.randf() * TAU) * 1.2).clamp(-limit, limit))


## The slot of the closest spot within `reach`, or -1.
static func nearest(spots: PackedVector2Array, from: Vector2, reach: float) -> int:
	var best := reach * reach
	var found := -1
	for slot in spots.size():
		var distance := from.distance_squared_to(spots[slot])
		if distance < best:
			best = distance
			found = slot
	return found


func _share_prey() -> void:
	var prey := PackedVector2Array()
	for citizen in slots:
		prey.append(citizen.at if citizen != null and citizen.mood == Mood.FREE else Vector2.INF)
	_swarm.prey = prey
	_swarm.hunt_radius = float(_stats["hunt_radius"])


func _draw(delta := 0.0) -> void:
	if _view == null:
		return
	var at := PackedVector2Array()
	var facing := PackedVector2Array()
	var flash := PackedFloat32Array()
	var phase := PackedFloat32Array()
	var clip := PackedInt32Array()
	var looks := PackedFloat32Array()
	var moving := PackedVector2Array()
	for citizen in slots:
		# An empty slot is drawn out of sight, so every citizen keeps one row of _motion.
		at.append(citizen.at if citizen else Vector2(9999, 9999))
		facing.append(citizen.facing if citizen else Vector2.DOWN)
		flash.append(0.5 + 0.5 * sin(citizen.left * 25.0) if citizen and citizen.mood == Mood.TURNING else 0.0)
		phase.append(citizen.phase if citizen else 0.0)
		clip.append(citizen.clip if citizen else CrowdLook.Clip.IDLE)
		looks.append(citizen.look if citizen else 0.0)
		moving.append(citizen.moving if citizen else Vector2.ZERO)
	_motion.step(delta, slots.size(), moving, clip, phase)
	_view.show_rows(at.size(), at, facing, flash, phase, clip, looks, _motion)
