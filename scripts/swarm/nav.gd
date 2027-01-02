class_name Nav
extends RefCounted
## Which ground is blocked, in 1 m cells, and the way to the hero around it.
## The way is flooded out from the hero a few cells per tick, so no tick pays for all of it.

enum Kind { OPEN, LOW, TALL }  # LOW stops feet. TALL stops shots too.

const REACH := 46  # Steps flooded, a little more than zombies ever spawn away
const CELLS_PER_TICK := 400
const AROUND: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

var half := 30.0
## True while nothing is blocked. Everyone then walks straight, at no cost.
var empty := true

var reach := REACH
var _side := 0
var _kind := PackedByteArray()
var _steps := PackedInt32Array()  # Steps to the hero from each cell, or -1
var _next_steps := PackedInt32Array()
var _queue := PackedInt32Array()
var _head := 0
var _tail := 0
var _working := false
var _goal := -1


func _init(half_size: float) -> void:
	half = half_size
	_side = ceili(half * 2.0)
	_kind.resize(_side * _side)
	_steps.resize(_side * _side)
	_steps.fill(-1)
	_next_steps.resize(_side * _side)
	_queue.resize(_side * _side)


func block(area: Rect2, kind: Kind) -> void:
	for y in range(maxi(0, floori(area.position.y + half)), mini(_side, ceili(area.end.y + half))):
		for x in range(maxi(0, floori(area.position.x + half)), mini(_side, ceili(area.end.x + half))):
			_kind[y * _side + x] = kind
	if kind != Kind.OPEN:
		empty = false
	_goal = -1


func kind_at(at: Vector2) -> int:
	return _kind[_cell(at)]


func is_open(at: Vector2) -> bool:
	return _kind[_cell(at)] == Kind.OPEN


## Whether the hero can be walked to from here. Only known near the hero.
func is_reachable(at: Vector2) -> bool:
	return empty or _steps[_cell(at)] >= 0


## Call once a tick.
func follow(target: Vector2, budget := CELLS_PER_TICK) -> void:
	if empty:
		return
	if not _working:
		var goal := _cell(target)
		if goal == _goal or _kind[goal] != Kind.OPEN:
			return
		_goal = goal
		_next_steps.fill(-1)
		_next_steps[goal] = 0
		_queue[0] = goal
		_head = 0
		_tail = 1
		_working = true
	for n in budget:
		if _head >= _tail:
			break
		var cell := _queue[_head]
		_head += 1
		var steps := _next_steps[cell] + 1
		if steps > reach:
			break
		var x := cell % _side
		if x > 0:
			_visit(cell - 1, steps)
		if x < _side - 1:
			_visit(cell + 1, steps)
		if cell >= _side:
			_visit(cell - _side, steps)
		if cell < _side * (_side - 1):
			_visit(cell + _side, steps)
	if _head >= _tail or _next_steps[_queue[_head]] >= reach:
		var done := _next_steps
		_next_steps = _steps
		_steps = done
		_working = false


## Which way to walk from here: straight if nothing is in between, else around.
func way(from: Vector2, to: Vector2) -> Vector2:
	if empty or is_clear(from, to):
		return (to - from).normalized()
	var here := Vector2i((from + Vector2.ONE * half).floor())
	var best := _steps_at(here)
	if best < 0:
		best = 1 << 30
	var step := Vector2i.ZERO
	for offset in AROUND:
		var steps := _steps_at(here + offset)
		if steps < 0 or steps >= best:
			continue
		# No cutting corners.
		if offset.x != 0 and offset.y != 0 and (_steps_at(here + Vector2i(offset.x, 0)) < 0 or _steps_at(here + Vector2i(0, offset.y)) < 0):
			continue
		best = steps
		step = offset
	if step == Vector2i.ZERO:
		return (to - from).normalized()
	return (Vector2(here + step) + Vector2.ONE * (0.5 - half) - from).normalized()


func is_clear(from: Vector2, to: Vector2) -> bool:
	if empty:
		return true
	var count := ceili(from.distance_to(to) / 0.8)
	for i in range(1, count):
		if _kind[_cell(from.lerp(to, float(i) / count))] != Kind.OPEN:
			return false
	return true


## Where a walker ends up: slides along whatever is in the way.
func slide(from: Vector2, to: Vector2) -> Vector2:
	if empty or _kind[_cell(to)] == Kind.OPEN or _kind[_cell(from)] != Kind.OPEN:
		return to
	if _kind[_cell(Vector2(to.x, from.y))] == Kind.OPEN:
		return Vector2(to.x, from.y)
	if _kind[_cell(Vector2(from.x, to.y))] == Kind.OPEN:
		return Vector2(from.x, to.y)
	return from


## How far a shot flies before a wall stops it.
func shot_length(from: Vector2, direction: Vector2, length: float) -> float:
	if empty:
		return length
	var at := 0.0
	while at < length:
		if _kind[_cell(from + direction * at)] == Kind.TALL:
			return at
		at += 0.4
	return length


func _visit(cell: int, steps: int) -> void:
	if _next_steps[cell] < 0 and _kind[cell] == Kind.OPEN:
		_next_steps[cell] = steps
		_queue[_tail] = cell
		_tail += 1


func _steps_at(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= _side or cell.y >= _side:
		return -1
	return _steps[cell.y * _side + cell.x]


func _cell(at: Vector2) -> int:
	return clampi(floori(at.y + half), 0, _side - 1) * _side + clampi(floori(at.x + half), 0, _side - 1)
