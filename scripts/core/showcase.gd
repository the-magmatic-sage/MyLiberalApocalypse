class_name Showcase
## The world's light, and the live picture behind the title and hero select: the hero up close, a standing mob behind.

## Where the camera stands, and the spot it looks at.
const FROM := Vector3(0, 1.75, 4.6)
const AT := Vector3(0, 1.15, 0)
## The hero stands to the right of the title, and to the left of the employee file.
const TITLE_SIDE := -1.95
const FILE_SIDE := 1.15
const DUSK := Color(0.55, 0.2, 0.13)
const MOB := 70
const SHOPPERS := 16
const MALL_AIR := Color(0.34, 0.2, 0.42)


static func prepare(world: Environment) -> WorldEnvironment:
	world.background_mode = Environment.BG_COLOR
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(0.7, 0.75, 1.0)
	world.ambient_light_energy = 0.55
	world.fog_mode = Environment.FOG_MODE_DEPTH
	world.fog_light_color = DUSK
	world.fog_depth_begin = 7.0
	world.fog_depth_end = 19.0
	var holder := WorldEnvironment.new()
	holder.environment = world
	return holder


static func light(sun: DirectionalLight3D, world: Environment, sunlight: Color, sky: Color) -> void:
	sun.light_color = sunlight
	world.background_color = sky
	world.fog_enabled = false


static func fill(swarm: Swarm, sun: DirectionalLight3D, world: Environment) -> void:
	# Without speed they stand still, face the camera and breathe.
	swarm.cause = {"speed": 0.0, "separation": 0.8}
	for i in MOB:
		swarm.spawn("follower", Vector2(randf_range(-9, 9), -2.6 - 11.0 * pow(randf(), 1.3)))
	light(sun, world, Color(1.0, 0.72, 0.45), DUSK)
	world.fog_light_color = DUSK
	world.fog_enabled = true


static func place(camera: Camera3D, player: Player, side: float) -> void:
	# Every frame, because the first physics tick still turns the player to the mouse.
	player.rotation.y = signf(side) * 0.2
	camera.position = FROM + Vector3(side, 0, 0)
	camera.look_at(AT + Vector3(side, 0, 0))


## Side on, so the whole gun shows. The hero's right, where the gun is, faces the camera.
static func bench(camera: Camera3D, player: Player, turned: float) -> void:
	player.rotation.y = PI * 0.5 - 0.42 + turned
	camera.position = Vector3(0.62, 1.5, 3.2)
	camera.look_at(Vector3(0.62, 1.02, 0))


## The hero stands left of the shelves, among shoppers who stopped moving years ago.
static func fill_mall(swarm: Swarm, sun: DirectionalLight3D, world: Environment) -> void:
	swarm.cause = {"speed": 0.0, "separation": 0.8}
	for i in SHOPPERS:
		swarm.spawn("follower", Vector2(randf_range(-7.5, 5.5), randf_range(-6.8, -3.0)))
	light(sun, world, Color(1.0, 0.93, 0.86), MALL_AIR)
	world.fog_enabled = true
	world.fog_light_color = MALL_AIR


static func mall(camera: Camera3D, player: Player, turned: float) -> void:
	player.rotation.y = 0.15 + turned
	camera.position = Vector3(0.75, 1.55, 4.3)
	camera.look_at(Vector3(0.75, 1.08, 0))


static func pose(player: Player) -> void:
	# The player is switched off on menus, but the figure keeps breathing.
	for figure in player.find_children("*", "Figure", true, false):
		figure.process_mode = Node.PROCESS_MODE_ALWAYS
