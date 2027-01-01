class_name Aura
extends MeshInstance3D
## Light that rises around a hero, and a glow on the floor. One mesh, one draw call.

const SIDES := 48
const WIDE := 0.72
const TALL := 1.5
const GLOW := 1.5

static var _shape: ArrayMesh


func _init(colours: Array) -> void:
	if _shape == null:
		_shape = _build()
	mesh = _shape
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var light := ShaderMaterial.new()
	light.shader = preload("res://shaders/aura.gdshader")
	light.set_shader_parameter("inner", Color(colours[0] as String))
	light.set_shader_parameter("outer", Color(colours[1] as String))
	material_override = light


static func _build() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SIDES:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var share := float(i + corner.x) / SIDES
			var out := Vector3(sin(share * TAU), 0, cos(share * TAU))
			# The wall widens upwards, so it opens towards the camera above.
			tool.set_uv(Vector2(share, corner.y))
			tool.add_vertex(out * (WIDE + 0.25 * corner.y) + Vector3.UP * (0.04 + TALL * corner.y))
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var share := float(i + corner.x) / SIDES
			tool.set_uv(Vector2(share, -1.0 - corner.y))
			tool.add_vertex(Vector3(sin(share * TAU), 0, cos(share * TAU)) * GLOW * corner.y + Vector3.UP * 0.05)
	return tool.commit()
