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


static func mesh() -> Mesh:
	var figure: ArrayMesh = load(MODELS + "crowd.res")
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/swarm.gdshader")
	material.set_shader_parameter("positions", load(MODELS + "crowd_positions.res"))
	material.set_shader_parameter("normals", load(MODELS + "crowd_normals.res"))
	material.set_shader_parameter("colour_map", load(MODELS + "crowd_colour.png"))
	material.set_shader_parameter("slogans", load(MODELS + "slogans.png"))
	material.set_shader_parameter("clips", PackedVector2Array(CLIPS))
	material.set_shader_parameter("body_frames", BODY_FRAMES)
	material.set_shader_parameter("shirts", PackedColorArray(SHIRTS))
	material.set_shader_parameter("trousers", PackedColorArray(TROUSERS))
	material.set_shader_parameter("hairs", PackedColorArray(HAIRS))
	figure.surface_set_material(0, material)
	return figure
