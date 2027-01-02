extends SceneTree
## Saves a front view of every hero for tools/sculpt/check_shape.py, 400 pixels to the metre:
## godot --path . --resolution 800x920 -s res://tools/rigs/shape_room.gd -- FOLDER

const MODELS: Array[String] = ["res://assets/models/chad.glb", "res://assets/models/dot.glb", "res://assets/models/mark.glb",
	"res://assets/models/roxy.glb", "res://assets/models/aleika.glb", "res://assets/models/red.glb",
	"res://tools/rigs/citizen_man.glb", "res://tools/rigs/citizen_woman.glb"]


func _initialize() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.MAGENTA
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	root.add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 920.0 / 400.0
	camera.position = Vector3(0, 1.05, 3)
	root.add_child(camera)
	for path in MODELS:
		var figure: Node3D = load(path).instantiate()
		root.add_child(figure)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join(path.get_file().trim_suffix(".glb") + ".png"))
		figure.queue_free()
	quit()
