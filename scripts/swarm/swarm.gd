class_name Swarm
extends Node3D
## Every ordinary zombie, kept as rows in arrays and drawn with one MultiMesh.
## Positions are flat: Vector2(x, z). Only the public functions may change rows.

signal killed(at: Vector2)
## With gore off, a knocked-out zombie has finished falling and pops like a toy here.
signal popped(at: Vector3)
signal touched_player(damage: float)
## A zombie took a blow. `left` is the share of its health that remains.
signal struck(at: Vector2, amount: float, left: float)

const MAX := 400
const CELL := 1.5
const BODY := 0.5
## The front row stops ARM metres from the hero and hurts within TOUCH, so TOUCH must be larger.
## A cause that packs them (separation under 1) shrinks ARM, never below CLOSEST of it.
const ARM := 1.3
## Closer than this they keep their eyes on the hero, even when the crowd shoves them back.
const WATCH := 4.0
const TOUCH := 1.5
const CLOSEST := 0.75
## Room each zombie wants, in metres, and how readily it waits behind a blocked neighbour (0 = never).
const SPACING := 1.15
const PATIENCE := 4.0
const MAX_NEIGHBOURS := 6
const TURN_RATE := 9.0
## Who a row is. Lantern Bearers halve the harm done to everyone near them. scripts/swarm/elites.gd draws their gear.
enum Kind { FOLLOWER, LANTERN, CHECKER, STUDENT }
const KINDS := {"lantern_bearer": Kind.LANTERN, "fact_checker": Kind.CHECKER, "student": Kind.STUDENT}
const HURRIED := 1.6
## How fast a shove dies down. A shove of this many m/s carries about one metre.
const KICK_FADES := 7.0

var count := 0
var half_size := 30.0
var cause: Dictionary = {}
## What blocks walking and shots. The level fills it in.
var nav: Nav
## Bosses and mascots. Weapons hit them, but they move by themselves.
var foes: Array[Foe] = []
## How many zombies the latest damage_ray reached.
var last_hits := 0
## Citizens the zombies may chase instead of the hero. An empty slot is Vector2.INF.
var prey := PackedVector2Array()
var hunt_radius := 0.0

var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _push := PackedVector2Array()
var _kick := PackedVector2Array()
var _facing := PackedVector2Array()
var _hp := PackedFloat32Array()
var _full := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _damage := PackedFloat32Array()
var _flash := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _clip := PackedInt32Array()
var _seed := PackedFloat32Array()
var _hunt := PackedInt32Array()  # The slot in prey this one chases, or -1 for the hero
var _way := PackedVector2Array()  # Which way to walk, around whatever is in between
var _stun := PackedFloat32Array()  # Seconds left switched off: no walking, no harm
var _kind := PackedInt32Array()
var _tag := PackedInt32Array()  # A name that stays when rows move up. 0 for the crowd
var _order := PackedVector2Array()  # Where a boss sends this one, or Vector2.INF
var _rush := PackedFloat32Array()  # How fast it goes there
var _hurry := PackedFloat32Array()  # Seconds left of running
var _lanterns := PackedVector2Array()
var _guard: Dictionary = Db.table("enemies").get("lantern_bearer", {})
var _next := PackedInt32Array()
var _heads := PackedInt32Array()
var _side := 0
var _tick := 0
var _grid_dirty := true
var _view: SwarmView
var _motion := CrowdMotion.new(MAX)
var _casualties := Casualties.new()
var _cuts := PackedInt32Array()  # What the last blow tears off, as bits of Wounds
var _rng := RandomNumberGenerator.new()


func _init(arena_half_size := 30.0) -> void:
	half_size = arena_half_size
	nav = Nav.new(half_size)
	for column: Variant in [_pos, _vel, _push, _kick, _facing, _hp, _full, _speed, _damage, _flash, _phase, _clip, _seed, _hunt, _way, _stun, _cuts, _kind, _tag, _order, _rush, _hurry, _next]:
		column.resize(MAX)
	_side = ceili(half_size * 2.0 / CELL) + 1
	_heads.resize(_side * _side)
	_casualties.popped.connect(popped.emit)
	add_child(_casualties)


