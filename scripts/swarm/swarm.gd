class_name Swarm
extends Node3D
## Every ordinary zombie, kept as rows in arrays and drawn with one MultiMesh.
## Positions are flat: Vector2(x, z). Only the public functions may change rows.

signal killed(at: Vector2)
signal touched_player(damage: float)

const MAX := 400
const CELL := 1.5
const BODY := 0.5
const TOUCH := 1.0
const MAX_NEIGHBOURS := 6
const TURN_RATE := 9.0
## Floats per zombie in the buffer: 12 transform, 4 colour, 4 custom.
const STRIDE := 20
## Walk phase per metre moved. Tied to SWING in swarm.gdshader so feet barely slide.
const WALK_PER_METRE := 2.6
## Slightly larger than life, so one zombie still reads from the game camera.
const MODEL_SCALE := 1.18
## Speed in m/s at which the legs reach their full swing.
const FULL_STRIDE_SPEED := 1.5

var count := 0
var half_size := 30.0
var cause: Dictionary = {}

var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _push := PackedVector2Array()
var _kick := PackedVector2Array()
var _facing := PackedVector2Array()
var _hp := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _damage := PackedFloat32Array()
var _flash := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _next := PackedInt32Array()
var _heads := PackedInt32Array()
var _side := 0
var _tick := 0
var _grid_dirty := true
var _buffer := PackedFloat32Array()
var _multimesh := MultiMesh.new()
var _rng := RandomNumberGenerator.new()


func _init(arena_half_size := 30.0) -> void:
	half_size = arena_half_size
	_pos.resize(MAX)
	_vel.resize(MAX)
	_push.resize(MAX)
	_kick.resize(MAX)
	_facing.resize(MAX)
	_hp.resize(MAX)
	_speed.resize(MAX)
	_damage.resize(MAX)
	_flash.resize(MAX)
	_phase.resize(MAX)
	_next.resize(MAX)
	_side = ceili(half_size * 2.0 / CELL) + 1
	_heads.resize(_side * _side)
	_buffer.resize(MAX * STRIDE)
	_buffer.fill(1.0)


func _ready() -> void:
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	# Without instance colours the web renderer draws the swarm black.
	_multimesh.use_colors = true
	_multimesh.use_custom_data = true
	_multimesh.mesh = Shapes.zombie_mesh()
	_multimesh.instance_count = MAX
	_multimesh.visible_instance_count = 0
	var view := MultiMeshInstance3D.new()
	view.multimesh = _multimesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The engine cannot work out the bounds of a hand-filled buffer.
	view.custom_aabb = AABB(Vector3(-half_size, 0, -half_size), Vector3(half_size * 2, 3, half_size * 2))
	add_child(view)


func spawn(id: String, at: Vector2) -> bool:
	if count >= MAX:
		return false
	var row := Db.row("enemies", id)
	_pos[count] = _clamped(at)
	_vel[count] = Vector2.ZERO
	_push[count] = Vector2.ZERO
	_kick[count] = Vector2.ZERO
	_facing[count] = Vector2(0, 1)
	_hp[count] = float(row["health"])
	_speed[count] = float(row["speed"]) * _rng.randf_range(0.85, 1.15)
	_damage[count] = float(row["damage"])
	_flash[count] = 0.0
	_phase[count] = _rng.randf() * TAU
	count += 1
	_grid_dirty = true
	return true


func clear() -> void:
	count = 0
	_grid_dirty = true
	_draw()


func position_of(index: int) -> Vector2:
	return _pos[index]


func step(delta: float, target: Vector2) -> void:
	_tick += 1
	_rebuild_grid()
	var speed_mult := float(cause.get("speed", 1.0))
	var separation := float(cause.get("separation", 1.0))
	var right_only := bool(cause.get("right_turns_only", false))
	var worst_touch := 0.0
	for i in count:
		var to_target := target - _pos[i]
		var distance := to_target.length()
		if (i + _tick) % 3 == 0:
			_push[i] = _separation(i, separation)
		var wanted := _push[i] * 10.0
		if distance > 0.7:
			wanted += to_target / distance * _speed[i] * speed_mult
		if right_only:
			wanted = _turn_right(_facing[i], wanted, delta)
		_vel[i] = _vel[i].lerp(wanted, minf(1.0, 8.0 * delta))
		_kick[i] = _kick[i].lerp(Vector2.ZERO, minf(1.0, 7.0 * delta))
		_pos[i] = _clamped(_pos[i] + (_vel[i] + _kick[i]) * delta)
		_flash[i] = maxf(0.0, _flash[i] - delta * 8.0)
		_phase[i] = fposmod(_phase[i] + _vel[i].length() * delta * WALK_PER_METRE, TAU * 2.0)
		if _vel[i].length_squared() > 0.05:
			_facing[i] = _vel[i].normalized()
		if distance < TOUCH:
			worst_touch = maxf(worst_touch, _damage[i])
	_grid_dirty = true
	_draw()
	if worst_touch > 0.0:
		touched_player.emit(worst_touch)


