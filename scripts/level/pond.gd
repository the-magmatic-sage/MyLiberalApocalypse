class_name Pond
extends Node3D
## The fountain's water. A second camera under the surface draws the scene upside down at a third of
## the screen's size, and only while the water is on screen, so the reflection costs nothing elsewhere.

const GROUND_LAYER := 2
const LEVEL := 0.16
const SHRINK := 3

var _at: Vector2
var _radius: float
var _mirror := SubViewport.new()
var _eye := Camera3D.new()
var _paint := ShaderMaterial.new()
var _seen := VisibleOnScreenNotifier3D.new()


func _init(at: Vector2, radius: float) -> void:
	_at = at
	_radius = radius


func _ready() -> void:
	_paint.shader = load("res://shaders/water.gdshader")
	_paint.set_shader_parameter("middle", _at)
	_paint.set_shader_parameter("radius", _radius)
	var disc := CylinderMesh.new()
	disc.top_radius = _radius
	disc.bottom_radius = _radius
	disc.height = 0.01
	disc.radial_segments = 40
	disc.rings = 0
	disc.cap_bottom = false
	disc.material = _paint
	var water := MeshInstance3D.new()
	water.mesh = disc
	water.layers = GROUND_LAYER
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(_at.x, LEVEL, _at.y)
	add_child(water)
	_seen.aabb = AABB(Vector3(-_radius, -0.1, -_radius), Vector3(_radius * 2, 0.2, _radius * 2))
	add_child(_seen)
	_mirror.transparent_bg = true
	_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_mirror.positional_shadow_atlas_size = 0
	add_child(_mirror)
	_eye.cull_mask = 1
	# Its own plain surroundings: the main picture adds the bloom and film colours once.
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color(0, 0, 0, 0)
	plain.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	plain.ambient_light_color = Atmosphere.SKY_LIGHT
	plain.ambient_light_energy = 0.8
	_eye.environment = plain
	_mirror.add_child(_eye)
	_paint.set_shader_parameter("mirror", _mirror.get_texture())


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var on := camera != null and _seen.is_on_screen() and Atmosphere.pretty
	_mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_paint.set_shader_parameter("mirror_on", 1.0 if on else 0.0)
	if not on:
		return
	var wanted := Vector2i(get_viewport().get_visible_rect().size) / SHRINK
	if _mirror.size != wanted:
		_mirror.size = wanted
	var from := camera.global_transform
	_eye.fov = camera.fov
	_eye.global_transform = mirrored(from, LEVEL)


## The camera's view mirrored in flat water. Its picture comes out upside down, and the shader turns it back.
static func mirrored(from: Transform3D, level: float) -> Transform3D:
	var flip := Vector3(1, -1, 1)
	var place := from.origin * flip + Vector3(0, level * 2.0, 0)
	return Transform3D(Basis(from.basis.x * flip, -from.basis.y * flip, from.basis.z * flip), place)
