class_name SwarmView
extends MultiMeshInstance3D
## Draws all the swarm's rows with one MultiMesh. Citizens use a second one.

## Floats per zombie in the buffer: 12 transform, 4 colour, 4 custom.
const STRIDE := 20
## Slightly larger than life, so one zombie still reads from the game camera.
const MODEL_SCALE := 1.06

var _buffer := PackedFloat32Array()


func _init(most: int, half_size: float, mesh := CrowdLook.mesh()) -> void:
	_buffer.resize(most * STRIDE)
	_buffer.fill(1.0)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	# Without instance colours the web renderer draws the swarm black.
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = most
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The pond's mirror draws everything on layer 1 again. The crowd would double the work of every fight there.
	layers = Pond.GROUND_LAYER
	# The engine cannot work out the bounds of a hand-filled buffer.
	custom_aabb = AABB(Vector3(-half_size, 0, -half_size), Vector3(half_size * 2, 3, half_size * 2))


func keep_clear(at: Vector2) -> void:
	(multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("hero", Vector3(at.x, 0, at.y))


func show_rows(count: int, at: PackedVector2Array, facing: PackedVector2Array, flash: PackedFloat32Array,
		phase: PackedFloat32Array, clip: PackedInt32Array, seeds: PackedFloat32Array) -> void:
	for i in count:
		var o := i * STRIDE
		var face := facing[i] * MODEL_SCALE
		_buffer[o] = face.y
		_buffer[o + 1] = 0.0
		_buffer[o + 2] = face.x
		_buffer[o + 3] = at[i].x
		_buffer[o + 4] = 0.0
		_buffer[o + 5] = MODEL_SCALE
		_buffer[o + 6] = 0.0
		_buffer[o + 7] = 0.0
		_buffer[o + 8] = -face.x
		_buffer[o + 9] = 0.0
		_buffer[o + 10] = face.y
		_buffer[o + 11] = at[i].y
		_buffer[o + 16] = flash[i]
		_buffer[o + 17] = phase[i]
		_buffer[o + 18] = clip[i]
		_buffer[o + 19] = seeds[i]
	multimesh.buffer = _buffer
	multimesh.visible_instance_count = count
