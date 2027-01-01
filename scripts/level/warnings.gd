class_name Warnings
extends Node3D
## Red shapes on the ground that fill up and then strike. Every boss attack uses these.

signal struck(at: Vector2, damage: float)
signal hero_struck(damage: float)

const MOST := 20
const RED := Color(1.0, 0.16, 0.12)


class Warning:
	var at := Vector2.ZERO
	## Zero for a circle. Otherwise a lane from `at` towards `end`.
	var end := Vector2.ZERO
	var is_lane := false
	var size := 1.0  # Radius of a circle, width of a lane
	var wait := 0.0  # Before it shows
	var delay := 1.0
	var age := 0.0
	var damage := 0.0
	var outer: MeshInstance3D
	var inner: MeshInstance3D


var active: Array[Warning] = []

var _spare: Array[Warning] = []
var _disc := CylinderMesh.new()
var _bar := BoxMesh.new()


func _init() -> void:
	_disc.top_radius = 1.0
	_disc.bottom_radius = 1.0
	_disc.height = 0.02
	_bar.size = Vector3(1, 0.02, 1)
	for i in MOST:
		var warning := Warning.new()
		warning.outer = _view(0.28, 0.07)
		warning.inner = _view(0.5, 0.09)
		_spare.append(warning)


func circle(at: Vector2, radius: float, delay: float, damage: float, wait := 0.0) -> void:
	_add(at, at, false, radius, delay, damage, wait)


## With no damage it is only a warning: whatever drives down the lane does the harm.
func lane(from: Vector2, to: Vector2, width: float, delay: float, damage := 0.0) -> void:
	_add(from, to, true, width, delay, damage, 0.0)


func clear() -> void:
	while not active.is_empty():
		_drop(active.size() - 1)


func step(delta: float, hero: Vector2) -> void:
	for i in range(active.size() - 1, -1, -1):
		var warning := active[i]
		if warning.wait > 0.0:
			warning.wait -= delta
			continue
		warning.age += delta
		_show(warning)
		if warning.age < warning.delay:
			continue
		var hit := _holds(warning, hero)
		var at := warning.at
		var damage := warning.damage
		_drop(i)
		if damage > 0.0:
			struck.emit(at, damage)
			if hit:
				hero_struck.emit(damage)


## Whether standing here will hurt soon.
func is_danger(at: Vector2) -> bool:
	return active.any(func(warning: Warning) -> bool: return warning.wait <= 0.0 and _holds(warning, at))


func _holds(warning: Warning, at: Vector2) -> bool:
	if not warning.is_lane:
		return at.distance_to(warning.at) <= warning.size + 0.2
	return Geometry2D.get_closest_point_to_segment(at, warning.at, warning.end).distance_to(at) <= warning.size * 0.5 + 0.2


func _add(at: Vector2, end: Vector2, is_lane: bool, size: float, delay: float, damage: float, wait: float) -> void:
	if _spare.is_empty():
		return
	var warning: Warning = _spare.pop_back()
	warning.at = at
	warning.end = end
	warning.is_lane = is_lane
	warning.size = size
	warning.delay = delay
	warning.damage = damage
	warning.wait = wait
	warning.age = 0.0
	warning.outer.mesh = _bar if is_lane else _disc
	warning.inner.mesh = warning.outer.mesh
	active.append(warning)


func _drop(index: int) -> void:
	var warning := active[index]
	warning.outer.visible = false
	warning.inner.visible = false
	active.remove_at(index)
	_spare.append(warning)


func _show(warning: Warning) -> void:
	var share := clampf(warning.age / warning.delay, 0.02, 1.0)
	warning.outer.visible = true
	warning.inner.visible = true
	if not warning.is_lane:
		for view: MeshInstance3D in [warning.outer, warning.inner]:
			view.rotation.y = 0.0
			view.position = Vector3(warning.at.x, view.position.y, warning.at.y)
		warning.outer.scale = Vector3(warning.size, 1, warning.size)
		warning.inner.scale = Vector3(warning.size * share, 1, warning.size * share)
		return
	var along := warning.end - warning.at
	for view: MeshInstance3D in [warning.outer, warning.inner]:
		var part := share if view == warning.inner else 1.0
		var middle := warning.at + along * part * 0.5
		view.position = Vector3(middle.x, view.position.y, middle.y)
		view.rotation.y = atan2(along.x, along.y)
		view.scale = Vector3(warning.size, 1, maxf(0.1, along.length() * part))


func _view(strength: float, height: float) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.material_override = Arena.paint(Color(RED, strength))
	view.position.y = height
	view.visible = false
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view
