class_name SoftShadows
extends MultiMeshInstance3D
## One soft shadow under everything that moves, all in one draw call. The shape is worked out in
## shaders/soft_shadow.gdshader, so there is no shadow map and no second pass over the crowd.

const MOST := 480
const STRIDE := 16
const PERSON := Vector2(0.4, 1.75)

var _buffer := PackedFloat32Array()
var _count := 0


func _init(half_size: float) -> void:
	_buffer.resize(MOST * STRIDE)
	for i in MOST:
		_buffer[i * STRIDE] = 1.0
		_buffer[i * STRIDE + 5] = 1.0
		_buffer[i * STRIDE + 7] = 0.05
		_buffer[i * STRIDE + 10] = 1.0
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/soft_shadow.gdshader")
	# Under every other see-through thing on the ground.
	paint.render_priority = -10
	sheet.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = sheet
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = Pond.GROUND_LAYER
	custom_aabb = AABB(Vector3(-half_size - 30, 0, -half_size - 30), Vector3(half_size * 2 + 60, 1, half_size * 2 + 60))


func begin() -> void:
	_count = 0


func add(at: Vector2, size := PERSON) -> void:
	if _count == MOST:
		return
	var o := _count * STRIDE
	_buffer[o + 3] = at.x
	_buffer[o + 11] = at.y
	_buffer[o + 12] = size.x
	_buffer[o + 13] = size.y
	_count += 1


func finish() -> void:
	multimesh.buffer = _buffer
	multimesh.visible_instance_count = _count


func count() -> int:
	return _count
