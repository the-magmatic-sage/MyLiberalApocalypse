class_name Dresser
extends Node
## Puts an outfit on one figure, sculpted or made of boxes. Add it to the figure, then call dress().

const CLOTHES: Array[PackedScene] = [preload("res://assets/clothes/clothes.glb"), preload("res://assets/clothes/lockers.glb")]
## The ones that hang loose and trail the run.
const LOOSE: Array[String] = ["cape", "nightcap", "black_belt", "caution_tape"]
## Which bone each kind of item hangs on, and the middle the items were sculpted around, from that bone.
const BONES := {"head": "Head", "face": "Head", "back": "UpperChest", "waist": "Hips"}
const HEAD_MIDDLE := Vector3(0, 0.076, 0.038)
## Hats and glasses were sculpted on a bigger head than the heroes have now.
const HEAD_SIZE := 0.88
## The depth of Chad's chest, front to back. Others are scaled from it.
const CHEST_DEPTH := 0.345
## Half the width and depth that belts were sculpted with, and the room between them and the body.
const BELT := Vector2(0.264, 0.236)
const BELT_ROOM := 0.03
## Box figures have big square heads: where each kind of item goes, and its size.
const ON_BOXES := {
	"head": [Vector3(0, 1.64, 0), Vector3(2.75, 2.3, 2.4)],
	"face": [Vector3(0, 1.64, 0.0), Vector3(1.9, 1.9, 1.95)],
	"back": [Vector3(0, 1.14, -0.04), Vector3(1.2, 1.15, 1.2)],
	"waist": [Vector3(0, 0.72, 0), Vector3(1.55, 1.2, 1.5)],
}
const BOX_LOOSE := 0.03
## Loose parts trail the run by this much per metre per second, up to a limit.
const TRAIL := 0.07
const MOST_TRAIL := 0.34

static var _models: Dictionary[String, Mesh] = {}

var _made: Array[Node] = []
var _swaying: Array[MeshInstance3D] = []
var _own_mesh: Mesh
var _pull := Vector3.ZERO
var _belt_at := 0.0


## `outfit` is slot to piece, as in Wardrobe.outfit().
func dress(outfit: Dictionary) -> void:
	var figure := get_parent() as Figure
	if not figure.is_node_ready():
		await figure.ready
	for old in _made:
		old.queue_free()
	_made.clear()
	_swaying.clear()
	var skeletons := figure.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		_dress_boxes(figure, outfit)
	else:
		_dress_body(skeletons[0], outfit)
	if outfit.has("aura"):
		_keep(figure, Aura.new(Wardrobe.row(outfit["aura"])["aura"]))


func _process(delta: float) -> void:
	if _swaying.is_empty():
		return
	var figure := get_parent() as Figure
	var flat := figure._local(figure.velocity)
	var goal := Vector3(-flat.x, absf(flat.y) * 0.35, -flat.y) * TRAIL
	_pull = _pull.lerp(goal.limit_length(MOST_TRAIL), minf(1.0, delta * 6.0))
	for item in _swaying:
		(item.material_override as ShaderMaterial).set_shader_parameter("pull", _pull)


func _dress_body(skeleton: Skeleton3D, outfit: Dictionary) -> void:
	var body: MeshInstance3D
	for found: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if found.skin and found.mesh and not found.name.begins_with("Own") and not found.has_meta("garment"):
			body = found
			break
	if _own_mesh == null:
		_own_mesh = body.mesh
	body.mesh = _own_mesh
	# Measured on the body at rest, so it works for every hero.
	var sizes := _sizes(skeleton)
	var middle := skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin + HEAD_MIDDLE
	var fit := (get_parent() as HeroBody).look.fit if get_parent() is HeroBody else null
	if fit:
		middle.y += fit.head_lift()
	for slot: String in ["head", "back", "waist"]:
		for own in skeleton.find_children("Own" + slot.capitalize(), "", true, false):
			(own as Node3D).visible = not (outfit.has(slot) or (slot == "waist" and outfit.has("legs")))
	for name: String in ["OwnChest", "OwnSkirt"]:
		for own in skeleton.find_children(name, "", true, false):
			(own as Node3D).visible = not outfit.has("top")
	for loose in get_parent().find_children("*", "HeroCloth", true, false):
		(loose as HeroCloth).visible = not outfit.has("top")
		(loose as HeroCloth).padding = Tailor.LOOSE if outfit.has("legs") else 0.0
	_dye(outfit)
	for slot: String in outfit:
		var row := Wardrobe.row(outfit[slot])
		if row.has("cloth"):
			var garment := MeshInstance3D.new()
			garment.set_meta("garment", slot)
			garment.mesh = Tailor.cut(body, skeleton, slot)
			garment.skin = body.skin
			garment.material_override = Tailor.paint(row)
			_keep(body.get_parent(), garment)
			garment.skeleton = garment.get_path_to(skeleton)
		elif row.has("model"):
			var holder := BoneAttachment3D.new()
			holder.bone_name = BONES[slot]
			_keep(skeleton, holder)
			var item := _item(row["model"])
			var bone := skeleton.get_bone_global_rest(skeleton.find_bone(BONES[slot]))
			var size: Vector3 = sizes.get(slot, Vector3.ONE * HEAD_SIZE)
			item.transform = bone.affine_inverse() * Transform3D(Basis.from_scale(size), middle if BONES[slot] == "Head" else bone.origin)
			if slot == "waist":
				item.position.z += _belt_at
			holder.add_child(item)
	var covered := ["top", "legs"].filter(func(slot: String) -> bool: return outfit.has(slot))
	body.mesh = Tailor.under(body, skeleton, covered, outfit.has("head"), middle)


