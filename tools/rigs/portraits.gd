extends Node
## Photographs every hero for their badge and saves assets/ui/heroes/*.png. Run it again when a face changes:
##   godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/rigs/portraits.tscn -- dot
## Without a name after the two dashes it draws all six.

const SIZE := 256


func _ready() -> void:
	var studio := SubViewport.new()
	studio.size = Vector2i(SIZE, SIZE) * 2
	studio.transparent_bg = true
	studio.own_world_3d = true
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(studio)
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color(0, 0, 0, 0)
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("b9bfe0")
	world.ambient_light_energy = 0.7
	world.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.tonemap_white = 6.0
	var camera := Camera3D.new()
	camera.fov = 24.0
	camera.environment = world
	studio.add_child(camera)
	for light: Array in [[Vector3(-22, 32, 0), Color("ffd9ae"), 1.9], [Vector3(-10, -140, 0), Color("ff7a4a"), 1.6]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = light[0]
		lamp.light_color = light[1]
		lamp.light_energy = light[2]
		studio.add_child(lamp)
	var wanted := OS.get_cmdline_user_args()
	for id: String in Db.table("characters"):
		if not wanted.is_empty() and id not in wanted:
			continue
		var hero := HeroBody.new()
		hero.model = "res://assets/models/%s.glb" % id
		hero.rotation.y = 0.3
		studio.add_child(hero)
		for i in 40:
			await get_tree().process_frame
		var skeleton := hero.ik.skeleton
		var head := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head"))).origin
		camera.position = head + Vector3(0, 0.1, 1.55)
		camera.look_at(head + Vector3(0, 0.045, 0))
		for i in 4:
			await RenderingServer.frame_post_draw
		var picture := studio.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		picture.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		picture.save_png("res://assets/ui/heroes/%s.png" % id)
		hero.queue_free()
		await get_tree().process_frame
	get_tree().quit()
