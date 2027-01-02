class_name HeroLook
extends RefCounted
## Skin, eyes, hat and backpack for a sculpted hero. Every number here differs per hero.

const SKIN := preload("res://shaders/hero_skin.gdshader")
const EYE := preload("res://shaders/hero_eye.gdshader")
const OUTLINE := preload("res://shaders/hero_outline.gdshader")
const DYED := preload("res://shaders/dyed.gdshader")
## Eyes are not drawn further away than this. The painted ones in the sculpt take over.
const EYES_TO := 9.0
## Middle and half size of the left eye, from the Head bone. The right one is its mirror.
const EYE_AT := Vector3(0.0370, 0.0686, 0.1369)
const EYE_SIZE := Vector3(0.0174, 0.0109, 0.0136)
## Models of their own: file ending, node name, bone. Bought clothes replace them, except the hair. A top replaces the chest and the skirt.
const OWN: Array[Array] = [["head", "OwnHead", "Head"], ["hair", "OwnHair", "Head"], ["back", "OwnBack", "UpperChest"], ["chest", "OwnChest", "UpperChest"], ["waist", "OwnWaist", "Hips"], ["skirt", "OwnSkirt", "Hips"]]
## Heroes whose own hat belongs to the work clothes, and is dyed with them.
const HAT_DYED: Array[String] = ["dot", "aleika"]

## melanin and blood set the skin. lips: how thick the upper and lower one are. lid: how far the eyelid hangs at rest.
## eye: wider and taller than EYE_SIZE. tilt: degrees the outer corner sits higher. Both as in tools/sculpt/heroes.py.
## lid, eye and tilt are not used for heroes built in Blender, whose eyelids are part of the face: see HeroFit.
const LOOKS := {
	"chad": {"melanin": 0.20, "iris": "3f74a0", "inner": "9cc3dd", "lips": Vector2(0.075, 0.12), "width": 0.56, "lid": 0.0, "lashes": 0.1},
	"dot": {"melanin": 0.27, "iris": "5a3a20", "inner": "8a5a2c", "lips": Vector2(0.12, 0.17), "width": 0.50, "lid": 0.10, "lashes": 0.8, "eye": Vector2(1.16, 1.24), "tilt": 3.0},
	"mark": {"melanin": 0.30, "iris": "3a2416", "inner": "5e3c20", "lips": Vector2(0.09, 0.14), "width": 0.54, "lid": 0.36, "lashes": 0.35, "eye": Vector2(1.0, 0.90), "tilt": -4.0},
	"roxy": {"melanin": 0.58, "iris": "3a2114", "inner": "5c3820", "lips": Vector2(0.15, 0.20), "width": 0.56, "lid": 0.12, "lashes": 0.8, "eye": Vector2(1.14, 1.0), "tilt": 8.0, "iris_size": 0.88},
	"aleika": {"melanin": 0.16, "iris": "4c5a30", "inner": "8c6a34", "lips": Vector2(0.11, 0.16), "width": 0.50, "lid": 0.16, "lashes": 0.8, "eye": Vector2(1.18, 1.12), "tilt": 5.0},
	"red": {"melanin": 0.18, "iris": "2e1c12", "inner": "4a2e1a", "lips": Vector2(0.085, 0.13), "width": 0.54, "lid": 0.24, "lashes": 0.15, "eye": Vector2(1.02, 0.84), "tilt": 3.0},
}

var skin := ShaderMaterial.new()
var eye := ShaderMaterial.new()
var outline := ShaderMaterial.new()
var fit: HeroFit
## Carried models that are dyed: the part of the body they go with ("main" or "hair"), and its place in _shades.
## Those built in Blender say so themselves, point by point, and have "" here.
var _dyed: Dictionary[MeshInstance3D, Array] = {}
## The body of a hero whose mouth is a real one, with the faces "calm" and "shout" in it. Null when the mouth is drawn.
var faces: MeshInstance3D
var _shades: Array