func _ready() -> void:
	_view = SwarmView.new(MAX, half_size, CrowdLook.mesh(), _casualties.fallen)
	add_child(_view)


## `look` picks the body and clothes, from 0 to 1. Leave it out for a random one.
## A `tag` lets a boss command this one later.
func spawn(id: String, at: Vector2, look := -1.0, tag := 0) -> bool:
	if count >= MAX:
		return false
	var row := Db.row("enemies", id)
	_pos[count] = _clamped(at)
	for column: Variant in [_vel, _push, _kick]:
		column[count] = Vector2.ZERO
	_facing[count] = Vector2(0, 1)
	_hp[count] = float(row["health"]) * CrowdSize.toughness()
	_full[count] = _hp[count]
	_speed[count] = float(row["speed"]) * _rng.randf_range(0.85, 1.15)
	_damage[count] = float(row["damage"]) * CrowdSize.harm()
	_flash[count] = 0.0
	_phase[count] = _rng.randf()
	_clip[count] = CrowdLook.Clip.IDLE
	_seed[count] = look if look >= 0.0 else _rng.randf()
	_hunt[count] = -1
	_way[count] = Vector2.ZERO
	_stun[count] = 0.0
	_kind[count] = KINDS.get(id, Kind.FOLLOWER)
	_tag[count] = tag
	_order[count] = Vector2.INF
	_hurry[count] = 0.0
	_motion.reset(count)
	count += 1
	_grid_dirty = true
	return true


func clear() -> void:
	count = 0
	_lanterns.clear()
	_casualties.clear()
	_grid_dirty = true
	_draw()


func position_of(index: int) -> Vector2:
	return _pos[index]


## Its row in data/enemies.json.
func id_of(index: int) -> String:
	var id: Variant = KINDS.find_key(_kind[index])
	return id if id else "follower"


## Stays the same as long as the zombie stands, unlike its row.
func seed_of(index: int) -> float:
	return _seed[index]


func health_share(index: int) -> float:
	return clampf(_hp[index] / _full[index], 0.0, 1.0)


## The row nearest to a point, or -1.
func nearest(at: Vector2, radius: float) -> int:
	var best := -1
	for i in query_circle(at, radius):
		if best < 0 or _pos[i].distance_squared_to(at) < _pos[best].distance_squared_to(at):
			best = i
	return best


func facing_of(index: int) -> Vector2:
	return _facing[index]


func rows_of(kind: Kind) -> PackedInt32Array:
	var rows := PackedInt32Array()
	for i in count:
		if _kind[i] == kind:
			rows.append(i)
	return rows


## The row with this tag now, or -1 when it is gone.
func tagged(tag: int) -> int:
	return _tag.slice(0, count).find(tag)


## Sends one tagged zombie somewhere, in a straight line. Vector2.INF lets it hunt the hero again.
func command(tag: int, at: Vector2, speed := 4.0) -> bool:
	var i := tagged(tag)
	if i >= 0:
		_order[i] = at
		_rush[i] = speed
	return i >= 0


## Nobody controls this one any more. It needs a moment to work out where it is.
func release(tag: int, dazed := 3.0) -> void:
	var i := tagged(tag)
	if i >= 0:
		_order[i] = Vector2.INF
		_tag[i] = 0
		_kind[i] = Kind.FOLLOWER
		_stun[i] = dazed


## Makes everyone near this spot run for a while.
func hurry(center: Vector2, radius: float, seconds: float) -> void:
	for i in query_circle(center, radius):
		_hurry[i] = maxf(_hurry[i], seconds)


