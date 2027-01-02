class_name Atmosphere
extends Node3D
## Sun, sky light, film colours, bloom and mist. `pretty` is off on machines that cannot keep up.

const SUNSET := Color("ffbd82")
const SKY_LIGHT := Color("8f9fd0")
## Below this many frames a second for a while, the costly effects switch off by themselves.
const TOO_SLOW := 42.0
const PATIENCE := 5.0

## When that is not enough, the 3D picture is drawn smaller and stretched, step by step. Menus and text stay sharp.
const SHARPNESS: Array[float] = [1.0, 0.8, 0.65]
## A smaller picture that does not bring at least this much speed is undone: then drawing was not the problem.
const WORTH_IT := 1.08

static var pretty := true
## Which step of SHARPNESS is in use. Kept between missions.
static var step := 0
static var _gave_up := false

var sun := DirectionalLight3D.new()
var world := Environment.new()

var _outdoors := false
var _slow_for := 0.0
var _fps_before := 0.0


func _init(outdoors: bool) -> void:
	_outdoors = outdoors


func _ready() -> void:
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
	_sharpen(step)


func daylight() -> void:
	# Low sun from the west at dusk, but never so low that the south sides go dark.
	sun.rotation_degrees = Vector3(-42, -60, 0) if _outdoors else Vector3(-55, 35, 0)
	world.fog_enabled = false
	sun.light_color = SUNSET if _outdoors else Color(1.0, 0.95, 0.88)
	sun.light_energy = 1.55 if _outdoors else 1.0
	world.ambient_light_energy = 0.62 if _outdoors else 0.55
	world.tonemap_exposure = 1.0
	world.tonemap_white = 6.0
	world.background_color = Color("b0754a") if _outdoors else Color(0.16, 0.14, 0.26)


## The studio light of the menus: the hero lit from the front, and everything behind sinking into `air`.
func studio(sunlight: Color, air: Color) -> void:
	sun.rotation_degrees = Vector3(-20, 26, 0)  # To one side, so that faces have a shaded cheek; low, so that brows and hats leave the face lit.
	sun.light_color = sunlight
	sun.light_energy = 2.0
	world.ambient_light_energy = 0.75
	world.background_color = air
	world.fog_mode = Environment.FOG_MODE_DEPTH
	world.fog_light_color = air
	world.fog_depth_begin = 5.5
	world.fog_depth_end = 19.0
	world.fog_enabled = true


func ending() -> void:
	sun.light_color = Color(1.0, 0.72, 0.42)
	world.background_color = Color(0.98, 0.62, 0.4)


func set_pretty(on: bool) -> void:
	pretty = on
	_slow_for = 0.0
	world.glow_enabled = on
	RenderingServer.global_shader_parameter_set("mist", 1.0 if on and _outdoors else 0.0)


## By hand, with G: everything back on at full sharpness, or the effects off.
func toggle() -> void:
	_gave_up = false
	_fps_before = 0.0
	_sharpen(0)
	set_pretty(not pretty)


## For the speed readout: what was switched off to keep up.
func describe() -> String:
	return "" if pretty else "   effects off, sharpness %d%% (G)" % roundi(SHARPNESS[step] * 100.0)


## Call with the measured speed. Returns true when it has just changed how much is drawn.
func watch(fps: float, seconds: float) -> bool:
	if fps <= 0.0 or _gave_up:
		return false
	if fps >= TOO_SLOW:
		_slow_for = 0.0
		_fps_before = 0.0
		return false
	_slow_for += seconds
	if _slow_for < PATIENCE:
		return false
	_slow_for = 0.0
	if pretty:
		set_pretty(false)
		return true
	if _fps_before > 0.0 and fps < _fps_before * WORTH_IT:
		_gave_up = true
		_sharpen(step - 1)
		return true
	if step == SHARPNESS.size() - 1:
		_gave_up = true
		return false
	_fps_before = fps
	_sharpen(step + 1)
	return true


func _sharpen(to: int) -> void:
	step = to
	get_viewport().scaling_3d_scale = SHARPNESS[step]
