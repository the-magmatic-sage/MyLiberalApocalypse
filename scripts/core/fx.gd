class_name Fx
extends Node3D
## Fixed pools for plastic bits and shot lines. Nothing is created in a fight.

const BITS := 240
const LINES := 48
const NUMBERS := 12
const RINGS := 4
const RING_TIME := 0.35
const TRACER := Color(1.0, 0.95, 0.6)
const COLOURS: Array[Color] = [Color(0.45, 0.72, 0.42), Color(0.36, 0.33, 0.55), Color(0.9, 0.9, 0.95)]

var _bits: MultiMesh
var _lines: MultiMesh
var _bit_at := PackedVector3Array()
var _bit_speed := PackedVector3Array()
var _bit_life := PackedFloat32Array()
var _line_life := PackedFloat32Array()
var _next_bit := 0
var _next_line := 0
var _numbers: Array[Label3D] = []
var _number_life := PackedFloat32Array()
var _next_number := 0
var _rings: Array[MeshInstance3D] = []
var _ring_age := PackedFloat32Array()
var _ring_size := PackedFloat32Array()
var _next_ring := 0


func _ready() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3(0.2, 0.2, 0.2)
	_bits = _pool(cube, BITS)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.06, 0.06, 1.0)
	_lines = _pool(bar, LINES)
	_bit_at.resize(BITS)
	_bit_speed.resize(BITS)
	_bit_life.resize(BITS)
	_line_life.resize(LINES)

	_number_life.resize(NUMBERS)
	for i in NUMBERS:
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 96
		label.outline_size = 24
		label.visible = false
		add_child(label)
		_numbers.append(label)

	_ring_age.resize(RINGS)
	_ring_age.fill(RING_TIME)
	_ring_size.resize(RINGS)
	for i in RINGS:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.9
		torus.outer_radius = 1.0
		torus.rings = 40
		torus.ring_segments = 4
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		torus.material = paint
		var view := MeshInstance3D.new()
		view.mesh = torus
		view.visible = false
		add_child(view)
		_rings.append(view)


## The world holds its breath for a moment after a heavy hit.
func hit_stop() -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.06, true, false, true).timeout
	Engine.time_scale = 1.0


## A ring on the ground that grows to the reach of a skill.
func ring(at: Vector2, radius: float, colour: Color) -> void:
	var i := _next_ring
	_next_ring = (_next_ring + 1) % RINGS
	_rings[i].position = Vector3(at.x, 0.15, at.y)
	((_rings[i].mesh as TorusMesh).material as StandardMaterial3D).albedo_color = colour
	_ring_age[i] = 0.0
	_ring_size[i] = radius


## A big number for a critical hit or a heal.
func number(at: Vector2, text: String, colour := Color(1.0, 0.86, 0.25)) -> void:
	var i := _next_number
	_next_number = (_next_number + 1) % NUMBERS
	_numbers[i].text = text
	_numbers[i].modulate = colour
	_numbers[i].position = Vector3(at.x, 2.2, at.y)
	_numbers[i].visible = true
	_number_life[i] = 0.6


func pop(at: Vector3) -> void:
	for n in 6:
		var i := _next_bit
		_next_bit = (_next_bit + 1) % BITS
		_bit_at[i] = at
		_bit_speed[i] = Vector3(randf_range(-5, 5), randf_range(3, 8), randf_range(-5, 5))
		_bit_life[i] = randf_range(0.5, 0.9)
		_bits.set_instance_color(i, COLOURS[n % COLOURS.size()])


func line(from: Vector2, to: Vector2, colour := TRACER, wide := 1.0, height := 1.05) -> void:
	var i := _next_line
	_next_line = (_next_line + 1) % LINES
	var along := to - from
	if along.length() < 0.5:
		return
	var turned := Basis(Vector3.UP, atan2(along.x, along.y)).scaled_local(Vector3(wide, wide, along.length()))
	var middle := (from + to) * 0.5
	_lines.set_instance_transform(i, Transform3D(turned, Vector3(middle.x, height, middle.y)))
	_lines.set_instance_color(i, colour)
	_line_life[i] = 0.035 + 0.02 * wide


func _process(delta: float) -> void:
	for i in RINGS:
		if _ring_age[i] < RING_TIME:
			_ring_age[i] += delta
			var share := minf(1.0, _ring_age[i] / RING_TIME)
			_rings[i].visible = share < 1.0
			_rings[i].scale = Vector3.ONE * maxf(0.1, _ring_size[i] * sqrt(share))
			((_rings[i].mesh as TorusMesh).material as StandardMaterial3D).albedo_color.a = 1.0 - share * share
	for i in NUMBERS:
		if _number_life[i] > 0.0:
			_number_life[i] -= delta
			_numbers[i].position.y += delta * 2.5
			_numbers[i].visible = _number_life[i] > 0.0
	for i in BITS:
		if _bit_life[i] <= 0.0:
			continue
		_bit_life[i] -= delta
		_bit_speed[i].y -= 22.0 * delta
		_bit_at[i] += _bit_speed[i] * delta
		_bit_at[i].y = maxf(_bit_at[i].y, 0.1)
		var size := clampf(_bit_life[i] * 3.0, 0.0, 1.0)
		_bits.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), _bit_at[i]))
	for i in LINES:
		if _line_life[i] > 0.0:
			_line_life[i] -= delta
			if _line_life[i] <= 0.0:
				_lines.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _pool(mesh: PrimitiveMesh, size: int) -> MultiMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	mesh.material = material
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = true
	pool.mesh = mesh
	pool.instance_count = size
	for i in size:
		pool.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var view := MultiMeshInstance3D.new()
	view.multimesh = pool
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb = AABB(Vector3(-60, -1, -60), Vector3(120, 20, 120))
	add_child(view)
	return pool
