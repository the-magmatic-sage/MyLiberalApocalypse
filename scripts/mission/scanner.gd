class_name Scanner
extends Node3D
## The stolen brain scanner. It is picked up by walking over it, carried overhead with both hands, and thrown
## with Shoot. At its building it digs in and scans for as long as the hero stays near.

signal picked_up
signal dropped
signal landed(at: Vector2)
signal settled
signal beeped

enum Where { AWAY, LYING, CARRIED, FLYING, WORKING }

const REACH := 1.5
const FLIGHT := 0.55
const SCREEN := Color(0.45, 1.0, 0.62)

var where := Where.AWAY
var at: Vector2:
	get:
		return Vector2(position.x, position.z)
	set(value):
		position = Vector3(value.x, position.y, value.y)

var _nav: Nav
var _wait := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _age := 0.0
var _beep := 0.0
var _dish := Node3D.new()
var _ring := MeshInstance3D.new()
var _halo := MeshInstance3D.new()
var _clock := Label3D.new()


func _init(nav: Nav) -> void:
	_nav = nav
	visible = false
	_build()


## Lies here until somebody comes for it.
func lie(spot: Vector2) -> void:
	where = Where.LYING
	visible = true
	at = spot
	position.y = 0.0
	_wait = 0.4
	_ring.visible = false
	_clock.visible = false


func put_away() -> void:
	if where == Where.CARRIED:
		dropped.emit()
	where = Where.AWAY
	visible = false


func step(delta: float, hero: Vector2, site: Vector2, rules: Dictionary) -> void:
	_age += delta
	_wait -= delta
	match where:
		Where.LYING:
			if _wait <= 0.0 and hero.distance_to(at) < REACH:
				where = Where.CARRIED
				picked_up.emit()
		Where.CARRIED:
			at = hero
			position.y = 2.06 + 0.03 * sin(_age * 9.0)
		Where.FLYING:
			var share := clampf(1.0 - _wait / FLIGHT, 0.0, 1.0)
			at = _from.lerp(_to, share)
			position.y = lerpf(2.0, 0.0, share) + 1.6 * sin(share * PI)
			if share >= 1.0:
				landed.emit(at)
				lie(at)
				_wait = 0.25
		Where.WORKING:
			_dish.rotation.y += delta * 3.0
			_beep -= delta
			if _beep <= 0.0:
				_beep = 1.5
				beeped.emit()
	if where in [Where.LYING, Where.CARRIED] and at.distance_to(site) < float(rules["radius"]):
		if where == Where.CARRIED:
			dropped.emit()
		where = Where.WORKING
		at = site
		position.y = 0.0
		_ring.visible = true
		_ring.scale = Vector3(float(rules["stay"]), 0.1, float(rules["stay"]))
		settled.emit()
	_halo.visible = where == Where.LYING
	_halo.scale = Vector3.ONE * (1.0 + 0.08 * sin(_age * 5.0))


func throw(from: Vector2, direction: Vector2, distance: float) -> void:
	if where != Where.CARRIED:
		return
	# It stops short of walls, and never lands inside a tent.
	var far := maxf(0.0, _nav.shot_length(from, direction, distance) - 0.8)
	while far > 0.5 and not _nav.is_open(from + direction * far):
		far -= 0.5
	where = Where.FLYING
	_from = from
	_to = (from + direction * far).clamp(Vector2.ONE * (1.5 - _nav.half), Vector2.ONE * (_nav.half - 1.5))
	_wait = FLIGHT
	dropped.emit()


## Seconds left, written over the machine where the eyes are.
func show_time(seconds: float, near: bool) -> void:
	_clock.visible = where == Where.WORKING
	_clock.text = "%d" % ceili(seconds) if near else "COME BACK"
	_clock.modulate = SCREEN if near else Color(1.0, 0.35, 0.25)


func _build() -> void:
	_clock.font = Look.LOUD
	_clock.font_size = 96
	_clock.outline_size = 22
	_clock.outline_modulate = Look.INK
	_clock.pixel_size = 0.011
	_clock.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_clock.no_depth_test = true
	_clock.position.y = 2.3
	_clock.visible = false
	add_child(_clock)
	var shell := Mason.new()
	var paint := Color(Color("d8dcd2"), Mason.METAL)
	shell.box(Vector3.ZERO, Vector3(0.95, 0.5, 0.62), paint)
	shell.box(Vector3(0, 0.5, 0), Vector3(0.8, 0.07, 0.5), Color("c4472f"))
	for side: float in [-1.0, 1.0]:
		shell.box(Vector3(side * 0.56, 0.18, 0), Vector3(0.1, 0.16, 0.46), Color("3a3944"))
		shell.column(Vector3(side * 0.3, 0.57, -0.1), 0.05, 0.03, 0.34, Color("3a3944"), 6)
	add_child(shell.finish())
	var lit := Mason.new()
	lit.box(Vector3(0, 0.12, 0.32), Vector3(0.62, 0.28, 0.02), SCREEN * 1.5)
	for side: float in [-1.0, 1.0]:
		lit.ball(Vector3(side * 0.3, 0.95, -0.1), Vector3.ONE * 0.07, SCREEN * 2.0, 6, 4)
	add_child(lit.finish(true))
	# A helmet too small for anybody, on a stalk that turns.
	var dish := Mason.new()
	dish.column(Vector3(0, 0.55, 0), 0.07, 0.07, 0.3, Color("3a3944"), 7)
	dish.column(Vector3(0, 0.82, 0), 0.12, 0.34, 0.2, paint, 12, false)
	dish.box(Vector3(0.2, 0.86, 0), Vector3(0.3, 0.06, 0.06), Color("c4472f"))
	_dish.add_child(dish.finish())
	add_child(_dish)
	for view: MeshInstance3D in [_ring, _halo]:
		var circle := TorusMesh.new()
		circle.inner_radius = 0.975 if view == _ring else 0.95
		circle.outer_radius = 1.0 if view == _ring else 1.1
		circle.rings = 64
		circle.ring_segments = 4
		view.mesh = circle
		view.position.y = 0.07
		view.material_override = Arena.paint(Color(SCREEN, 0.7) if view == _ring else Color(1.0, 0.82, 0.25, 0.9))
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)
	_ring.visible = false
