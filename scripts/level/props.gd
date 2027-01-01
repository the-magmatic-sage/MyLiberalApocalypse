class_name Props
extends RefCounted
## The things that stand around a place, from buckets to buses. Props share one material and vehicles another,
## and what stands close together becomes one mesh, so a whole suburb of them costs a handful of draw calls.
## The models come from tools/props/make_props.py and make_vehicles.py.

const TILE := 30.0
const SHEETS := ["props", "vehicles"]
## What stops feet: half its width and depth in metres, and its height. Everything else is walked over.
const SOLID := {
	"barricade": Vector3(1.1, 0.3, 1.2), "rails": Vector3(1.1, 0.2, 1.15), "sheet_fence": Vector3(1.1, 0.2, 1.25),
	"skip": Vector3(1.5, 0.8, 1.3), "pole": Vector3(0.2, 0.2, 6.5), "logs": Vector3(0.75, 0.4, 0.7),
	"blocks": Vector3(0.6, 0.2, 0.7), "oil_drum": Vector3(0.4, 0.4, 1.1), "keg": Vector3(0.36, 0.36, 1.0),
	"spool": Vector3(0.6, 0.6, 0.76), "tv": Vector3(0.52, 0.35, 1.07), "power_box": Vector3(0.65, 0.4, 1.5),
	"jersey": Vector3(1.15, 0.36, 1.0), "water_barrier": Vector3(0.8, 0.36, 1.05), "hydrant": Vector3(0.3, 0.3, 1.0),
	"litter_bin": Vector3(0.37, 0.37, 1.27), "crossing_sign": Vector3(0.15, 0.15, 2.4),
	"sedan": Vector3(1.0, 2.3, 1.4), "hatchback": Vector3(0.95, 1.9, 1.6), "suv": Vector3(1.05, 2.4, 1.8), "minivan": Vector3(1.05, 2.4, 1.9),
	"pickup": Vector3(1.05, 2.6, 1.8), "wreck": Vector3(1.0, 2.35, 1.35), "police": Vector3(1.0, 2.35, 1.5), "taxi": Vector3(1.0, 2.3, 1.5),
	"ambulance": Vector3(1.15, 2.7, 2.6), "mail_van": Vector3(1.05, 2.7, 2.2), "garbage_truck": Vector3(1.3, 3.8, 2.9), "tow_truck": Vector3(1.3, 3.75, 2.5),
	"fire_truck": Vector3(1.3, 3.75, 2.6), "school_bus": Vector3(1.25, 4.2, 2.8), "city_bus": Vector3(1.3, 4.5, 2.9), "mixer": Vector3(1.3, 3.75, 3.0),
	"dump_truck": Vector3(1.3, 3.7, 2.6), "excavator": Vector3(1.3, 2.4, 2.6), "forklift": Vector3(0.7, 1.75, 2.2),
	"motorbike": Vector3(0.4, 1.1, 1.0), "bicycle": Vector3(0.3, 0.9, 0.9), "wheelbarrow": Vector3(0.36, 0.9, 0.75), "raised_bed": Vector3(1.07, 0.55, 0.45),
}
## Taller than a person and closed all round, so it stops shots as well as feet.
const WALLS := ["ambulance", "mail_van", "garbage_truck", "fire_truck", "school_bus", "city_bus"]
## Vehicles whose body is painted in the game, and their usual colour.
const PAINTED := {
	"sedan": Color("3d8f92"), "hatchback": Color("7a4a78"), "suv": Color("e4dcc4"), "minivan": Color("5f8a8c"), "pickup": Color("c9b48a"),
	"motorbike": Color("7a4a78"), "bicycle": Color("3d8f92"), "scooter": Color("3d8f92"), "hoverboard": Color("e4dcc4"),
}
## Soft shadow under things that are walked over: radius and height.
const LOOSE := {
	"gas_bottle": Vector2(0.27, 1.1), "bin_bag": Vector2(0.38, 0.6), "traffic_drum": Vector2(0.3, 1.0), "cone": Vector2(0.15, 0.7),
	"carton": Vector2(0.4, 0.45), "computer": Vector2(0.45, 0.75), "bucket": Vector2(0.23, 0.4), "first_aid": Vector2(0.28, 0.45),
	"rubble": Vector2(0.8, 0.3), "scooter": Vector2(0.35, 0.6), "hoverboard": Vector2(0.3, 0.2),
	"hose": Vector2(0.4, 0.1), "watering_can": Vector2(0.18, 0.4), "spade": Vector2(0.12, 0.9), "garden_fork": Vector2(0.12, 0.9), "rake": Vector2(0.15, 0.1),
	"flower_pot": Vector2(0.2, 0.35), "gnome": Vector2(0.15, 0.7),
}

