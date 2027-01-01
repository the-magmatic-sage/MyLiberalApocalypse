class_name GunFx
extends Node3D
## Everything a gun shows: flash, smoke, tracers, cases, falling magazines, the laser sight and grenades.
## It only watches the player. The one thing it decides is when a grenade lands.

signal shaken(amount: float)
## Something audible happened away from the gun, such as a case landing or an explosion.
signal sounded(what: String, at: Vector2)

const LASER := Color(1.0, 0.1, 0.08)
const LASER_HEIGHT := 1.05

var _player: Player
var _swarm: Swarm
var _fx: Fx
var _smoke := Smoke.new()
var _spent := Spent.new()
var _grenades: Grenades
var _beam := MeshInstance3D.new()
var _dot := MeshInstance3D.new()
var _ball := MeshInstance3D.new()
var _ball_age := 1.0
var _ball_size := 1.0


func _init(player: Player, swarm: Swarm, fx: Fx) -> void:
	_player = player
	_swarm = swarm
	_fx = fx
	_grenades = Grenades.new(swarm)


func _ready() -> void:
	for node: Node3D in [_smoke, _spent, _grenades, _beam, _dot, _ball]:
		add_child(node)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.022, 0.022, 1.0)
	_light(_beam, bar, Color(LASER, 0.5))
	_light(_dot, Smoke.soft_disc(0.17, Color.WHITE), LASER, true)
	var ball := SphereMesh.new()
	ball.radial_segments = 20
	ball.rings = 10
	_light(_ball, ball, Color(1.0, 0.6, 0.2))
	_player.shot.connect(_on_shot)
	_player.lobbed.connect(_grenades.lob)
	_player.guns_changed.connect(_follow_guns)
	_spent.landed.connect(sounded.emit)
	_grenades.passed.connect(func(at: Vector3) -> void: _smoke.puff(at, Vector3.ZERO, 0.16, 0.4))
	_grenades.burst.connect(_on_burst)
	_follow_guns()


func _light(view: MeshInstance3D, mesh: Mesh, colour: Color, faces_camera := false) -> void:
	var paint := Smoke.glowing(true, faces_camera)
	paint.albedo_color = colour
	view.mesh = mesh
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visible = false


func _follow_guns() -> void:
	_grenades.clear()
	_spent.clear()
	for rig in _player.rigs:
		rig.ejected.connect(_spent.throw_case)
		rig.dropped.connect(_spent.drop_mag)


func _on_shot(ends: PackedVector2Array) -> void:
	var rig := _player.rig()
	var look := rig.look
	var power := float(look["flash"])
	var muzzle := Transform3D(rig.global_basis, rig.muzzle())
	var forward := muzzle.basis.z.normalized()
	if rig.silenced:
		_smoke.puff(muzzle.origin, forward * 1.6, 0.22, 0.45, Color(0.8, 0.8, 0.82, 0.35))
	else:
		_smoke.flash(muzzle, power * (1.35 if rig.braked else 1.0))
		_smoke.puff(muzzle.origin + forward * 0.2, forward * (1.5 + power), 0.2 + 0.28 * power, 0.35 + 0.3 * power)
		if rig.braked:
			for side: float in [-1.0, 1.0]:
				_smoke.puff(muzzle.origin, muzzle.basis.x.normalized() * side * 2.4, 0.3, 0.35)
	var tracer := Color(look["tracer"] as String)
	var from := Vector2(muzzle.origin.x, muzzle.origin.z)
	var heavy := float(look["recoil"]) > 2.0 and ends.size() == 1
	for end in ends:
		_fx.line(from, end, tracer.darkened(0.35) if rig.silenced else tracer, 2.2 if heavy else 1.0)
	shaken.emit(0.02 + 0.065 * float(look["recoil"]))


func _on_burst(at: Vector2, stats: Dictionary) -> void:
	_player.blast(at, stats)
	var middle := Vector3(at.x, 0.5, at.y)
	var radius := _player.boosts.raised(float(stats["blast"]), "area")
	_ball.position = middle
	_ball_size = radius * 1.1
	_ball_age = 0.0
	_fx.ring(at, radius, Color(1.0, 0.65, 0.25))
	for i in 9:
		var out := Vector3(cos(TAU * i / 9.0), randf_range(0.2, 0.9), sin(TAU * i / 9.0))
		_smoke.puff(middle + out * 0.5, out * radius * 2.2, radius * 0.75, randf_range(0.5, 0.95), Color(0.28, 0.25, 0.25, 0.55))
		_fx.line(at + Vector2(out.x, out.z) * 0.5, at + Vector2(out.x, out.z) * radius * randf_range(0.8, 1.25), Color(1.0, 0.7, 0.3))
	shaken.emit(0.38)
	sounded.emit("explosion", at)


func _process(delta: float) -> void:
	_ball_age += delta / 0.22
	_ball.visible = _ball_age < 1.0
	if _ball.visible:
		_ball.scale = Vector3.ONE * maxf(0.1, _ball_size * (0.35 + 0.65 * sqrt(_ball_age)))
		var bright := (0.9 if Settings.flashes else 0.35) * (1.0 - _ball_age)
		(_ball.material_override as StandardMaterial3D).albedo_color.a = bright
	_show_laser()


func _show_laser() -> void:
	var rig := _player.rig()
	var on := rig.has_laser and rig.is_ready() and _player.health > 0.0 and _player.is_visible_in_tree()
	_beam.visible = on
	_dot.visible = on
	if not on:
		return
	var from := rig.global_transform * rig.laser_at
	var flat := _player.flat()
	var reach := _first_hit(flat, _player.aim, float(_player.weapon().stats["range"]))
	var to := Vector3(flat.x, LASER_HEIGHT, flat.y) + Vector3(_player.aim.x, 0, _player.aim.y) * reach
	var along := to - from
	_beam.global_transform = Transform3D(Basis.looking_at(along).scaled_local(Vector3(1, 1, along.length())), from + along * 0.5)
	_dot.global_position = to


## How far the line of fire runs before a zombie stops it.
func _first_hit(from: Vector2, along: Vector2, reach: float) -> float:
	var nearest := reach
	for i in _swarm.count:
		var offset := _swarm.position_of(i) - from
		var far := offset.dot(along)
		if far > 0.0 and far < nearest and absf(offset.cross(along)) <= Swarm.BODY:
			nearest = far
	return maxf(0.5, nearest - 0.35)
