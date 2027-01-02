class_name Atmosphere
extends Node3D
## Sun, sky light, film colours, bloom and mist, and how much of it this computer gets.
## The player's settings are the most it may use. While the game runs too slowly it eases off below them.

const SKY_LIGHT := Color("8f9fd0")
## The light of each hour: sun or moon, sky light, what lies beyond the map, and the tint of mist and water.
const MOODS := {
	"dusk": {"sun": Color("ffbd82"), "energy": 1.55, "sky": SKY_LIGHT, "sky_energy": 0.62, "beyond": Color("b0754a"), "tint": Vector3.ONE,
		"studio": Color(1.0, 0.72, 0.45), "studio_air": Color(0.55, 0.2, 0.13), "morning": Color(0.98, 0.62, 0.4)},
	"night": {"sun": Color("a9cdf0"), "energy": 0.95, "sky": Color("6f9fc0"), "sky_energy": 0.72, "beyond": Color("1d3a45"), "tint": Vector3(0.3, 0.72, 1.25),
		"studio": Color(0.86, 0.93, 1.0), "studio_air": Color(0.06, 0.17, 0.22), "morning": Color("4f7f95")},
}
## Below this many frames a second for a while, the costly effects switch off by themselves.
const TOO_SLOW := 42.0
const PATIENCE := 5.0

## When that is not enough, the 3D picture is drawn smaller and stretched, step by step. Menus and text stay sharp.
const SHARPNESS: Array[float] = [1.0, 0.8, 0.65]
## A smaller picture that does not bring at least this much speed is undone: then drawing was not the problem.
const WORTH_IT := 1.08

## When drawing less did not help, the crowd is what slows it down. Then it thins out, step by step.
const THINNER: Array[float] = [1.0, 0.75, 0.55]

## Bloom, mist and reflection: what the player asked for, unless they were eased off.
static var pretty := true
## Which step of SHARPNESS and THINNER is in use. Kept between missions.
static var step := 0
static var thinned := 0
static var _gave_up := false

var sun := DirectionalLight3D.new()
var world := Environment.new()

var _outdoors := false
var mood: Dictionary = MOODS["dusk"]
var _slow_for := 0.0
var _fps_before := 0.0


func _init(outdoors: bool, hour := "dusk") -> void:
	_outdoors = outdoors
	mood = MOODS[hour]


func _ready() -> void:
	add_to_group("atmosphere")
	add_child(sun)
	world.background_mode = Environment.BG_COLOR
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = mood["sky"] if _outdoors else Color(0.7, 0.75, 1.0)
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
	RenderingServer.global_shader_parameter_set("sky_tint", mood["tint"])
	daylight()
	get_viewport().msaa_3d = Viewport.MSAA_4X if Settings.smooth else Viewport.MSAA_DISABLED
	set_pretty(pretty and Settings.effects)
	_sharpen(step)
	_thin(thinned)


func daylight() -> void:
	# Low sun from the west at dusk, but never so low that the south sides go dark.
	sun.rotation_degrees = Vector3(-42, -60, 0) if _outdoors else Vector3(-55, 35, 0)
	world.fog_enabled = false
	sun.light_color = mood["sun"] if _outdoors else Color(1.0, 0.95, 0.88)
	sun.light_energy = mood["energy"] if _outdoors else 1.0
	world.ambient_light_energy = mood["sky_energy"] if _outdoors else 0.55
	world.tonemap_exposure = 1.0
	world.tonemap_white = 6.0
	world.background_color = mood["beyond"] if _outdoors else Color(0.16, 0.14, 0.26)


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
	world.background_color = mood["morning"]
	if mood == MOODS["night"]:
		sun.light_color = mood["studio"]


func set_pretty(on: bool) -> void:
	pretty = on
	_slow_for = 0.0
	world.glow_enabled = on
	RenderingServer.global_shader_parameter_set("mist", 1.0 if on and _outdoors else 0.0)


## After the player changed a setting: everything they asked for comes back.
func use_settings() -> void:
	_gave_up = false
	_fps_before = 0.0
	get_viewport().msaa_3d = Viewport.MSAA_4X if Settings.smooth else Viewport.MSAA_DISABLED
	_sharpen(0)
	_thin(0)
	set_pretty(Settings.effects)


## By hand, with G: everything back on, or the effects off.
func toggle() -> void:
	Settings.effects = not pretty
	Settings.save()
	use_settings()


## For the speed readout: what was switched off to keep up.
func describe() -> String:
	var text := "" if pretty else "   effects off (G)"
	var sharp := SHARPNESS[step] * Settings.sharpness
	if sharp < 0.99:
		text += "   sharpness %d%%" % roundi(sharp * 100.0)
	return text + "   crowd up to %d" % CrowdSize.most()


## Call with the measured speed. Returns what it has just eased off, in words for the player, or "".
func watch(fps: float, seconds: float) -> String:
	if fps <= 0.0 or _gave_up or not Settings.ease_off:
		return ""
	if fps >= TOO_SLOW:
		_slow_for = 0.0
		_fps_before = 0.0
		return ""
	_slow_for += seconds
	if _slow_for < PATIENCE:
		return ""
	_slow_for = 0.0
	if pretty:
		set_pretty(false)
		return "EFFECTS OFF"
	if thinned == 0:
		var helped := _fps_before <= 0.0 or fps >= _fps_before * WORTH_IT
		if helped and step < SHARPNESS.size() - 1:
			_fps_before = fps
			_sharpen(step + 1)
			return "PICTURE SOFTER"
		if not helped:
			_sharpen(step - 1)
	if thinned == THINNER.size() - 1 or CrowdSize.most() == CrowdSize.LEAST:
		_gave_up = true
		return ""
	_thin(thinned + 1)
	return "SMALLER CROWD"


func _thin(to: int) -> void:
	thinned = to
	CrowdSize.eased = THINNER[to]


func _sharpen(to: int) -> void:
	step = to
	get_viewport().scaling_3d_scale = maxf(SHARPNESS[step] * Settings.sharpness, 0.45)