static var _meshes: Dictionary[String, Mesh] = {}
static var _sheet_of: Dictionary[String, String] = {}
static var _paints: Dictionary[String, ShaderMaterial] = {}
static var _painted: Dictionary[String, Mesh] = {}

var _tiles: Dictionary[Array, SurfaceTool] = {}


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		for sheet: String in SHEETS:
			var scene: Node = (load("res://assets/models/%s.glb" % sheet) as PackedScene).instantiate()
			for one: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				_meshes[String(one.name)] = one.mesh
				_sheet_of[String(one.name)] = sheet
			scene.free()
	return _meshes.get(id)


static func paint(sheet := "props") -> ShaderMaterial:
	if not _paints.has(sheet):
		var made := ShaderMaterial.new()
		made.shader = load("res://shaders/props.gdshader")
		made.set_shader_parameter("paint", load("res://assets/models/%s_colour.png" % sheet))
		made.set_shader_parameter("bumps", load("res://assets/models/%s_bumps.png" % sheet))
		_paints[sheet] = made
	return _paints[sheet]


## A vehicle with its body in this colour. The model marks what takes paint in the alpha of its vertex colours.
static func painted(id: String, colour: Color) -> Mesh:
	var key := id + colour.to_html()
	if not _painted.has(key):
		var shape := mesh(id).surface_get_arrays(0)
		var colours: PackedColorArray = shape[Mesh.ARRAY_COLOR]
		var coat := colour
		for i in colours.size():
			colours[i] = coat if colours[i].a > 0.5 else Color.WHITE
		shape[Mesh.ARRAY_COLOR] = colours
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shape)
		_painted[key] = made
	return _painted[key]


## The ground a solid prop covers, along the map's axes.
static func area(id: String, at: Vector2, turn: float) -> Rect2:
	var size: Vector3 = SOLID[id]
	var c := absf(cos(turn))
	var s := absf(sin(turn))
	var half := Vector2(size.x * c + size.y * s, size.x * s + size.y * c)
	return Rect2(at - half, half * 2.0)


## Vehicles can be given another colour than their usual one.
func add(id: String, at: Vector3, turn := 0.0, colour := Color.TRANSPARENT) -> void:
	var shape := mesh(id)
	if PAINTED.has(id):
		shape = painted(id, colour if colour.a > 0.0 else PAINTED[id])
	var tile := [_sheet_of[id], Vector2i((Vector2(at.x, at.z) / TILE).floor())]
	if not _tiles.has(tile):
		_tiles[tile] = SurfaceTool.new()
	_tiles[tile].append_from(shape, 0, Transform3D(Basis(Vector3.UP, turn), at))


## One view per tile and sheet, so what is off the screen is not drawn.
func finish() -> Array[MeshInstance3D]:
	var views: Array[MeshInstance3D] = []
	for tile: Array in _tiles:
		_tiles[tile].set_material(paint(tile[0]))
		var view := MeshInstance3D.new()
		view.mesh = _tiles[tile].commit()
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		views.append(view)
	return views
