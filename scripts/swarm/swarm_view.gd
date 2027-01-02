class_name SwarmView
extends MultiMeshInstance3D
## Draws all the swarm's rows with one MultiMesh. Citizens use a second one.

## Floats per zombie in the buffer: 12 transform, 4 colour, 4 custom. The colour is not a colour:
## it carries the lean (x, z), how much of the old pose still shows, and the length of a step.
const STRIDE := 20
## Slightly larger than life, so one zombie still reads from the game camera.
const MODEL_SCALE := 1.06

var _buffer := PackedFloat32Array()
var _fallen: Fallen


func _init(most: int, half_size: float, mesh := CrowdLook.mesh(), fallen: Fallen = null) -> void:
	_fallen = fallen
	if fallen:
		most += Fallen.MOST
		(mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("falls", fallen.moves)
	_buffer.resize(most * STRIDE)
	_buffer.fill(0.0)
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
	var paint := multimesh.mesh.surface_get_material(0) as ShaderMaterial
	paint.set_shader_parameter("hero", Vector3(at.x, 0, at.y))
	paint.set_shader_parameter("flesh", Gore.colour())


## Where a zombie stands: turned to its facing, upright on the slope.
static func place(at: Vector2, facing: Vector2) -> Transform3D:
	var turned := Basis(Vector3.UP, atan2(facing.x, facing.y)).scaled(Vector3.ONE * MODEL_SCALE)
	return Transform3D(Ground.tilt(Ground.normal(at)) * turned, Vector3(at.x, Ground.height(at), at.y))


func show_rows(count: int, at: PackedVector2Array, facing: PackedVector2Array, flash: PackedFloat32Array,
		phase: PackedFloat32Array, clip: PackedInt32Array, seeds: PackedFloat32Array, motion: CrowdMotion) -> void:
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
		if not Ground.flat:
			_stand_on_slope(o, place(at[i], facing[i]))
		_buffer[o + 12] = motion.bend[i].x
		_buffer[o + 13] = motion.bend[i].y
		_buffer[o + 14] = motion.fade[i]
		_buffer[o + 15] = motion.warp[i]
		# The four arm bits of Wounds share a number with the flash.
		_buffer[o + 16] = flash[i] + (motion.lost[i] >> 2)
		_buffer[o + 17] = phase[i] + motion.drag[i]
		_buffer[o + 18] = clip[i] + 4 * motion.from[i]
		_buffer[o + 19] = seeds[i]
	var shown := _add_fallen(count) if _fallen else count
	multimesh.buffer = _buffer
	multimesh.visible_instance_count = shown


## Fallen bodies follow the standing ones in the same draw call. Their transforms are in a picture,
## so the row only says which body it is (as a negative clip) and which frame it was hit in.
func _add_fallen(count: int) -> int:
	for slot in Fallen.MOST:
		if not _fallen.is_awake(slot):
			continue
		var o := count * STRIDE
		for k in STRIDE:
			_buffer[o + k] = 0.0
		_buffer[o] = 1.0
		_buffer[o + 5] = 1.0
		_buffer[o + 10] = 1.0
		_buffer[o + 12] = _fallen.gone[slot]
		_buffer[o + 13] = _fallen.cuts[slot]
		_buffer[o + 17] = _fallen.frames[slot]
		_buffer[o + 18] = -1.0 - slot
		_buffer[o + 19] = _fallen.seeds[slot]
		count += 1
	return count


func _stand_on_slope(o: int, stand: Transform3D) -> void:
	for row in 3:
		_buffer[o + row * 4] = stand.basis.x[row]
		_buffer[o + row * 4 + 1] = stand.basis.y[row]
		_buffer[o + row * 4 + 2] = stand.basis.z[row]
		_buffer[o + row * 4 + 3] = stand.origin[row]