## Work clothes and hair in the colours from the hero's locker.
func _dye(outfit: Dictionary) -> void:
	var colours := {}
	for slot in Wardrobe.LOCKER_SLOTS:
		if outfit.has(slot):
			colours.merge(Wardrobe.row(outfit[slot]))
	(get_parent() as HeroBody).look.dye(colours)
	for loose in get_parent().find_children("*", "HeroCloth", true, false):
		(loose as HeroCloth).dye(colours)


## The size of back and waist items, measured on the body at rest. Belts also move to the middle of the waist.
func _sizes(skeleton: Skeleton3D) -> Dictionary[String, Vector3]:
	var chest := _slice(skeleton, "UpperChest")
	var waist := _slice(skeleton, "Hips")
	_belt_at = waist.get_center().z
	var around := (Vector2(waist.size.x, waist.size.z) * 0.5 + Vector2.ONE * BELT_ROOM) / BELT
	return {
		"back": Vector3.ONE * clampf(chest.size.z / CHEST_DEPTH, 0.7, 1.25),
		"waist": Vector3(around.x, (around.x + around.y) * 0.5, around.y).clampf(0.55, 1.25),
	}


## A band of the body around a bone: as wide as it is, and as deep as its middle.
func _slice(skeleton: Skeleton3D, bone: String) -> AABB:
	var height := skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin.y
	var low := Vector3.ONE * INF
	var high := -low
	for point: Vector3 in _own_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(point.y - height) > 0.07 or absf(point.x) > 0.35:
			continue
		low.x = minf(low.x, point.x)
		high.x = maxf(high.x, point.x)
		if absf(point.x) < 0.1:
			low.z = minf(low.z, point.z)
			high.z = maxf(high.z, point.z)
	return AABB(Vector3(low.x, height, low.z), Vector3(high.x - low.x, 0, high.z - low.z))


func _dress_boxes(figure: Figure, outfit: Dictionary) -> void:
	var box := (figure as BoxBody)._box
	var head := box.get_node("Head") as MeshInstance3D
	var shapes := Shapes.hero_meshes((figure as BoxBody).id, outfit.has("head"), outfit.has("back"))
	box.mesh = shapes[0]
	head.mesh = shapes[1]
	for arm: MeshInstance3D in (figure as BoxBody)._arms.values():
		arm.material_override = Tailor.paint(Wardrobe.row(outfit["top"])) if outfit.has("top") else null
	for slot: String in outfit:
		var row := Wardrobe.row(outfit[slot])
		if row.has("cloth"):
			var garment := MeshInstance3D.new()
			garment.mesh = _box_cloth(slot, float(box.get_meta("width")))
			garment.material_override = Tailor.paint(row)
			_keep(box, garment)
		elif row.has("model"):
			var item := _item(row["model"])
			item.position = ON_BOXES[slot][0]
			item.scale = ON_BOXES[slot][1]
			if BONES[slot] == "Head":
				item.position -= head.position
				_keep(head, item)
			else:
				_keep(box, item)


## Boxes around the box body, mapped as if they were Chad's.
static func _box_cloth(slot: String, width: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boxes: Array = [[Vector3(width, 0.72, 0.5), Vector3(0, 1.0, 0)]]
	if slot == "legs":
		boxes = [[Vector3(0.28, 0.56, 0.3), Vector3(-0.2, 0.36, 0)], [Vector3(0.28, 0.56, 0.3), Vector3(0.2, 0.36, 0)]]
	for part: Array in boxes:
		var shape := BoxMesh.new()
		shape.size = part[0] + Vector3.ONE * BOX_LOOSE
		var arrays := shape.get_mesh_arrays()
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			var at: Vector3 = arrays[Mesh.ARRAY_VERTEX][index]
			if slot == "legs":
				tool.set_uv(Vector2(0.13 + at.x * signf(part[1].x) * 0.7, at.y * 1.4 - 0.4))
				tool.set_uv2(Vector2(at.z * 0.6, 2))
			else:
				tool.set_uv(Vector2(at.x * 0.66, at.y * 0.72 - 0.13))
				tool.set_uv2(Vector2(at.z * 0.66, 0))
			tool.set_normal(arrays[Mesh.ARRAY_NORMAL][index])
			tool.add_vertex(at + part[1])
	tool.index()
	return tool.commit()


func _item(model: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh_of(model)
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/wear.gdshader")
	item.material_override = look
	if model in LOOSE:
		_swaying.append(item)
	return item


static func mesh_of(model: String) -> Mesh:
	if _models.is_empty():
		for file in CLOTHES:
			var all := file.instantiate()
			for part: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
				_models[String(part.name)] = part.mesh
			all.free()
	return _models[model]


func _keep(parent: Node, item: Node) -> void:
	parent.add_child(item)
	_made.append(item)
