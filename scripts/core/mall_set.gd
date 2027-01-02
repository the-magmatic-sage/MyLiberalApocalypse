class_name MallSet
extends Node3D
## The mall behind the clothes menu: a tiled hall, three shop fronts, a stopped escalator and a sign that
## names the store. One mesh and one line of text, only shown there.

const BACK := -7.6
const WALL := Color("7d6f92")
const TRIM := Color("ffc81f")
const GLASS := Color("ffd9a0")
const DARK := Color("2b2136")

var _sign := Label3D.new()
var _tool := SurfaceTool.new()


func _ready() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-11, 10):
		for z in range(-9, 6):
			_box(Vector3(x + 0.5, 0.0, z + 0.5), Vector3(0.97, 0.03, 0.97), Color("e9dcc0") if (x + z) % 2 == 0 else Color("9c7fb5"), 0.25)
	_box(Vector3(0, 0, -2), Vector3(23, 0.01, 16), DARK)
	_box(Vector3(-1, 3.4, BACK - 1.0), Vector3(23, 7, 0.4), WALL)
	for shop in 3:
		_front(Vector3(-7.4 + shop * 6.3, 0, BACK), [Color("e0301e"), Color("2f9fd0"), Color("3fbf5a")][shop])
	# The gallery above, with a rail
	_box(Vector3(-1, 3.75, BACK + 0.5), Vector3(23, 0.28, 2.6), Color("cfc3dd"))
	_box(Vector3(-1, 3.75, BACK + 1.82), Vector3(23, 0.1, 0.06), TRIM, 0.3, true)
	_box(Vector3(-1, 4.75, BACK + 1.7), Vector3(23, 0.08, 0.1), Color("dfe3ea"), 0.2)
	for post in 24:
		_box(Vector3(-12 + post, 4.3, BACK + 1.7), Vector3(0.05, 0.9, 0.05), Color("dfe3ea"), 0.2)
	for side: float in [-4.25, 2.05]:
		_plant(Vector3(side, 0, BACK + 2.1))
	_escalator(Vector3(-5.2, 0, -4.2))
	_bench(Vector3(1.5, 0, -2.9))
	var hall := MeshInstance3D.new()
	hall.mesh = _tool.commit()
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/wear.gdshader")
	hall.material_override = look
	hall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hall)
	_sign.font = Look.LOUD
	_sign.font_size = 120
	_sign.pixel_size = 0.0055
	_sign.outline_size = 26
	_sign.outline_modulate = Color("8c1a10")
	_sign.modulate = Color("fff3c4")
	_sign.position = Vector3(-0.95, 3.02, BACK + 1.95)
	add_child(_sign)


func name_store(title: String) -> void:
	_sign.text = title


func _front(at: Vector3, colour: Color) -> void:
	_box(at + Vector3(0, 1.45, -0.5), Vector3(5.2, 2.7, 0.1), GLASS, 0.5, true)
	for side: float in [-2.85, 2.85]:
		_box(at + Vector3(side, 1.8, 0), Vector3(0.5, 3.6, 0.9), Color("efe6d4"), 0.5)
		_box(at + Vector3(side, 0.15, 0.05), Vector3(0.62, 0.3, 1.0), DARK)
	_box(at + Vector3(0, 3.1, 0.1), Vector3(5.3, 0.85, 0.5), DARK, 0.4)
	for bar: float in [-1.3, 1.3]:
		_box(at + Vector3(bar, 1.45, -0.4), Vector3(0.09, 2.7, 0.09), DARK)
	# A striped awning that leans out
	for stripe in 10:
		_box(at + Vector3(-2.34 + stripe * 0.52, 2.48, 0.55), Vector3(0.52, 0.06, 1.1), colour if stripe % 2 == 0 else Color("f6ecd2"), 0.9, false, Basis(Vector3.RIGHT, 0.5))
	# Dummies in the window
	for dummy: float in [-1.95, 0.0, 1.95]:
		_box(at + Vector3(dummy, 0.28, -0.1), Vector3(0.8, 0.5, 0.5), Color("efe6d4"))
		_box(at + Vector3(dummy, 1.05, -0.1), Vector3(0.42, 0.75, 0.24), colour.lightened(0.15))
		_box(at + Vector3(dummy, 1.6, -0.1), Vector3(0.2, 0.26, 0.2), Color("f3e9da"), 0.3)


func _plant(at: Vector3) -> void:
	_box(at + Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.7), Color("b4552d"))
	_box(at + Vector3(0, 0.9, 0), Vector3(0.1, 0.8, 0.1), Color("6b4a2b"))
	for leaf in 9:
		var turn := Basis(Vector3.UP, TAU * leaf / 9.0) * Basis(Vector3.RIGHT, 0.5 + 0.35 * (leaf % 3))
		_box(at + Vector3(0, 1.25, 0) + turn * Vector3(0, 0.1, 0.42), Vector3(0.16, 0.03, 0.85), Color("3f9a4c") if leaf % 2 else Color("57b85c"), 0.7, false, turn)


func _escalator(at: Vector3) -> void:
	for step in 12:
		_box(at + Vector3(-step * 0.3, 0.15 + step * 0.3, 0), Vector3(0.32, 0.3, 1.1), Color("5d6270") if step % 2 else Color("737988"), 0.35)
	for side: float in [-0.64, 0.64]:
		var slope := Basis(Vector3.BACK, -PI * 0.25)
		_box(at + Vector3(-1.65, 2.3, side), Vector3(5.2, 0.9, 0.06), Color("a9c6d8"), 0.15, false, slope)
		_box(at + Vector3(-1.33, 2.63, side), Vector3(5.3, 0.1, 0.14), DARK, 0.6, false, slope)


func _bench(at: Vector3) -> void:
	_box(at + Vector3(0, 0.45, 0), Vector3(1.7, 0.1, 0.5), Color("b87636"))
	for side: float in [-0.65, 0.65]:
		_box(at + Vector3(side, 0.2, 0), Vector3(0.1, 0.4, 0.45), DARK, 0.4)


func _box(at: Vector3, size: Vector3, colour: Color, rough := 0.85, glows := false, turn := Basis.IDENTITY) -> void:
	var box := BoxMesh.new()
	box.size = size
	var arrays := box.get_mesh_arrays()
	_tool.set_uv(Vector2(rough, 0))
	_tool.set_color(Color(colour, 0.0 if glows else 1.0))
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		_tool.set_normal(turn * arrays[Mesh.ARRAY_NORMAL][index])
		_tool.add_vertex(at + turn * arrays[Mesh.ARRAY_VERTEX][index])