## `path` is where the hero's files are, without the ending: res://assets/models/chad
func _init(skeleton: Skeleton3D, path: String) -> void:
	var look: Dictionary = LOOKS.get(path.get_file(), LOOKS["chad"])
	fit = HeroFit.of(path)
	skin.shader = SKIN
	eye.shader = EYE
	outline.shader = OUTLINE
	skin.set_shader_parameter("surface_map", load(path + "_surface.png"))
	skin.set_shader_parameter("dye_map", load(path + "_dye.png"))
	_shades = [fit.dye_shades.x, fit.dye_shades.y, fit.dye_shades.z] if fit else Db.table("dye_shades")[path.get_file()]
	skin.set_shader_parameter("dye_shades", Vector3(_shades[0], _shades[1], _shades[2]))
	skin.set_shader_parameter("lips", look["lips"])
	skin.set_shader_parameter("mouth_width", look["width"])
	eye.set_shader_parameter("iris", Color(look["iris"] as String))
	eye.set_shader_parameter("inner_iris", Color(look["inner"] as String))
	eye.set_shader_parameter("white", Color("e4ddd2"))
	eye.set_shader_parameter("lid", 0.0 if fit else look["lid"])
	eye.set_shader_parameter("lashes", look["lashes"])
	eye.set_shader_parameter("iris_size", look.get("iris_size", 0.66))
	tint(look["melanin"], 0.6)
	for body: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if body.skin == null:
			continue  # Not part of the body: the trail of the melee weapon
		var old := body.mesh.surface_get_material(0) as BaseMaterial3D
		if old == null:
			continue
		skin.set_shader_parameter("colour_map", old.albedo_texture)
		skin.set_shader_parameter("normal_map", old.normal_texture)
		if body.find_blend_shape_by_name("shout") >= 0:
			faces = body
		body.material_override = skin
		body.material_overlay = outline
	var eyes := MeshInstance3D.new()
	var shape: Vector2 = look.get("eye", Vector2.ONE)
	if fit:
		eyes.mesh = _eyes(fit.eye_at, fit.eye_size, EYE_SIZE.y, 0.0)
	else:
		eyes.mesh = _eyes(EYE_AT, EYE_SIZE * Vector3(shape.x, shape.y, 1.0), EYE_SIZE.y * shape.y, deg_to_rad(look.get("tilt", 0.0)))
	eyes.material_override = eye
	eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eyes.visibility_range_end = EYES_TO
	_hold(skeleton, "Head").add_child(eyes)
	for part in OWN:
		var file := "%s_%s.glb" % [path, part[0]]
		if ResourceLoader.exists(file):
			var model: Node3D = load(file).instantiate()
			var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
			mesh.owner = null
			if mesh.skin:  # with bones of its own, which swing
				var bones := mesh.get_parent() as Skeleton3D
				bones.owner = null
				bones.reparent(_hold(skeleton, part[2]), false)
				Swinging.attach(bones, skeleton, fit.collide if fit else [])
			else:
				mesh.reparent(_hold(skeleton, part[2]), false)
			mesh.name = part[1]
			mesh.material_overlay = outline
			if (mesh.mesh as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2:
				_dyed[mesh] = ["", 0]
			elif part[0] == "head" and path.get_file() in HAT_DYED:
				_dyed[mesh] = ["main", 0]
			elif part[0] == "hair":
				_dyed[mesh] = ["hair", 2]
			model.free()


## Skin colour, for the body and the eyelids together.
func tint(melanin: float, blood: float) -> void:
	for paint: ShaderMaterial in [skin, eye]:
		paint.set_shader_parameter("melanin", melanin)
		paint.set_shader_parameter("blood", blood)


## Colours for the work clothes ("main" and "second") and the "hair". What is left out stays as painted.
func dye(colours: Dictionary) -> void:
	for part: String in ["main", "second", "hair"]:
		skin.set_shader_parameter("dye_" + part, Color(colours[part] as String) if colours.has(part) else Color(0, 0, 0, 0))
	for part in _dyed:
		var name: String = _dyed[part][0]
		var slots := name.is_empty()
		part.material_override = null
		if colours.has(name) or (slots and ["main", "second", "hair"].any(func(slot: String) -> bool: return colours.has(slot))):
			var old := part.mesh.surface_get_material(0) as BaseMaterial3D
			var paint := ShaderMaterial.new()
			paint.shader = DYED
			paint.set_shader_parameter("colour_map", old.albedo_texture)
			paint.set_shader_parameter("normal_map", old.normal_texture)
			for slot: String in ["main", "second", "hair"]:
				var from := slot if slots else name
				paint.set_shader_parameter("dye_" + slot, Color(colours[from] as String) if colours.has(from) else Color(0, 0, 0, 0))
			paint.set_shader_parameter("dye_shades", Vector3(_shades[0], _shades[1], _shades[2]) if slots else Vector3.ONE * float(_shades[_dyed[part][1]]))
			paint.set_shader_parameter("by_slot", slots)
			part.material_override = paint


func _hold(skeleton: Skeleton3D, bone: String) -> BoneAttachment3D:
	var hold := BoneAttachment3D.new()
	hold.bone_name = bone
	skeleton.add_child(hold)
	return hold


## The front halves of two eyeballs in one mesh.
## `unit` is how far from its middle the drawn eye reaches 1: see hero_eye.gdshader.
func _eyes(middle: Vector3, size: Vector3, unit: float, tilt: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		var place := Transform3D(Basis(Vector3.BACK, side * tilt), middle * Vector3(side, 1, 1))
		for ring in 6:
			for step in 16:
				var corners: Array[Vector3] = []
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var from_front := (ring + corner.x) / 6.0 * PI * 0.5
					var around := (step + corner.y) / 16.0 * TAU
					corners.append(Vector3(sin(from_front) * cos(around), sin(from_front) * sin(around), cos(from_front)))
				for index: int in [0, 2, 1, 0, 3, 2]:
					var at := corners[index]
					tool.set_normal(place.basis * (at / size).normalized())
					tool.set_uv(Vector2(at.x * size.x, at.y * size.y) / unit)
					tool.add_vertex(place * (at * size))
	return tool.commit()
