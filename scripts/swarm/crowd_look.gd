class_name CrowdLook
## The crowd's mesh, moves and colours. Made by tools/sculpt/, drawn by shaders/swarm.gdshader.

enum Clip { IDLE, WALK, RUN, ATTACK }

const MODELS := "res://assets/models/"
## First frame and frame count, in the order of Clip. Printed by make_crowd.py.
const CLIPS: Array[Vector2] = [Vector2(0, 12), Vector2(12, 24), Vector2(36, 20), Vector2(56, 20)]
## Both pictures hold all the men's frames, then the same frames for women.
const BODY_FRAMES := 76
## Orange, gold and red stay out: they mean Chad, loot and danger.
const SHIRTS: Array[Color] = [
	Color("2fa79d"), Color("8a4f9e"), Color("4f78b0"), Color("e6dcc0"),
	Color("7fa05f"), Color("c9779f"), Color("5c6672"), Color("b9a3d6")]
const TROUSERS: Array[Color] = [Color("3c5480"), Color("8d7a58"), Color("3d3f49"), Color("6a4a70")]
const HAIRS: Array[Color] = [
	Color("8a4630"), Color("6c48b0"), Color("e06fae"), Color("332c2e"), Color("3fb3a8"), Color("b08a5a")]
## Clip turns per metre, in the order of Clip, so feet match the ground. Walking on purpose
## shuffles faster than it travels: BAN RUNNING should look like a power walk.
const TURNS_PER_METRE: Array[float] = [0.0, 0.95, 0.42, 0.0]
const IDLE_TURNS := 0.4
const ATTACK_TURNS := 1.1
const RUN_SPEED := 2.3
const REACH := 1.6
## People who are not infected yet: human skin, natural hair, pale clean clothes, no signs.
const CITIZEN_SKINS: Array[Color] = [Color("e3ad8c"), Color("c98f69"), Color("9a6545"), Color("6b4430")]
const CITIZEN_HAIRS: Array[Color] = [
	Color("2b1d16"), Color("5a3a24"), Color("8f6a3c"), Color("1c1a1c"), Color("7c3f22"), Color("9b9690")]
const CITIZEN_SHIRTS: Array[Color] = [
	Color("f7f3e6"), Color("a9d4f2"), Color("ffffff"), Color("f4cfd6"),
	Color("cfe8d8"), Color("dfe6ee"), Color("8fc1ea"), Color("f1e7cf")]
const CITIZEN_TROUSERS: Array[Color] = [Color("5f86b8"), Color("d9cfb8"), Color("8a93a3"), Color("b9a68a")]


## The same bodies as the crowd, healthy. Their clips are stand, walk, panic run and cower.
static func citizen_mesh() -> Mesh:
	var figure: ArrayMesh = mesh().duplicate()
	var material: ShaderMaterial = figure.surface_get_material(0).duplicate()
	_set_frames(material, "citizen_frames.res")
	material.set_shader_parameter("colour_map", load(MODELS + "citizen_colour.png"))
	material.set_shader_parameter("skins", PackedColorArray(CITIZEN_SKINS))
	material.set_shader_parameter("hairs", PackedColorArray(CITIZEN_HAIRS))
	material.set_shader_parameter("shirts", PackedColorArray(CITIZEN_SHIRTS))
	material.set_shader_parameter("trousers", PackedColorArray(CITIZEN_TROUSERS))
	material.set_shader_parameter("sign_share", 0.0)
	material.set_shader_parameter("eye_glow", Color.BLACK)
	figure.surface_set_material(0, material)
	return figure


static func mesh() -> Mesh:
	var figure: ArrayMesh = load(MODELS + "crowd.res")
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/swarm.gdshader")
	_set_frames(material, "crowd_frames.res")
	material.set_shader_parameter("colour_map", load(MODELS + "crowd_colour.png"))
	material.set_shader_parameter("slogans", load(MODELS + "slogans.png"))
	material.set_shader_parameter("clips", PackedVector2Array(CLIPS))
	material.set_shader_parameter("skins", PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]))
	material.set_shader_parameter("body_frames", BODY_FRAMES)
	material.set_shader_parameter("shirts", PackedColorArray(SHIRTS))
	material.set_shader_parameter("trousers", PackedColorArray(TROUSERS))
	material.set_shader_parameter("hairs", PackedColorArray(HAIRS))
	figure.surface_set_material(0, material)
	return figure


static func _set_frames(material: ShaderMaterial, file: String) -> void:
	var pictures := CrowdFrames.textures(MODELS + file)
	material.set_shader_parameter("positions", pictures[0])
	material.set_shader_parameter("normals", pictures[1])


## Picks the move from speed and distance to the hero. The gaps between limits stop flickering.
static func next_clip(now: int, pace: float, distance: float) -> int:
	if distance < REACH or (now == Clip.ATTACK and distance < REACH + 0.5):
		return Clip.ATTACK
	if pace > RUN_SPEED or (now == Clip.RUN and pace > RUN_SPEED - 0.4):
		return Clip.RUN
	return Clip.WALK if pace > 0.25 else Clip.IDLE


## How many times a second the clip plays.
static func turns(clip: int, pace: float) -> float:
	match clip:
		Clip.ATTACK:
			return ATTACK_TURNS
		Clip.IDLE:
			return IDLE_TURNS
	return pace * TURNS_PER_METRE[clip]


## Screen-right is clockwise from above, which is a positive angle in (x, z).
static func turn_right(facing: Vector2, wanted: Vector2, most: float) -> Vector2:
	var turn := facing.angle_to(wanted)
	if turn < -0.05:
		turn += TAU
	return facing.rotated(clampf(turn, 0.0, most)) * wanted.length()
