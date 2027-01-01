class_name Props
extends RefCounted
## The small things that stand around a place. Every prop shares one material, and props near each other
## become one mesh, so a whole suburb of them costs a handful of draw calls.
## The models come from tools/props/make_props.py.

const TILE := 30.0
## What stops feet: half its width and depth in metres, and its height. Everything else is walked over.
const SOLID := {
	"barricade": Vector3(1.1, 0.3, 1.2), "rails": Vector3(1.1, 0.2, 1.15), "sheet_fence": Vector3(1.1, 0.2, 1.25),
	"skip": Vector3(1.5, 0.8, 1.3), "pole": Vector3(0.2, 0.2, 6.5), "logs": Vector3(0.75, 0.4, 0.7),
	"blocks": Vector3(0.6, 0.2, 0.7), "oil_drum": Vector3(0.4, 0.4, 1.1), "keg": Vector3(0.36, 0.36, 1.0),
	"spool": Vector3(0.6, 0.6, 0.76), "tv": Vector3(0.52, 0.35, 1.07), "power_box": Vector3(0.65, 0.4, 1.5),
	"jersey": Vector3(1.15, 0.36, 1.0), "water_barrier": Vector3(0.8, 0.36, 1.05), "hydrant": Vector3(0.3, 0.3, 1.0),
	"litter_bin": Vector3(0.37, 0.37, 1.27), "crossing_sign": Vector3(0.15, 0.15, 2.4),
}
## Soft shadow under things that are walked over: radius and height.
const LOOSE := {
	"gas_bottle": Vector2(0.27, 1.1), "bin_bag": Vector2(0.38, 0.6), "traffic_drum": Vector2(0.3, 1.0), "cone": Vector2(0.15, 0.7),
	"carton": Vector2(0.4, 0.45), "computer": Vector2(0.45, 0.75), "bucket": Vector2(0.23, 0.4), "first_aid": Vector2(0.28, 0.45),
	"rubble": Vector2(0.8, 0.3),
}

static var _meshes: Dictionary[String, Mesh] = {}
static var _paint: ShaderMaterial

var _tiles: Dictionary[Vector2i, SurfaceTool] = {}


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var scene: Node = (load("res://assets/models/props.glb") as PackedScene).instantiate()
		for one: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(one.name)] = one.mesh
		scene.free()
	return _meshes.get(id)


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://shaders/props.gdshader")
		_paint.set_shader_parameter("paint", load("res://assets/models/props_colour.png"))
		_paint.set_shader_parameter("bumps", load("res://assets/models/props_bumps.png"))
	return _paint


## The ground a solid prop covers, along the map's axes.
static func area(id: String, at: Vector2, turn: float) -> Rect2:
	var size: Vector3 = SOLID[id]
	var c := absf(cos(turn))
	var s := absf(sin(turn))
	var half := Vector2(size.x * c + size.y * s, size.x * s + size.y * c)
	return Rect2(at - half, half * 2.0)


func add(id: String, at: Vector3, turn := 0.0) -> void:
	var tile := Vector2i((Vector2(at.x, at.z) / TILE).floor())
	if not _tiles.has(tile):
		_tiles[tile] = SurfaceTool.new()
	_tiles[tile].append_from(mesh(id), 0, Transform3D(Basis(Vector3.UP, turn), at))


## One view per tile, so what is off the screen is not drawn.
func finish() -> Array[MeshInstance3D]:
	var views: Array[MeshInstance3D] = []
	for solid: SurfaceTool in _tiles.values():
		solid.set_material(paint())
		var view := MeshInstance3D.new()
		view.mesh = solid.commit()
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		views.append(view)
	return views