## Whether any zombie that is not switched off has hold of someone standing here.
func is_held(at: Vector2) -> bool:
	return Array(query_circle(at, TOUCH)).any(func(i: int) -> bool: return _stun[i] <= 0.0)


func step(delta: float, target: Vector2) -> void:
	_tick += 1
	_rebuild_grid()
	nav.follow(target)
	var speed_mult := float(cause.get("speed", 1.0))
	var separation := float(cause.get("separation", 1.0))
	var right_only := bool(cause.get("right_turns_only", false))
	var arm := ARM * clampf(separation, CLOSEST, 1.0)
	var worst_touch := 0.0
	_lanterns.clear()
	for i in count:
		if _kind[i] == Kind.LANTERN:
			_lanterns.append(_pos[i])
		if (i + _tick) % 3 == 0:
			_push[i] = _separation(i, separation)
			_hunt[i] = Citizens.nearest(prey, _pos[i], minf(hunt_radius, _pos[i].distance_to(target)))
			if not nav.empty:
				_way[i] = nav.way(_pos[i], prey[_hunt[i]] if _hunt[i] >= 0 else target)
		var hunt := _hunt[i]
		var hunting := hunt >= 0 and hunt < prey.size() and prey[hunt] != Vector2.INF
		var ordered := _order[i] != Vector2.INF
		var to_target := (_order[i] if ordered else (prey[hunt] if hunting else target)) - _pos[i]
		var distance := to_target.length()
		var wanted := _push[i] * 10.0
		var ahead := to_target / maxf(distance, 0.01)
		if not ordered and not nav.empty and distance > 2.5 and _way[i] != Vector2.ZERO:
			ahead = _way[i]
		if _hurry[i] > 0.0:
			_hurry[i] -= delta
		if ordered:
			wanted = _push[i] * 2.0 + to_target.limit_length(1.0) * _rush[i]
		elif distance > arm:
			var blocked := maxf(0.0, -_push[i].dot(ahead)) * PATIENCE
			wanted += ahead * _speed[i] * speed_mult * (HURRIED if _hurry[i] > 0.0 else 1.0) * maxf(0.0, 1.0 - blocked)
		var off := _stun[i] > 0.0
		if off:
			_stun[i] -= delta
			wanted = Vector2.ZERO
		elif right_only and not ordered:
			wanted = CrowdMotion.turn_right(_facing[i], wanted, TURN_RATE * delta)
		_vel[i] = _vel[i].lerp(wanted, minf(1.0, 8.0 * delta))
		_kick[i] = _kick[i].lerp(Vector2.ZERO, minf(1.0, KICK_FADES * delta))
		var before := _pos[i]
		_pos[i] = nav.slide(before, before + (_vel[i] + _kick[i]) * delta)
		var gap := _pos[i] - target
		if gap.length() < arm:
			# Nobody stands on the hero. Walking or dodging into the crowd shoves it aside.
			_pos[i] = nav.slide(before, target + (gap.normalized() if gap.length() > 0.01 else Vector2.from_angle(_seed[i] * TAU)) * arm)
		_pos[i] = _clamped(_pos[i])
		_flash[i] = maxf(0.0, _flash[i] - delta * 8.0)
		if off:
			continue  # Switched off: frozen in place, and harmless.
		var pace := _vel[i].length()
		_clip[i] = CrowdLook.next_clip(_clip[i], pace, distance)
		_phase[i] = fposmod(_phase[i] + CrowdLook.turns(_clip[i], pace) / _motion.warp[i] * delta, 1.0)
		if distance < WATCH and not right_only and not (ordered and distance < 0.5):
			_facing[i] = CrowdMotion.face(_facing[i], ahead, delta)
		elif _vel[i].length_squared() > 0.05:
			_facing[i] = CrowdMotion.face(_facing[i], _vel[i], delta)
		if (gap.length() if hunting or ordered else distance) < TOUCH and nav.is_clear(_pos[i], target):
			worst_touch = maxf(worst_touch, _damage[i])
	_grid_dirty = true
	_motion.step(delta, count, _vel, _clip, _phase, _seed)
	_casualties.step(delta, count, _pos, _motion.lost)
	if _view:
		_view.keep_clear(target)
	_draw()
	if worst_touch > 0.0:
		touched_player.emit(worst_touch)


