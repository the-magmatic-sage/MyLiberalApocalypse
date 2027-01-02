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
## A rocket launcher lies on the shoulder.
const SHOULDER := Vector3(-0.17, 0.25, -0.02)
## The nail gun's own left hand place.
const NAIL_LEFT := Vector3(0.01, -0.09, 0.17)
const POUCH := Vector3(0.24, -0.34, -0.2)
## Furthest in front of the right palm that the left hand can hold on.
const REACH := 0.4
## A long magazine is held higher up than its end, where the left hand still gets to.
const MAG_LOW := -0.12
## The same for a magazine that is out of the gun.
const OUT_LOW := -0.2
const OUT_BEHIND := Vector3(0.15, -0.04, 0.08)
## How much bigger the gun's own magazine gets, on both sides (only in a box at the belt) and downwards.
const MAG_SIZE := {"big_mag": 1.35, "fast_mag": 0.85}
## The moves that bring something in the left hand, if the gun does not say what.
const LOOSE := {"shells": "shell", "break": "shell", "cylinder": "grenade"}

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


func _init(gun: String, parts := Armoury.parts(gun), paint := Armoury.paint(gun), wrap := Armoury.wrap(gun)) -> void:
	id = gun
	look = Armoury.look(gun)
	silenced = look.get("quiet", false)
	move = look.get("move", "")
	if move == "":
		_model = NAIL_GUN.instantiate()
		for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
			tip.z = maxf(tip.z, part.get_aabb().end.z)
		_marks["left"] = NAIL_LEFT
	else:
		_model = (load("res://assets/weapons/%s.glb" % look["model"]) as PackedScene).instantiate()
		_base = PALM + (Vector3.ZERO if is_short() else (SHOULDER if look.has("shoulder") else LONG))
		_read_model()
		_fit(parts)
		repaint(paint, wrap)
	add_child(_model)
	_model.position = _base


## Held in front with both arms out: pistols, and whatever is thrown.
func is_short() -> bool:
	return look["class"] == "pistol" or look.has("thrown")


func part(which: String) -> MeshInstance3D:
	return _parts.get(which)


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
	_marks["mag_end"] = _marks["mag"]
	_marks["mag"].y = maxf(_marks["mag"].y, MAG_LOW)
	_marks["pouch"] = POUCH - _base
	if not _marks.has("out"):
		_marks["out"] = _marks["mag"] + Vector3(0.05, -0.13, -0.05)
		if not is_short():
			_marks["out"].y = maxf(_marks["out"].y, OUT_LOW)
			if _marks["mag"].z < 0.0:  # Behind the grip: the hand takes it past the left side of the gun
				_marks["out"] = _marks["mag"] + OUT_BEHIND
	tip = _marks["muzzle"] + _base
	var held: String = look.get("loose", LOOSE.get(move, ""))
	if held != "":
		_loose = _take(held)
		_loose.visible = false


func _take(what: String) -> MeshInstance3D:
	var all := PARTS.instantiate()
	var found := all.find_child(what, true, false) as MeshInstance3D
	found.get_parent().remove_child(found)
	all.free()
	found.owner = null
	found.transform = Transform3D.IDENTITY
	found.material_override = _material
	_model.add_child(found)
	return found


func _fit(parts: Array[String]) -> void:
	for extra in parts:
		var slot: String = Db.row("attachments", extra)["slot"]
		if slot == "magazine":
			if extra == "drum" and _parts.has("mag") and move == "mag":
				var can := _take("drum")
				can.reparent(_parts["mag"], false)
				can.position = _home["mag"].affine_inverse() * _marks["mag_end"]
				can.scale = Vector3.ONE * (0.6 if look["class"] == "pistol" else 1.0)
			elif _parts.has("mag") and MAG_SIZE.has(extra):
				var size: float = MAG_SIZE[extra]
				_home["mag"] = _home["mag"].scaled_local(Vector3(1.0 if move == "mag" else size, size, 1.0))
				_parts["mag"].transform = _home["mag"]
			continue
		var node := _take(extra)
		node.position = _marks[slot]
		if look["class"] == "pistol":
			node.scale = Vector3.ONE * 0.85
		if extra in ["silencer", "brake"]:
			tip.z += node.get_aabb().end.z * node.scale.z
			silenced = extra == "silencer"
			braked = extra == "brake"
		elif extra == "laser":
			has_laser = true
			laser_at = _base + node.position + Vector3(0, -0.012, node.get_aabb().end.z)


func repaint(paint: Array, wrap := 0) -> void:
	_material.set_shader_parameter("wrap", wrap)
	if paint.size() == 2:
		_material.set_shader_parameter("main_paint", paint[0])
		_material.set_shader_parameter("second_paint", paint[1])


## The muzzle in world space.
func muzzle() -> Vector3:
	return global_transform * tip
