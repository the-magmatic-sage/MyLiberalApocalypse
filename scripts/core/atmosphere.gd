class_name Atmosphere
extends Node3D
## Sun, sky light, film colours, bloom and mist. `pretty` is off on machines that cannot keep up.

const SUNSET := Color("ffbd82")
const SKY_LIGHT := Color("8f9fd0")
## Below this many frames a second for a while, the costly effects switch off by themselves.
const TOO_SLOW := 42.0
const PATIENCE := 5.0

static var pretty := true

var sun := DirectionalLight3D.new()
var world := Environment.new()

var _outdoors := false
var _slow_for := 0.0


func _init(outdoors: bool) -> void:
	_outdoors = outdoors


func _ready() -> void:
	# Low sun from the west at dusk, but never so low that the south sides go dark.
	sun.rotation_degrees = Vector3(-42, -60, 0) if _outdoors else Vector3(-55, 35, 0)
	add_child(sun)
	world.background_mode = Environment.BG_COLOR
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = SKY_LIGHT if _outdoors else Color(0.7, 0.75, 1.0)
	world.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	world.glow_intensity = 0.55
	world.glow_strength = 1.0
	world.glow_bloom = 0.0
	world.glow_hdr_threshold = 1.1
	world.glow_hdr_scale = 1.6
	var holder := WorldEnvironment.new()
	holder.environment = world
	add_child(holder)
	daylight()
	set_pretty(pretty)


func daylight() -> void:
	sun.light_color = SUNSET if _outdoors else Color(1.0, 0.95, 0.88)
	sun.light_energy = 1.55 if _outdoors else 1.0
	world.ambient_light_energy = 0.62 if _outdoors else 0.55
	world.tonemap_exposure = 1.0
	world.tonemap_white = 6.0
	world.background_color = Color("b0754a") if _outdoors else Color(0.16, 0.14, 0.26)


func ending() -> void:
	sun.light_color = Color(1.0, 0.72, 0.42)
	world.background_color = Color(0.98, 0.62, 0.4)


func set_pretty(on: bool) -> void:
	pretty = on
	_slow_for = 0.0
	world.glow_enabled = on
	RenderingServer.global_shader_parameter_set("mist", 1.0 if on and _outdoors else 0.0)


## Call with the measured speed. Returns true when it has just given up the costly effects.
func watch(fps: float, seconds: float) -> bool:
	_slow_for = _slow_for + seconds if pretty and fps > 0.0 and fps < TOO_SLOW else 0.0
	if _slow_for < PATIENCE:
		return false
	set_pretty(false)
	return true