## Hits up to `pierce` zombies along a line. Returns where the shot stops. `kind` decides what it tears off.
func damage_ray(from: Vector2, direction: Vector2, length: float, amount: float, kick: float, pierce: int, kind := Wounds.Kind.SHOT) -> Vector2:
	length = nav.shot_length(from, direction, length)
	var found := Foe.on_ray(foes, from, direction, length)  # x = distance along the line, y = row
	for i in count:
		var offset := _pos[i] - from
		var along := offset.dot(direction)
		if along < 0.0 or along > length:
			continue
		if absf(offset.cross(direction)) <= BODY:
			found.append(Vector2(along, i))
	found.sort()
	var hits := mini(pierce, found.size())
	last_hits = hits
	var aimed_at := foes.duplicate()  # A foe that falls leaves the list, and the rows after it would shift.
	for h in hits:
		if found[h].y < 0.0:
			aimed_at[-1 - int(found[h].y)].take_hit(amount)
			continue
		var i := int(found[h].y)
		var side := Wounds.side_of(from + direction * found[h].x - _pos[i], direction, _facing[i])
		_hit(i, amount, direction * kick, kind, side)
	_remove_dead()
	return from + direction * (found[hits - 1].x if found.size() >= pierce else length)


## Hits everyone in a wedge. Returns how many were hit. Bosses pass `spare_foes`, so they never hit themselves.
func damage_arc(center: Vector2, direction: Vector2, arc_degrees: float, radius: float, amount: float, kick: float, kind := Wounds.Kind.BLUNT, spare_foes := false) -> int:
	var half_arc := deg_to_rad(arc_degrees) * 0.5 + 0.001  # Rounding, so a full circle has no gap behind.
	var hits := 0
	if not spare_foes:
		for foe in Foe.in_arc(foes, center, direction, half_arc, radius):
			foe.take_hit(amount)
			hits += 1
	for i in query_circle(center, radius + BODY):
		var offset := _pos[i] - center
		# All around is all around: rounding must not spare whoever stands exactly behind.
		if arc_degrees >= 360.0 or offset.length() < 0.6 or absf(direction.angle_to(offset)) <= half_arc:
			_hit(i, amount, offset.normalized() * kick, kind, 0.0)
			hits += 1
	_remove_dead()
	return hits


## The closest thing in plain sight to shoot at, or Vector2.INF.
func closest_target(from: Vector2, reach: float) -> Vector2:
	var spots: Array[Vector2] = []
	for i in query_circle(from, reach):
		spots.append(_pos[i])
	for foe in foes:
		if foe.open and foe.at.distance_to(from) <= reach + foe.radius:
			spots.append(foe.at)
	var best := Vector2.INF
	for at in spots:
		var gap := at.distance_to(from)
		if gap < best.distance_to(from) and nav.shot_length(from, (at - from).normalized(), gap) >= gap:
			best = at
	return best


func stun(center: Vector2, radius: float, seconds: float) -> void:
	for i in query_circle(center, radius):
		_stun[i] = maxf(_stun[i], seconds)


## Drags everyone within `radius` towards a point, up to `gap` metres from it. Bosses are too heavy.
func pull(center: Vector2, radius: float, gap: float) -> void:
	for i in query_circle(center, radius):
		var offset := _pos[i] - center
		_kick[i] = -offset.normalized() * maxf(0.0, offset.length() - gap) * KICK_FADES


