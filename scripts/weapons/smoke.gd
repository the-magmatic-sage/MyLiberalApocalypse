class_name Smoke
extends Node3D
## Soft puffs and the muzzle flash. Every piece exists from the start and is used again.

const PUFFS := 64
const FLASH_TIME := 0.05
const HOT := Color(1.0, 0.97, 0.8)
const FIRE := Color(1.0, 0.55, 0.12)

var _puffs: MultiMeshInstance3D
var _at := PackedVector3Array()
var _speed := PackedVector3Array()
var _age := PackedFloat32Array()
var _time := PackedFloat32Array()
var _size := PackedFloat32Array()
var _paint := PackedColorArray()
var _next := 0
var _flame := MeshInstance3D.new()
var _glow := MeshInstance3D.new()
var _flash_left := 0.0


func _ready() -> void:
	for column: Variant in [_at, _speed, _age, _time, _size, _paint]:
		column.resize(PUFFS)
	_age.fill(9.0)
	_time.fill(1.0)
	_puffs = pool(soft_disc(1.0, Color.WHITE), PUFFS, glowing(false, true))
	add_child(_puffs)
	_flame.mesh = _flame_mesh()
	_flame.material_override = glowing(true)
	_glow.mesh = soft_disc(1.0, FIRE)
	_glow.material_override = glowing(true)
	_glow.rotation.x = -PI * 0.5
	for view: MeshInstance3D in [_flame, _glow]:
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.visible = false
		add_child(view)


## `muzzle` looks along the barrel. The ground lights up too, unless flashes are switched off.
func flash(muzzle: Transform3D, power: float) -> void:
	var size := power * randf_range(0.85, 1.25)
	_flame.global_transform = Transform3D(muzzle.basis.orthonormalized() * Basis(Vector3.BACK, randf() * TAU), muzzle.origin)
	_flame.scale = Vector3(size, size, size * randf_range(0.8, 1.3))
	_flame.transparency = 0.0 if Settings.flashes else 0.6
	_flame.visible = true
	light_ground(Vector2(muzzle.origin.x, muzzle.origin.z), 0.8 + 0.8 * power, FLASH_TIME)


func light_ground(at: Vector2, size: float, seconds: float) -> void:
	_glow.global_position = Vector3(at.x, Ground.height(at) + 0.12, at.y)
	_glow.scale = Vector3.ONE * size
	_glow.transparency = 0.68
	_glow.visible = Settings.flashes
	_flash_left = seconds


func puff(at: Vector3, speed: Vector3, size: float, seconds: float, colour := Color(0.72, 0.7, 0.68, 0.22)) -> void:
	var i := _next
	_next = (_next + 1) % PUFFS
	_at[i] = at
	_speed[i] = speed
	_size[i] = size
	_age[i] = 0.0
	_time[i] = seconds
	_paint[i] = colour


func _process(delta: float) -> void:
	_flash_left -= delta
	if _flash_left <= 0.0:
		_flame.visible = false
		_glow.visible = false
	for i in PUFFS:
		if _age[i] > _time[i]:
			continue
		_age[i] += delta
		var share := minf(1.0, _age[i] / _time[i])
		_speed[i] *= exp(-4.0 * delta)
		_at[i] += (_speed[i] + Vector3.UP * 0.35) * delta
		var wide := _size[i] * (0.35 + 0.65 * sqrt(share)) if share < 1.0 else 0.0
		_puffs.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * wide), _at[i]))
		_puffs.multimesh.set_instance_color(i, Color(_paint[i], _paint[i].a * (1.0 - share)))


## Three crossed tongues of fire along +z, and a star around the barrel.
static func _flame_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in 3:
		var across := Vector3.UP.rotated(Vector3.BACK, PI * turn / 3.0)
		for side: float in [-1.0, 1.0]:
			_triangle(tool, Vector3.ZERO, across * 0.11 * side + Vector3(0, 0, 0.2), Vector3(0, 0, 0.72))
	for spike in 5:
		var out := Vector3.UP.rotated(Vector3.BACK, TAU * spike / 5.0)
		var beside := out.cross(Vector3.BACK) * 0.045
		_triangle(tool, Vector3(0, 0, 0.03), out * 0.07 + beside, out * 0.3 + Vector3(0, 0, 0.14))
		_triangle(tool, Vector3(0, 0, 0.03), out * 0.07 - beside, out * 0.3 + Vector3(0, 0, 0.14))
	return tool.commit()


static func _triangle(tool: SurfaceTool, hot: Vector3, edge: Vector3, far: Vector3) -> void:
	for corner: Array in [[hot, HOT], [edge, Color(FIRE, 0.25)], [far, Color(FIRE, 0.75)]]:
		tool.set_color(corner[1])
		tool.add_vertex(corner[0])


## A flat disc that fades out towards its edge.
static func soft_disc(radius: float, colour: Color) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		for corner: Array in [[Vector3.ZERO, colour], [_around(i + 1) * radius, Color(colour, 0)], [_around(i) * radius, Color(colour, 0)]]:
			tool.set_color(corner[1])
			tool.add_vertex(corner[0])
	return tool.commit()


static func _around(i: int) -> Vector3:
	return Vector3(cos(TAU * i / 14.0), sin(TAU * i / 14.0), 0)


## Plain bright paint from the mesh's own colours. Glowing paint adds its light to what is behind it.
static func glowing(adds := true, faces_camera := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if adds else BaseMaterial3D.BLEND_MODE_MIX
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	if faces_camera:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
	return material


static func pool(mesh: Mesh, amount: int, material: Material) -> MultiMeshInstance3D:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_colors = true
	all.mesh = mesh
	all.instance_count = amount
	for i in amount:
		all.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var view := MultiMeshInstance3D.new()
	view.multimesh = all
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 40, 400))
	return view
