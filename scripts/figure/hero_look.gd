class_name HeroLook
extends RefCounted
## Skin and eyes for a sculpted hero. Every number here can differ per hero.

const SKIN := preload("res://shaders/hero_skin.gdshader")
const EYE := preload("res://shaders/hero_eye.gdshader")
## Eyes are not drawn further away than this. The painted ones in the sculpt take over.
const EYES_TO := 9.0
## Middle and half size of the left eye in the sculpt. The right one is its mirror.
const EYE_AT := Vector3(0.042, 1.708, 0.149)
const EYE_SIZE := Vector3(0.0196, 0.0122, 0.0154)

var skin := ShaderMaterial.new()
var eye := ShaderMaterial.new()


## `surface` is the third picture from tools/sculpt/make_chad.py.
func _init(skeleton: Skeleton3D, surface: Texture2D) -> void:
	skin.shader = SKIN
	eye.shader = EYE
	skin.set_shader_parameter("surface_map", surface)
	eye.set_shader_parameter("iris", Color("4f7a66"))
	eye.set_shader_parameter("inner_iris", Color("a8844a"))
	eye.set_shader_parameter("white", Color("e4ddd2"))
	for body: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if body.skin == null:
			continue  # Not part of the body: the trail of the melee weapon
		var old := body.mesh.surface_get_material(0) as BaseMaterial3D
		if old == null:
			continue
		skin.set_shader_parameter("colour_map", old.albedo_texture)
		skin.set_shader_parameter("normal_map", old.normal_texture)
		body.material_override = skin
	var head := BoneAttachment3D.new()
	head.bone_name = "Head"
	skeleton.add_child(head)
	var eyes := MeshInstance3D.new()
	eyes.mesh = _eyes(skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin)
	eyes.material_override = eye
	eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eyes.visibility_range_end = EYES_TO
	head.add_child(eyes)


## The front halves of two eyeballs in one mesh.
func _eyes(head: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		var middle := EYE_AT * Vector3(side, 1, 1) - head
		for ring in 6:
			for step in 16:
				var corners: Array[Vector3] = []
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var from_front := (ring + corner.x) / 6.0 * PI * 0.5
					var around := (step + corner.y) / 16.0 * TAU
					corners.append(Vector3(sin(from_front) * cos(around), sin(from_front) * sin(around), cos(from_front)))
				for index: int in [0, 2, 1, 0, 3, 2]:
					var at := corners[index]
					tool.set_normal((at / EYE_SIZE).normalized())
					tool.set_uv(Vector2(at.x * EYE_SIZE.x, at.y * EYE_SIZE.y) / EYE_SIZE.y)
					tool.add_vertex(middle + at * EYE_SIZE)
	return tool.commit()
