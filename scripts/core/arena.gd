class_name Arena
extends Node3D
## The flat test ground and its walls. Real maps will replace it.


func _init(half: float) -> void:
	_add_block(Vector3(half * 2 + 4, 1, half * 2 + 4), Vector3(0, -0.5, 0), Color(0.33, 0.36, 0.44))
	for side: float in [-1.0, 1.0]:
		_add_block(Vector3(half * 2 + 4, 2, 1), Vector3(0, 1, side * (half + 1.5)), Color(0.55, 0.5, 0.62))
		_add_block(Vector3(1, 2, half * 2 + 4), Vector3(side * (half + 1.5), 1, 0), Color(0.55, 0.5, 0.62))


func _add_block(size: Vector3, at: Vector3, colour: Color) -> void:
	var body := StaticBody3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = paint(colour)
	var view := MeshInstance3D.new()
	view.mesh = box
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(view)
	body.add_child(collider)
	body.position = at
	add_child(body)


static func paint(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	if colour.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


## A flat marker on the ground, 1 m in radius.
static func disc(colour: Color) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 0.02
	mesh.material = paint(colour)
	return mesh
