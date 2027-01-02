class_name GunModel
extends Node3D
## One gun as it looks: the model, its moving parts by name, what is bolted on, and the paint.
## GunRig makes it move. Right is -x, forward is +z.

const PARTS := preload("res://assets/weapons/parts.glb")
const PAINT := preload("res://shaders/gun.gdshader")
const NAIL_GUN := preload("res://assets/models/nail_gun.glb")
## Right palm, from the Weapon bone. Every pack gun hangs from here by its pistol grip.
const PALM := Vector3(0.0, -0.095, -0.1)
## Long guns sit further out and closer, with the stock beside the ribs.
const LONG := Vector3(-0.14, 0.05, -0.02)
## The nail gun's own left hand place.
const NAIL_LEFT := Vector3(0.01, -0.09, 0.17)
const POUCH := Vector3(0.24, -0.34, -0.2)
## Furthest in front of the right palm that the left hand can hold on.
const REACH := 0.4

var id: String
var look: Dictionary
var move := ""
## Muzzle, after any silencer, and the laser's lens.
var tip := Vector3.ZERO
var laser_at := Vector3.ZERO
var silenced := false
var braked := false
var has_laser := false

var _model: Node3D
var _parts: Dictionary[String, Node3D] = {}
var _home: Dictionary[String, Transform3D] = {}
var _marks: Dictionary[String, Vector3] = {}
var _material := ShaderMaterial.new()
var _loose: Node3D
var _base := Vector3.ZERO


func _init(gun: String, parts := Armoury.parts(gun), paint := Armoury.paint(gun)) -> void:
	id = gun
	look = Armoury.look(gun)
	move = look.get("move", "")
	if move == "":
		_model = NAIL_GUN.instantiate()
		for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
			tip.z = maxf(tip.z, part.get_aabb().end.z)
		_marks["left"] = NAIL_LEFT
	else:
		_model = (load("res://assets/weapons/%s.glb" % look["model"]) as PackedScene).instantiate()
		_base = PALM + (Vector3.ZERO if gun == "pistol" else LONG)
		_read_model()
		_fit(parts)
		repaint(paint)
	add_child(_model)
	_model.position = _base


func _read_model() -> void:
	_material.shader = PAINT
	for node: Node3D in _model.find_children("*", "Node3D", true, false):
		if node is MeshInstance3D:
			(node as MeshInstance3D).material_override = _material
			_parts[node.name] = node
			_home[node.name] = node.transform
		elif node.name.begins_with("at_"):
			_marks[node.name.trim_prefix("at_")] = node.position
	_marks["left"].z = minf(_marks["left"].z, REACH)
	_marks["pouch"] = POUCH - _base
	_marks["out"] = _marks["mag"] + Vector3(0.05, -0.13, -0.05)
	tip = _marks["muzzle"] + _base
	if move in ["shells", "cylinder", "break"]:
		_loose = _take("grenade" if move == "cylinder" else "shell")
		_loose.visible = false


func _take(part: String) -> MeshInstance3D:
	var all := PARTS.instantiate()
	var found := all.find_child(part, true, false) as MeshInstance3D
	found.get_parent().remove_child(found)
	all.free()
	found.owner = null
	found.transform = Transform3D.IDENTITY
	found.material_override = _material
	_model.add_child(found)
	return found


func _fit(parts: Array[String]) -> void:
	for part in parts:
		var slot: String = Db.row("attachments", part)["slot"]
		if slot == "magazine":
			var size := 1.35 if part == "big_mag" else 0.85
			if _parts.has("mag"):
				_home["mag"] = _home["mag"].scaled_local(Vector3(1.0 if move == "mag" else size, size, 1.0))
				_parts["mag"].transform = _home["mag"]
			continue
		var node := _take(part)
		node.position = _marks[slot]
		if id == "pistol":
			node.scale = Vector3.ONE * 0.85
		if slot == "muzzle":
			tip.z += node.get_aabb().end.z * node.scale.z
			silenced = part == "silencer"
			braked = part == "brake"
		elif part == "laser":
			has_laser = true
			laser_at = _base + node.position + Vector3(0, -0.012, node.get_aabb().end.z)


func repaint(paint: Array) -> void:
	if paint.size() == 2:
		_material.set_shader_parameter("main_paint", paint[0])
		_material.set_shader_parameter("second_paint", paint[1])


## The muzzle in world space.
func muzzle() -> Vector3:
	return global_transform * tip
