class_name Gore
extends Node3D
## Blood in the air and on the ground. Two fixed pools, one draw call each, nothing made in a fight.
## Zombies only. Settings.gore picks the colour or turns it off.

const DROPS := 200
const BLOTS := 140
const PULL := 18.0
## Seconds a blot lies, fades at the end of that, and takes to spread.
const STAY := 14.0
const FADE := 3.0
const SPREAD := 0.5
## Seconds between two drips of a zombie that lost an arm.
const DRIP := 0.3
## Dark, never the bright red of a danger zone.
const COLOURS: Dictionary[Settings.Blood, Color] = {
	Settings.Blood.RED: Color(0.27, 0.012, 0.03), Settings.Blood.SLIME: Color(0.2, 0.42, 0.05)}

var _drops: MultiMesh
var _blots: MultiMesh
var _drop_at := PackedVector3Array()
var _drop_speed := PackedVector3Array()
var _drop_size := PackedFloat32Array()  # 0 when it is not flying
var _blot_at := PackedVector3Array()
var _blot_size := PackedFloat32Array()
var _blot_age := PackedFloat32Array()
var _next_drop := 0
var _next_blot := 0
var _drip := 0.0


func _init() -> void:
	for column: Variant in [_drop_at, _drop_speed, _drop_size]:
		column.resize(DROPS)
	for column: Variant in [_blot_at, _blot_size, _blot_age]:
		column.resize(BLOTS)
	_blot_age.fill(STAY)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 6
	ball.rings = 3
	var wet := StandardMaterial3D.new()
	wet.vertex_color_use_as_albedo = true
	wet.roughness = 0.35
	ball.material = wet
	_drops = _pool(ball, DROPS)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 2.0
	var stain := ShaderMaterial.new()
	stain.shader = preload("res://shaders/blood_pool.gdshader")
	stain.render_priority = -1
	flat.material = stain
	_blots = _pool(flat, BLOTS)


static func wanted() -> bool:
	return Settings.gore != Settings.Blood.OFF


static func colour() -> Color:
	return COLOURS.get(Settings.gore, Color.BLACK)


func clear() -> void:
	_drop_size.fill(0.0)
	_blot_age.fill(STAY)
	for pool: MultiMesh in [_drops, _blots]:
		for i in pool.instance_count:
			_hide(pool, i)


## A hit: drops fly out of the back, along the shot.
func splash(at: Vector3, along: Vector2, drops: int) -> void:
	for n in drops:
		var speed := randf_range(1.5, 6.0)
		_drop(at, Vector3(along.x * speed + randf_range(-1.3, 1.3), randf_range(0.5, 3.5), along.y * speed + randf_range(-1.3, 1.3)), randf_range(0.03, 0.085))


## A wound pumps.
func spurt(at: Vector3, out: Vector3, strength: float) -> void:
	for n in 2:
		var loose := Vector3(randf_range(-0.7, 0.7), randf_range(0.0, 1.0), randf_range(-0.7, 0.7))
		_drop(at, out * randf_range(2.0, 4.2) * strength + Vector3.UP * 1.6 * strength + loose, randf_range(0.035, 0.085))


## A body bursts, because too many are falling at once.
func burst(at: Vector3) -> void:
	for n in 14:
		_drop(at, Vector3(randf_range(-4, 4), randf_range(2, 6), randf_range(-4, 4)), randf_range(0.05, 0.15))
	blot(at, 0.9)


## A blot on the ground that spreads to `size` metres across its middle.
func blot(at: Vector3, size: float) -> void:
	var i := _next_blot
	_next_blot = (_next_blot + 1) % BLOTS
	# Each one a hair higher than the last, so they never flicker through each other.
	_blot_at[i] = Vector3(at.x, Ground.height(Vector2(at.x, at.z)) + 0.02 + 0.0001 * i, at.z)
	_blot_size[i] = size * randf_range(0.85, 1.15)
	_blot_age[i] = 0.0
	_blots.set_instance_custom_data(i, Color(randf(), 0, 0))
	_blots.set_instance_color(i, Color(colour(), 0.92))
	_show_blot(i)


## `lost` are the arms of every living zombie, and `at` where they stand.
func step(delta: float, count: int, at: PackedVector2Array, lost: PackedInt32Array) -> void:
	_drip += delta
	if _drip > DRIP:
		_drip = 0.0
		for i in count:
			if lost[i] != 0:
				_drop(Vector3(at[i].x, Ground.height(at[i]) + 1.1, at[i].y), Vector3(randf_range(-0.8, 0.8), 0.4, randf_range(-0.8, 0.8)), 0.07)
	for i in DROPS:
		if _drop_size[i] > 0.0:
			_fly(i, delta)
	for i in BLOTS:
		var age := _blot_age[i]
		if age >= STAY:
			continue
		_blot_age[i] = age + delta
		if age < SPREAD:
			_show_blot(i)
		elif age + delta >= STAY:
			_hide(_blots, i)
		elif age > STAY - FADE:
			_blots.set_instance_color(i, Color(colour(), 0.92 * (STAY - age) / FADE))


func _drop(at: Vector3, speed: Vector3, size: float) -> void:
	var i := _next_drop
	_next_drop = (_next_drop + 1) % DROPS
	_drop_at[i] = at
	_drop_speed[i] = speed
	_drop_size[i] = size
	_drops.set_instance_color(i, colour() * randf_range(1.0, 1.6))


func _fly(i: int, delta: float) -> void:
	_drop_speed[i].y -= PULL * delta
	_drop_at[i] += _drop_speed[i] * delta
	var at := _drop_at[i]
	var size := _drop_size[i]
	if at.y <= Ground.height(Vector2(at.x, at.z)):
		_drop_size[i] = 0.0
		_hide(_drops, i)
		if size > 0.06:
			blot(at, size * 3.0)
		return
	# Drawn out along its flight.
	var speed := _drop_speed[i].length()
	var along := _drop_speed[i] / maxf(speed, 0.01)
	var side := along.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	_drops.set_instance_transform(i, Transform3D(Basis(side * size, along * size * (1.0 + speed * 0.3), side.cross(along) * size), at))


func _show_blot(i: int) -> void:
	var at := _blot_at[i]
	var share := minf(1.0, _blot_age[i] / SPREAD)
	var size := _blot_size[i] * (0.35 + 0.65 * (1.0 - (1.0 - share) * (1.0 - share)))
	_blots.set_instance_transform(i, Transform3D(Ground.tilt(Ground.normal(Vector2(at.x, at.z))).scaled_local(Vector3.ONE * size), at))


static func _hide(pool: MultiMesh, i: int) -> void:
	pool.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _pool(mesh: Mesh, size: int) -> MultiMesh:
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = true
	pool.use_custom_data = true
	pool.mesh = mesh
	pool.instance_count = size
	for i in size:
		_hide(pool, i)
	var view := MultiMeshInstance3D.new()
	view.multimesh = pool
	view.layers = Pond.GROUND_LAYER
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
	add_child(view)
	return pool