## Rows within `radius` of a point, found through the grid.
func query_circle(center: Vector2, radius: float) -> PackedInt32Array:
	if _grid_dirty:
		_rebuild_grid()
	var result := PackedInt32Array()
	var low := _cell(center - Vector2(radius, radius))
	var high := _cell(center + Vector2(radius, radius))
	for cy in range(low.y, high.y + 1):
		for cx in range(low.x, high.x + 1):
			var i := _heads[cy * _side + cx]
			while i >= 0:
				if _pos[i].distance_squared_to(center) <= radius * radius:
					result.append(i)
				i = _next[i]
	return result


func _hit(i: int, amount: float, kick: Vector2, kind: Wounds.Kind, side: float) -> void:
	_hp[i] -= amount * _guarded(i)
	_kick[i] += kick
	_flash[i] = 1.0
	struck.emit(_pos[i], amount, health_share(i))
	_motion.hit(i, kick)
	_cuts[i] = _casualties.hit(_pos[i], kick, kind, side, _hp[i] <= 0.0, _motion.lost[i], _rng)
	if _cuts[i] and _hp[i] > 0.0:
		_casualties.fell(i, SwarmView.place(_pos[i], _facing[i]), _seed[i], _kick[i], _vel[i], _motion, _cuts[i], true)


## The share of a hit that lands. Whoever stands by a lantern feels important, and that helps.
func _guarded(i: int) -> float:
	if _lanterns.is_empty() or _kind[i] == Kind.LANTERN:
		return 1.0
	for at in _lanterns:
		if at.distance_to(_pos[i]) < float(_guard["guard_radius"]):
			return 1.0 - float(_guard["guard"])
	return 1.0


func _remove_dead() -> void:
	for i in range(count - 1, -1, -1):
		if _hp[i] > 0.0:
			continue
		var at := _pos[i]
		_casualties.fell(i, SwarmView.place(at, _facing[i]), _seed[i], _kick[i], _vel[i], _motion, _cuts[i])
		count -= 1
		_copy_row(count, i)
		_grid_dirty = true
		killed.emit(at)


func _copy_row(from: int, to: int) -> void:
	for column: Variant in [_pos, _vel, _push, _kick, _facing, _hp, _full, _speed, _damage, _flash, _phase, _clip, _seed, _hunt, _way, _stun, _cuts, _kind, _tag, _order, _rush, _hurry] + _motion.columns():
		column[to] = column[from]


func _separation(i: int, strength: float) -> Vector2:
	var reach := SPACING * maxf(strength, 0.5)
	var push := Vector2.ZERO
	var seen := 0
	var low := _cell(_pos[i] - Vector2(reach, reach))
	var high := _cell(_pos[i] + Vector2(reach, reach))
	for cy in range(low.y, high.y + 1):
		for cx in range(low.x, high.x + 1):
			var other := _heads[cy * _side + cx]
			while other >= 0 and seen < MAX_NEIGHBOURS:
				if other != i:
					var away := _pos[i] - _pos[other]
					var gap := away.length()
					if gap < reach:
						seen += 1
						# Rows on the same spot still need a direction to part in.
						push += away / gap * (1.0 - gap / reach) if gap > 0.01 else Vector2.from_angle(_seed[i] * TAU)
				other = _next[other]
	return push


func _rebuild_grid() -> void:
	_heads.fill(-1)
	for i in count:
		var cell := _cell(_pos[i])
		var index := cell.y * _side + cell.x
		_next[i] = _heads[index]
		_heads[index] = i
	_grid_dirty = false


func _cell(at: Vector2) -> Vector2i:
	return Vector2i(
		clampi(floori((at.x + half_size) / CELL), 0, _side - 1),
		clampi(floori((at.y + half_size) / CELL), 0, _side - 1))


func _clamped(at: Vector2) -> Vector2:
	return at.clamp(Vector2(-half_size, -half_size), Vector2(half_size, half_size))


func _draw() -> void:
	if _view:
		_view.show_rows(count, _pos, _facing, _flash, _phase, _clip, _seed, _motion)