## Hits up to `pierce` zombies along a line. Returns where the shot stops.
func damage_ray(from: Vector2, direction: Vector2, length: float, amount: float, kick: float, pierce: int) -> Vector2:
	var found: Array[Vector2] = []  # x = distance along the line, y = row
	for i in count:
		var offset := _pos[i] - from
		var along := offset.dot(direction)
		if along < 0.0 or along > length:
			continue
		if absf(offset.cross(direction)) <= BODY:
			found.append(Vector2(along, i))
	found.sort()
	var hits := mini(pierce, found.size())
	for h in hits:
		_hit(int(found[h].y), amount, direction * kick)
	_remove_dead()
	return from + direction * (found[hits - 1].x if found.size() >= pierce else length)


## Hits everyone in a wedge. Returns how many were hit.
func damage_arc(center: Vector2, direction: Vector2, arc_degrees: float, radius: float, amount: float, kick: float) -> int:
	var half_arc := deg_to_rad(arc_degrees) * 0.5
	var hits := 0
	for i in query_circle(center, radius + BODY):
		var offset := _pos[i] - center
		if offset.length() < 0.6 or absf(direction.angle_to(offset)) <= half_arc:
			_hit(i, amount, offset.normalized() * kick)
			hits += 1
	_remove_dead()
	return hits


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


func _hit(i: int, amount: float, kick: Vector2) -> void:
	_hp[i] -= amount
	_kick[i] += kick
	_flash[i] = 1.0


func _remove_dead() -> void:
	for i in range(count - 1, -1, -1):
		if _hp[i] > 0.0:
			continue
		var at := _pos[i]
		count -= 1
		_copy_row(count, i)
		_grid_dirty = true
		killed.emit(at)


func _copy_row(from: int, to: int) -> void:
	_pos[to] = _pos[from]
	_vel[to] = _vel[from]
	_push[to] = _push[from]
	_kick[to] = _kick[from]
	_facing[to] = _facing[from]
	_hp[to] = _hp[from]
	_speed[to] = _speed[from]
	_damage[to] = _damage[from]
	_flash[to] = _flash[from]
	_phase[to] = _phase[from]


func _separation(i: int, strength: float) -> Vector2:
	var reach := 0.9 * maxf(strength, 0.5)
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
						push += away / gap * (1.0 - gap / reach) if gap > 0.01 else Vector2.from_angle(_phase[i])
				other = _next[other]
	return push


## Screen-right is clockwise from above, which is a positive angle in (x, z).
func _turn_right(facing: Vector2, wanted: Vector2, delta: float) -> Vector2:
	var turn := facing.angle_to(wanted)
	if turn < -0.05:
		turn += TAU
	return facing.rotated(clampf(turn, 0.0, TURN_RATE * delta)) * wanted.length()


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
	for i in count:
		var o := i * STRIDE
		var face := _facing[i] * MODEL_SCALE
		_buffer[o] = face.y
		_buffer[o + 1] = 0.0
		_buffer[o + 2] = face.x
		_buffer[o + 3] = _pos[i].x
		_buffer[o + 4] = 0.0
		_buffer[o + 5] = MODEL_SCALE
		_buffer[o + 6] = 0.0
		_buffer[o + 7] = 0.0
		_buffer[o + 8] = -face.x
		_buffer[o + 9] = 0.0
		_buffer[o + 10] = face.y
		_buffer[o + 11] = _pos[i].y
		_buffer[o + 16] = _flash[i]
		_buffer[o + 17] = _phase[i]
		_buffer[o + 18] = minf(1.0, _vel[i].length() / FULL_STRIDE_SPEED)
	if _multimesh.instance_count == MAX:
		_multimesh.buffer = _buffer
		_multimesh.visible_instance_count = count
