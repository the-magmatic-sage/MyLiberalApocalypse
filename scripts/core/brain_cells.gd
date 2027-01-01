class_name BrainCells
extends Node3D
## Brain Cells on the ground. Drawn in one call from a fixed pool.

signal collected(amount: int)

const MAX := 200
const REACH := 0.7
const PULL := 40.0

var count := 0

var _at := PackedVector2Array()
var _value := PackedInt32Array()
## Zero while lying still. Once pulled, a cell never lets go.
var _speed := PackedFloat32Array()
var _pool := MultiMesh.new()


func _init() -> void:
	_at.resize(MAX)
	_value.resize(MAX)
	_speed.resize(MAX)


func _ready() -> void:
	_pool.transform_format = MultiMesh.TRANSFORM_3D
	_pool.use_colors = true
	_pool.mesh = _piece()
	_pool.instance_count = MAX
	_pool.visible_instance_count = 0
	for i in MAX:
		_pool.set_instance_color(i, Color(1.0, 0.45, 0.72))
	var view := MultiMeshInstance3D.new()
	view.multimesh = _pool
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb = AABB(Vector3(-60, -1, -60), Vector3(120, 4, 120))
	add_child(view)


## What lies on the ground. Aura Coins bring their own.
func _piece() -> Mesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	var blob := SphereMesh.new()
	blob.radius = 0.2
	blob.height = 0.34
	blob.radial_segments = 8
	blob.rings = 4
	blob.material = material
	return blob


func _pose(_index: int) -> Basis:
	return Basis.IDENTITY


func drop(at: Vector2, value := 1) -> void:
	if count >= MAX:
		# The ground is full. Nothing is lost: the newest cell grows instead.
		_value[MAX - 1] += value
		return
	_at[count] = at
	_value[count] = value
	_speed[count] = 0.0
	count += 1


func clear() -> void:
	count = 0
	_pool.visible_instance_count = 0


func step(delta: float, target: Vector2, radius: float) -> void:
	var gained := 0
	for i in range(count - 1, -1, -1):
		var distance := _at[i].distance_to(target)
		if distance <= radius or _speed[i] > 0.0:
			_speed[i] += PULL * delta
			_at[i] = _at[i].move_toward(target, _speed[i] * delta)
			distance = _at[i].distance_to(target)
		if distance <= REACH:
			gained += _value[i]
			count -= 1
			_at[i] = _at[count]
			_value[i] = _value[count]
			_speed[i] = _speed[count]
	_draw()
	if gained > 0:
		collected.emit(gained)


func _draw() -> void:
	if _pool.instance_count != MAX:
		return
	for i in count:
		var size := minf(1.0 + 0.1 * (_value[i] - 1), 2.5)
		_pool.set_instance_transform(i, Transform3D(_pose(i).scaled(Vector3.ONE * size), Vector3(_at[i].x, 0.35, _at[i].y)))
	_pool.visible_instance_count = count
