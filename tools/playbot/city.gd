extends Node3D
## Saves pictures of the city kit to /tmp/city_*.png: every piece by name, and three sample places from the game's camera.
## Run it with xvfb-run. Name the pictures you want, or get them all: buildings towers pieces texas newyork newyork2 roofs skyline
const SHOTS := ["buildings", "towers", "pieces", "texas", "newyork", "newyork2", "roofs", "skyline"]

signal _next

var _hero: HeroBody
var _air := Atmosphere.new(true)
var _camera := Camera3D.new()
var _place := Node3D.new()


func _ready() -> void:
	var wanted := OS.get_cmdline_user_args()
	if not _air.is_inside_tree():
		add_child(_air)
		add_child(_camera)
		add_child(_place)
	for shot: String in SHOTS:
		if not wanted.is_empty() and not shot in wanted:
			continue
		for old in _place.get_children():
			old.free()
		_hero = null
		_air.world.background_color = Color("7a5444")
		_air.world.background_energy_multiplier = 0.35
		RenderingServer.global_shader_parameter_set("hero_at", Vector2(0, 900))
		call(shot)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if not OS.has_feature("web"):
			get_viewport().get_texture().get_image().save_png("/tmp/city_%s.png" % shot)
		print("%s: %d draw calls, %d triangles" % [shot, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if OS.has_feature("web"):
			await _next
	if OS.has_feature("web"):
		_ready.call_deferred()
	else:
		get_tree().quit()


## In a browser the pictures wait for a key or a click, and the arrow keys walk the camera about.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed):
		_next.emit()


func _process(delta: float) -> void:
	var way := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") * delta * 9.0
	_camera.position += Vector3(way.x, 0, way.y)
	if _hero and way != Vector2.ZERO:
		_hero.position += Vector3(way.x, 0, way.y)
		RenderingServer.global_shader_parameter_set("hero_at", Vector2(_hero.position.x, _hero.position.z))


func _name_it(text: String, at: Vector3, size: float) -> void:
	var label := Label3D.new()
	label.text = text.replace("_", " ")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 64
	label.outline_size = 20
	label.pixel_size = size / 64.0
	label.position = at
	_place.add_child(label)


func _show(city: City, terrain: Terrain) -> void:
	for lamp: Array in city.lamps:
		terrain.light(lamp[0], lamp[1], lamp[2])
	terrain.seal()
	terrain.finish()
	_place.add_child(terrain)
	for view in city.finish():
		_place.add_child(view)


func _stands(city: City, terrain: Terrain, kind: String, at: Vector2, degrees := 0.0, look := "brick", floors := 0, words := "") -> void:
	city.add(kind, at, degrees, look, floors, words)
	var size: Vector3 = City.BUILDINGS.get(kind, City.PIECES.get(kind))
	if kind == "rubble_heap":
		terrain.shade_round(at, 1.4, 1.0)
	elif size.y > 0.0:
		terrain.shade_box(City.area(kind, at, degrees).grow(-0.1), minf(size.y, 6.0) if City.BUILDINGS.has(kind) else size.y * 0.6)


func _sheet(rows: Array, gap: float, looks: Array, height: float, back: float, tag: float) -> void:
	var terrain := Terrain.new(60)
	terrain.flat(Rect2(-60, -60, 120, 120), 0.0, Terrain.Kind.SLABS, Color("9c9384"))
	var city := City.new()
	var z := 0.0
	var n := 0
	for row: Array in rows:
		var wide := -gap
		var deep := 0.0
		for kind: String in row:
			var size: Vector3 = City.BUILDINGS.get(kind, City.PIECES.get(kind))
			wide += size.x + gap
			deep = maxf(deep, size.z)
		var x := -wide * 0.5
		for kind: String in row:
			var size: Vector3 = City.BUILDINGS.get(kind, City.PIECES.get(kind))
			_stands(city, terrain, kind, Vector2(x + size.x * 0.5, z), 0, looks[n % looks.size()])
			_name_it(kind, Vector3(x + size.x * 0.5, 0.2, z + size.z * 0.5 + tag), tag)
			x += size.x + gap
			n += 1
		z += back
	_show(city, terrain)
	var middle := Vector3(0, 0, (z - back) * 0.5)
	_camera.fov = 40
	_camera.position = middle + Vector3(0, height, height * 1.1)
	_camera.look_at(middle + Vector3(0, height * 0.03, 0))


func buildings() -> void:
	_sheet([["corner", "walkup", "shed"], ["shop", "ruin", "diner", "gas_station"]], 2.5, ["brick", "ochre", "teal", "plum", "brick", "teal", "cream"], 40, 20, 1.3)


func towers() -> void:
	_sheet([["flats", "tower", "office"]], 6, ["cream", "stone", "teal"], 62, 0, 2.2)
	_camera.position = Vector3(0, 50, 125)
	_camera.look_at(Vector3(0, 36, 0))


func pieces() -> void:
	_sheet([["water_tower", "billboard", "bus_stop", "subway", "awning_stall"], ["street_lamp", "traffic_light", "tree_box", "food_cart", "bench", "news_box", "bollard"],
		["water_tank", "stair_hut", "air_unit", "skylight", "vent", "aerial"], ["rubble_heap", "broken_wall", "slabs", "brick_spill", "fallen_sign"]], 2.6, ["teal", "ochre", "brick", "plum"], 25, 7.6, 0.6)
	_camera.position.z += 2.5
	_camera.position.y += 3.0


func _from_game(at: Vector2) -> void:
	var hero := HeroBody.new()
	hero.model = "res://assets/models/chad.glb"
	hero.position = Vector3(at.x, 0, at.y)
	_place.add_child(hero)
	_hero = hero
	RenderingServer.global_shader_parameter_set("hero_at", at)
	_camera.fov = 45
	_camera.position = Vector3(at.x, 17, at.y + 10.5)
	_camera.look_at(Vector3(at.x, 0.5, at.y))


## A road from west to east with pavements, and a crossing at x = 0.
func _streets(terrain: Terrain, ground: Color, kind: Terrain.Kind) -> void:
	terrain.flat(Rect2(-60, -60, 120, 120), 0.0, kind, ground)
	terrain.flat(Rect2(-60, -8, 120, 16), 0.02, Terrain.Kind.SLABS, Color("b5ab98"))
	terrain.flat(Rect2(-8, -60, 16, 120), 0.025, Terrain.Kind.SLABS, Color("b5ab98"))
	terrain.flat(Rect2(-60, -5, 120, 10), 0.03, Terrain.Kind.ASPHALT, Color("3f4049"))
	terrain.flat(Rect2(-5, -60, 10, 120), 0.035, Terrain.Kind.ASPHALT, Color("3f4049"))
	for i in 14:
		for side: float in [-1.0, 1.0]:
			terrain.flat(Rect2(side * (7.0 + i * 4.0) - 0.9, -0.1, 1.8, 0.2), 0.05, Terrain.Kind.ROAD_PAINT, Color("d9c98a"))
	for i in 7:
		for side: float in [-1.0, 1.0]:
			terrain.flat(Rect2(-4.5 + i * 1.35, side * 6.6 - 1.1, 0.7, 2.2), 0.05, Terrain.Kind.ROAD_PAINT, Color("e6dfca"))
			terrain.flat(Rect2(side * 6.6 - 1.1, -4.5 + i * 1.35, 2.2, 0.7), 0.05, Terrain.Kind.ROAD_PAINT, Color("e6dfca"))


func texas() -> void:
	var terrain := Terrain.new(60)
	var city := City.new()
	_streets(terrain, Color("b0754a"), Terrain.Kind.DIRT)
	var row := [["shop", -12.5, -13.5, 0, "ochre"], ["shop", -21, -13.5, 0, "brick"], ["ruin", -30, -13.5, 0, "cream"], ["diner", 16, -13, 0, "teal"],
		["gas_station", -17, 15, 0, "cream"], ["water_tower", 11.5, -21, 0, "teal"], ["billboard", 20, 12.5, 0, "ochre"],
		["street_lamp", -7, -7, 0, "brick"], ["street_lamp", 14, -6.2, 0, "brick"], ["bench", -12, -6.5, 0, "teal"], ["news_box", -16.5, -7.6, 0, "ochre"], ["fallen_sign", 8, 9.5, 30, "plum"],
		["slabs", -9.5, 2, 20, "brick"], ["brick_spill", -25.5, -7.5, 0, "cream"]]
	for p: Array in row:
		_stands(city, terrain, p[0], Vector2(p[1], p[2]), p[3], p[4])
	var props := Props.new()
	props.add("pickup", Vector3(-15, 0, -3.4), PI / 2, Color("c9b48a"))
	props.add("hydrant", Vector3(-9.3, 0, -6.1))
	for view in props.finish():
		_place.add_child(view)
	_show(city, terrain)
	_from_game(Vector2(-6, -3))


func _brooklyn() -> void:
	var terrain := Terrain.new(60)
	var city := City.new()
	_streets(terrain, Color("8f887c"), Terrain.Kind.SLABS)
	for p: Array in [["corner", -14.2, -14.2, 0, "brick"], ["walkup", -24.5, -14.2, 0, "ochre"], ["walkup", -32.7, -14.2, 0, "plum"], ["walkup", 12.2, -14.2, 0, "plum", 5], ["walkup", 20.4, -14.2, 0, "cream"], ["walkup", 28.6, -14.2, 0, "ochre", 5],
		["shop", -13, 13.2, 180, "teal"], ["shop", -21.2, 13.2, 180, "ochre"], ["shop", 13, 13.2, 180, "brick"], ["office", -18, -36, 0, "teal"], ["flats", 17, -36, 0, "cream"],
		["subway", 20, -6.6, 90, "teal"], ["food_cart", -10.4, -6.6, 0, "ochre"], ["news_box", -13.6, -7.0, 0, "teal"], ["news_box", -14.4, -7.0, 0, "ochre"], ["traffic_light", -5.7, -5.7, 0, "brick"],
		["street_lamp", 10.5, -6.0, 0, "brick"], ["tree_box", 14.2, -6.8, 0, "brick"], ["bus_stop", -19.5, -6.6, 0, "teal"], ["awning_stall", 9.0, 6.7, 0, "plum"], ["bollard", 6, -5.8, 0, "brick"], ["bollard", 7.4, -5.8, 0, "brick"],
		["rubble_heap", 6.8, 1.5, 15, "brick"], ["broken_wall", -11.5, 3.3, 10, "brick"], ["brick_spill", -3.5, -3.0, 0, "brick"], ["slabs", 2.5, 3.2, 0, "brick"]]:
		_stands(city, terrain, p[0], Vector2(p[1], p[2]), p[3], p[4], p[5] if p.size() > 5 else 0)
	var props := Props.new()
	props.add("taxi", Vector3(13.5, 0, -2.8), PI / 2)
	props.add("city_bus", Vector3(-15, 0, -3.2), PI / 2)
	for view in props.finish():
		_place.add_child(view)
	_show(city, terrain)


func newyork() -> void:
	_brooklyn()
	_from_game(Vector2(-7, -2.5))


func newyork2() -> void:
	_brooklyn()
	_from_game(Vector2(13, -5))


func roofs() -> void:
	var terrain := Terrain.new(60)
	terrain.flat(Rect2(-80, -80, 160, 160), -9.0, Terrain.Kind.SLABS, Color("3f8f92"))
	var city := City.new()
	city.add("rooftop", Vector2(0, 0), 0, "stone")
	city.add("rooftop", Vector2(32, -6), 0, "brick")
	for p: Array in [["water_tank", 8.5, -6.5, "ochre"], ["air_unit", -8, -7.5, "brick"], ["air_unit", -5.6, -7.5, "brick"], ["stair_hut", 1, -7, "teal"], ["skylight", -7, 1, "brick"], ["vent", 7.5, 2, "brick"], ["aerial", -10.5, -3, "brick"], ["tree_box", 10.3, 4.5, "brick"]]:
		_stands(city, terrain, p[0], Vector2(p[1], p[2]), 0, p[3])
	_show(city, terrain)
	_from_game(Vector2(0, -1))


func skyline() -> void:
	_brooklyn()
	var city := City.new()
	for p: Array in [["tower", -44, -64, "ochre", 16], ["tower", -14, -74, "stone", 23], ["tower", 16, -66, "teal", 14], ["tower", 42, -76, "plum", 19], ["office", 56, -50, "cream", 9]]:
		city.add(p[0], Vector2(p[1], p[2]), 0, p[3], p[4])
	for view in city.finish():
		_place.add_child(view)
	_camera.fov = 50
	_camera.position = Vector3(3, 7, 24)
	_camera.look_at(Vector3(-1, 11, -20))
