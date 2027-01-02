class_name Campus
extends Level
## Unlearning University, Tennessee, on Saturday night: a long quad full of tents, a canteen and a lecture
## hall cut open so the camera sees in, and the library. Built from the same pieces as every other place.

const GRASS: Array[Color] = [Color("5f7d52"), Color("69885a")]
## Short cuts between the paths, and flat things on the ground, as in Level.
const WAYS := [
	[Vector2(-3, 37), Vector2(-9, 29), Vector2(-14, 23), Vector2(-19, 22)], [Vector2(3, 35), Vector2(6, 27), Vector2(12, 22.5), Vector2(19, 24)],
	[Vector2(-3, 1), Vector2(-5, -5), Vector2(-11, -8.5), Vector2(-19, -10)], [Vector2(3, 1), Vector2(5, -6), Vector2(12, -8.5), Vector2(19, -7)],
	[Vector2(-24, 30), Vector2(-27, 28), Vector2(-33, 30), Vector2(-37, 33)], [Vector2(24, 39), Vector2(28, 41), Vector2(37, 40.5)],
	[Vector2(-24, -6), Vector2(-30, -14), Vector2(-37, -20)], [Vector2(24, -18), Vector2(30, -18), Vector2(38, -20)],
	[Vector2(25, 15), Vector2(33, 23), Vector2(38, 27)], [Vector2(-9, 41), Vector2(-16, 43), Vector2(-24, 45)],
]
const LITTER := [
	[Terrain.Detail.MANHOLE, -21, -4, 0.9, 20], [Terrain.Detail.MANHOLE, 21, 29, 0.9, 0], [Terrain.Detail.MANHOLE, 9, -30, 0.9, 40], [Terrain.Detail.MANHOLE, 30, -2, 0.9, 0],
	[Terrain.Detail.DRAIN, -19.2, 14, 1.0, 90], [Terrain.Detail.DRAIN, 19.2, 1, 1.0, 90], [Terrain.Detail.DRAIN, -19.2, 36, 1.0, 90], [Terrain.Detail.DRAIN, -6, -26, 1.0, 0], [Terrain.Detail.DRAIN, 38, 3, 1.0, 0],
	[Terrain.Detail.PAPERS, -6, -19, 2.6, 20], [Terrain.Detail.PAPERS, 13, -23, 2.8, 120], [Terrain.Detail.PAPERS, -14, -36, 2.4, 200], [Terrain.Detail.PAPERS, 1, 19, 2.2, 60],
	[Terrain.Detail.PAPERS, -4, 35, 2.4, 300], [Terrain.Detail.PAPERS, 31, 8, 2.6, 15], [Terrain.Detail.PAPERS, 43, -4, 2.4, 110], [Terrain.Detail.PAPERS, 21, 12, 2.0, 80], [Terrain.Detail.PAPERS, -21, 23, 2.2, 160],
	[Terrain.Detail.LEAVES, -1, 14.5, 2.6, 0], [Terrain.Detail.LEAVES, 12, 8, 2.6, 90], [Terrain.Detail.LEAVES, -21, -11, 2.8, 30], [Terrain.Detail.LEAVES, 20, 40, 2.8, 70], [Terrain.Detail.LEAVES, -18, -28, 3.0, 10],
	[Terrain.Detail.OIL, 4, 34, 1.5, 0],
]
const BRICKS := Color(Color("9a5440"), Mason.BRICK)
const TRIM := Color(Color("cfc7b2"), Mason.STONE)
const ROOF := Color(Color("3f5c68"), Mason.METAL)
const WOOD := Color(Color("a07450"), Mason.WOOD)
const BOARD := Color("274a3c")
const CHALK := Color("dfe9dc")
const TENTS: Array[Color] = [Color("c4572f"), Color("2f8f9a"), Color("c9a832"), Color("7d4fa0"), Color("b9bdb6"), Color("4f8a4a")]
const WARM := Color("ffd08a")


func _build() -> void:
	for row: Array in map["walls"]:
		_wall(_area(row))
	_gate(_area(map["gate"]))
	for row: Array in map["halls"]:
		_hall(_area(Array(row).slice(0, 4)), row[4], row[5])
	_library(_area(map["library"]))
	for row: Array in map["rooms"]:
		_cut_wall(_area(row))
	_canteen()
	_lecture_hall()
	for row: Array in map["hedges"]:
		_stand(_area(row), 1.2, Nav.Kind.LOW)
		_hedge(_stone, _area(row))
		_shadow(_area(row), 1.1)
	for row: Array in map["camp_line"]:
		_pallets(_stone, _area(row))
		_stand(_area(row), 1.3, Nav.Kind.LOW)
		_shadow(_area(row), 1.3)
	for i in (map["tents"] as Array).size():
		_tent(Vector2(map["tents"][i][0], map["tents"][i][1]), i)
	for row: Array in map["oaks"]:
		_tree(Vector2(row[0], row[1]))
	for i in (map["firs"] as Array).size():
		_fir(Vector2(map["firs"][i][0], map["firs"][i][1]), i)
	for row: Array in map["lamps"]:
		_lamp(Vector2(row[0], row[1]))
		terrain.light(Vector2(row[0], row[1]), 8.0, 0.85)
	var pond: Array = map["pond"]
	_pond(Vector2(pond[0], pond[1]), float(pond[2]))
	_founder(Vector3(pond[0], 0.8, pond[1]))
	for row: Array in map["signs"]:
		_sign(Vector2(row[0], row[1]), row[2])
	for row: Array in map["banners"]:
		_banner(Vector3(row[0], row[2], row[1]), row[3])
	# Last, because the grass keeps off what has been built.
	_lay_ground()


func _build_breakables() -> void:
	pass


func _barrier(area: Rect2) -> Node3D:
	if area.position.y < -10.0:
		var mason := Mason.new()
		_pallets(mason, area)
		return mason.finish()
	return super(area)


func _lay_ground() -> void:
	terrain.lay_hills(30.0, Color("4c5f45"))
	terrain.lay_plan(GRASS[1], PAINT["road"], Color("b9b4a6"), Color("a8674c"), 0.8, 2.0)
	for row: Array in map["paint"]:
		var area := _area(row)
		match row[4]:
			"path":
				terrain.plan.pave(area, GroundPlan.Layer.BRICKS)
			"walk":
				terrain.plan.pave(area, GroundPlan.Layer.SLABS)
			"plaza":
				terrain.plan.pave(area, GroundPlan.Layer.SLABS)
				terrain.plan.shade_slabs(area, 0.85)
			"tiles":
				terrain.plan.pave(area, GroundPlan.Layer.SLABS)
				_tiles(area)
	# The path widens to a round square at the founder's feet.
	terrain.plan.pave_round(Vector2(map["pond"][0], map["pond"][1]), float(map["pond"][2]) + 3.6, GroundPlan.Layer.BRICKS)
	_road_south()
	_wear_and_tear(WAYS, LITTER, map["oaks"], ["grass", "grass_blue", "grass", "fern"])
	for i in 1100:
		var at := Vector2(_rng.randf_range(-half, half), _rng.randf_range(-half, half))
		if _is_lawn(at) and _nav.is_open(at):
			_plant(["grass", "grass_blue", "grass", "grass_tall", "fern"][i % 5], at, _rng.randf_range(0.7, 1.15))
	for i in 240:
		# The woods outside the walls. None in the south, where they would stand before the camera.
		var at := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(half + 2, half + 30)
		if maxf(absf(at.x), absf(at.y)) < half + 2.0 or (at.y > half and absf(at.x) < 12.0):
			continue
		_plant("grass_tall" if at.y > half - 4.0 else ["fir_tall", "fir", "fir_small"][i % 3], at, _rng.randf_range(0.8, 1.3))


func _is_lawn(at: Vector2, clear := 0.3) -> bool:
	for row: Array in map["paint"]:
		if row[4] != "lawn" and _area(row).grow(clear).has_point(at):
			return false
	return at.distance_to(Vector2(map["pond"][0], map["pond"][1])) > float(map["pond"][2]) + 1.0


func _tiles(area: Rect2) -> void:
	for y in int(area.size.y / 2.0):
		for x in int(area.size.x / 2.0):
			_flat(Rect2(area.position + Vector2(x, y) * 2.0, Vector2(2, 2)), 0.03, Color("d6d2c2") if (x + y) % 2 == 0 else Color("55656a"), Terrain.Kind.SLABS)


func _wall(area: Rect2) -> void:
	_stand(area, 2.2, Nav.Kind.TALL)
	_shadow(area, 2.0)
	_coped_wall(area, 1.8, BRICKS, TRIM)


## A closed building: brick with stone corners, arched windows on the side the camera sees, ivy, a round porch,
## a metal roof with vents, and a name.
func _hall(area: Rect2, height: float, text: String) -> void:
	_stand(area, height, Nav.Kind.TALL)
	_shadow(area, height)
	_shell(area, height, 1.5)
	var z := area.end.y
	var middle := area.get_center().x
	for i in int(area.size.x / 3.0):
		var x := area.position.x + 1.5 + i * 3.0
		if absf(x - middle) < 2.2:
			continue
		_arched_window(Vector3(x, 1.0, z), Vector2(1.3, 1.15), i % 4 != 2, TRIM, WARM)
		if i % 3 == 1:
			_ivy(Vector3(x + 1.5, 1.3, z), Vector2(1.7, 2.9))
	# The door is locked. So is the syllabus.
	var door := Vector3(middle, 0.3, z + 0.04)
	_stone.rounded(Vector3(middle, 0, z + 0.5), Vector3(4.0, 0.15, 2.4), 0.6, TRIM.darkened(0.12))
	_stone.rounded(Vector3(middle, 0.15, z + 0.4), Vector3(3.4, 0.15, 1.8), 0.5, TRIM.darkened(0.05))
	for side: float in [-1.0, 1.0]:
		_stone.plate(door + Vector3(side * 0.42, 0.85, 0), Vector3.BACK, Vector2(0.8, 1.7), WOOD.darkened(0.1))
		_stone.plate(door + Vector3(side * 0.42, 1.15, 0.01), Vector3.BACK, Vector2(0.44, 0.7), Color(WARM, Mason.GLASS_LIT))
		_stone.ball(door + Vector3(side * 0.1, 0.8, 0.06), Vector3.ONE * 0.06, Color(Color("d9ae4a"), Mason.METAL), 7, 4)
		_stone.box(door + Vector3(side * 0.94, 0, 0), Vector3(0.2, 1.7, 0.3), TRIM)
		_pillar(Vector3(middle + side * 1.45, 0.3, z + 0.95), 0.15, 2.1, TRIM)
	_stone.arch(door + Vector3(0, 1.7, 0), Vector3.BACK, 0.84, Color(WARM, Mason.GLASS_LIT))
	_stone.arch_rim(door + Vector3(0, 1.7, 0), Vector3.BACK, 0.84, 0.2, 0.14, TRIM)
	_stone.box(Vector3(middle, 2.4, z + 0.6), Vector3(3.5, 0.16, 1.2), TRIM)
	_stone.barrel(Vector3(middle, 2.56, z), Vector3(middle, 2.56, z + 1.2), 1.7, 0.5, ROOF, 10)
	terrain.light(Vector2(middle, z + 1.6), 3.4, 0.6)
	_name(Vector3(middle, 3.55, z + 0.3), text, 0.0062)


## Walls, corners, cornice and roof of a brick building.
func _shell(area: Rect2, height: float, rise: float) -> void:
	_slab(area, 0, height, BRICKS)
	_slab(area.grow(0.12), 0, 0.45, TRIM.darkened(0.1))
	_slab(area.grow(0.1), height - 0.3, 0.12, TRIM)
	_slab(area.grow(0.22), height, 0.25, TRIM)
	for x: float in [area.position.x, area.end.x]:
		for i in int((height - 0.9) / 0.42):
			var wide := 0.8 if i % 2 else 0.52
			_stone.box(Vector3(x - signf(x - area.get_center().x) * (wide * 0.5 - 0.05), 0.48 + i * 0.42, area.end.y - 0.24), Vector3(wide, 0.38, 0.6), TRIM)
	_stone.roof(area.grow(0.6), height + 0.25, rise, ROOF)
	_seams(area.grow(0.6), height + 0.25, rise, ROOF)
	var middle := area.get_center()
	var run := absf(area.size.x - area.size.y) * 0.5
	var top := height + 0.2 + rise
	var along := Vector3(run, 0, 0) if area.size.x > area.size.y else Vector3(0, 0, run)
	_stone.barrel(Vector3(middle.x, top, middle.y) - along, Vector3(middle.x, top, middle.y) + along, 0.2, 0.16, ROOF.darkened(0.15), 6)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(middle.x, top - 0.15, middle.y) + along * side * 0.6
		_stone.lathe(at, [Vector2(0.28, 0), Vector2(0.28, 0.5), Vector2(0.44, 0.55), Vector2(0.36, 0.7), Vector2(0.01, 0.9)], ROOF.lightened(0.12), 12)


func _library(area: Rect2) -> void:
	_stand(area, 6.0, Nav.Kind.TALL)
	_shadow(area, 6.0)
	_shell(area, 5.8, 2.2)
	var z := area.end.y
	for i in 12:
		var x := lerpf(area.position.x + 2.0, area.end.x - 2.0, i / 11.0)
		if absf(x) < 8.0:
			continue
		_arched_window(Vector3(x, 0.9, z), Vector2(1.35, 1.5), i % 5 != 0, TRIM, WARM)
		_arched_window(Vector3(x, 3.5, z), Vector2(1.35, 0.9), (i + 3) % 5 != 0, TRIM, WARM)
	for x: float in [-20.0, -11.2, 11.6, 20.0]:
		if absf(x) < area.end.x - 1.0:
			_ivy(Vector3(x, 2.2, z), Vector2(2.0, 4.6))
	_chalk(Vector2(0, -22), "THIS SPACE IS FOR EVERYONE\nPLEASE LEAVE", 0.02)
	_chalk(Vector2(-13, -30), "SILENCE!\nWE ARE LISTENING", 0.013, 0.3)
	_chalk(Vector2(13.5, -29), "NO LEADERS\nASK DEREK", 0.013, -0.25)
	# The steps and the columns. Nobody has needed the steps in years.
	var porch := Rect2(-8, z, 16, 3)
	_stand(porch, 1.0, Nav.Kind.TALL)
	_shadow(porch, 5.2)
	for i in 3:
		_stone.rounded(Vector3(0, i * 0.2, z + 1.5 - i * 0.25), Vector3(16.0 - i * 0.6, 0.2, 3.0 - i * 0.5), 0.5, TRIM.darkened(0.08 * i))
	# A wall of glass: the whole reading room is lit and empty.
	for i in 7:
		var x := -5.55 + i * 1.85
		_stone.plate(Vector3(x, 2.1, z + 0.08), Vector3.BACK, Vector2(1.7, 3.0), Color(WARM, Mason.GLASS_LIT))
		_stone.arch(Vector3(x, 3.6, z + 0.08), Vector3.BACK, 0.85, Color(WARM, Mason.GLASS_LIT))
		_stone.arch_rim(Vector3(x, 3.6, z + 0.04), Vector3.BACK, 0.85, 0.08, 0.1, TRIM)
		for side: float in [-0.46, 0.0, 0.46]:
			_stone.box(Vector3(x + side * 1.7, 0.6, z + 0.1), Vector3(0.06, 3.0, 0.1), Color("3f4a52"))
		_stone.box(Vector3(x, 1.5, z + 0.1), Vector3(1.7, 0.06, 0.1), Color("3f4a52"))
	terrain.light(Vector2(0, z + 4.0), 11.0, 0.9)
	for i in 6:
		_pillar(Vector3(-6.5 + i * 2.6, 0.6, z + 1.5), 0.4, 4.6, TRIM)
	_slab(Rect2(-8, z, 16, 2.4), 5.2, 0.55, TRIM)
	_slab(Rect2(-8.2, z, 16.4, 2.65), 5.75, 0.15, TRIM)
	# The pediment.
	_stone.tri(Vector3(-8.2, 5.9, z + 2.5), Vector3(0, 8.0, z + 2.5), Vector3(8.2, 5.9, z + 2.5), TRIM.darkened(0.06))
	for side: float in [-1.0, 1.0]:
		_stone.quad(Vector3(side * 8.4, 5.9, z), Vector3(0, 8.05, z), Vector3(0, 8.05, z + 2.7), Vector3(side * 8.4, 5.9, z + 2.7), ROOF)
		var edge: Array[Vector3] = [Vector3(side * 8.3, 5.95, z + 2.6), Vector3(0, 8.02, z + 2.6)]
		_stone.tube(edge, 0.12, 0.12, TRIM, 6)
	_name(Vector3(0, 5.55, z + 2.55), "LIBRARY", 0.009, Color("3a3944"))


## A wall of a room without a roof, low enough to see over.
func _cut_wall(area: Rect2) -> void:
	_stand(area, 2.2, Nav.Kind.TALL)
	var height := 2.6 if area.size.x > area.size.y and area.position.y < 4.0 else 1.5
	_shadow(area, height)
	_slab(area, 0, height, BRICKS)
	_slab(area.grow(0.05), 0, 0.3, TRIM.darkened(0.15))
	_slab(area.grow(0.08), height, 0.12, TRIM)


func _canteen() -> void:
	for row: Array in map["tables"]:
		var at := Vector2(row[0], row[1])
		_stand(Rect2(at - Vector2(1.5, 1.0), Vector2(3, 2)), 0.9, Nav.Kind.LOW)
		var base := Vector3(at.x, 0, at.y)
		_stone.rounded(base + Vector3(0, 0.72, 0), Vector3(2.7, 0.09, 0.95), 0.3, Color(Color("d9c9a0"), Mason.PLASTER))
		var steel := Color(Color("7d878d"), Mason.METAL)
		for side: float in [-1.0, 1.0]:
			_stone.rounded(base + Vector3(0, 0.38, side * 0.8), Vector3(2.7, 0.08, 0.36), 0.16, Color(Color("2f8f9a"), Mason.PLASTER))
			var leg: Array[Vector3] = [base + Vector3(side, 0.02, -0.85), base + Vector3(side, 0.34, -0.8), base + Vector3(side, 0.62, -0.3), base + Vector3(side, 0.7, 0), base + Vector3(side, 0.62, 0.3), base + Vector3(side, 0.34, 0.8), base + Vector3(side, 0.02, 0.85)]
			_stone.tube(leg, 0.045, 0.045, steel, 5)
			# A tray, a cup of the only drink, a plate.
			_stone.rounded(base + Vector3(side * 0.7, 0.81, 0.08), Vector3(0.62, 0.03, 0.42), 0.08, Color("b5563c") if int(row[0]) % 2 else Color("4f7a5c"), 0.2 * side)
			_stone.lathe(base + Vector3(side * 0.56, 0.84, 0.1), [Vector2(0.06, 0), Vector2(0.09, 0.22), Vector2(0.095, 0.24), Vector2(0.01, 0.2)], Color("f4efe0"), 9)
			_stone.lathe(base + Vector3(side * 0.84, 0.84, 0.06), [Vector2(0.06, 0), Vector2(0.15, 0.04), Vector2(0.01, 0.02)], Color("e9e4d6"), 10)
		_shadow(Rect2(at - Vector2(1.35, 0.9), Vector2(2.7, 1.8)), 0.8)
	var counter := _area(map["counter"])
	_stand(counter, 1.2, Nav.Kind.LOW)
	var long := Vector3(counter.size.x, 1.0, counter.size.y)
	var spot := Vector3(counter.get_center().x, 0, counter.get_center().y)
	_stone.rounded(spot, long, 0.35, Color(Color("2f6f74"), Mason.SIDING))
	_stone.rounded(spot + Vector3.UP, Vector3(long.x + 0.24, 0.1, long.z + 0.24), 0.42, Color(Color("c3c9cb"), Mason.METAL))
	var rail: Array[Vector3] = [spot + Vector3(-long.x * 0.46, 0.8, long.z * 0.5 + 0.22), spot + Vector3(long.x * 0.46, 0.8, long.z * 0.5 + 0.22)]
	_stone.tube(rail, 0.04, 0.04, Color(Color("c3c9cb"), Mason.METAL), 6)
	_shadow(counter, 1.1)
	# The menu board hangs over the only dish.
	var middle := counter.get_center().x
	_light.box(Vector3(middle, 2.75, counter.position.y - 0.7), Vector3(8.4, 1.3, 0.14), Color("24433c"))
	_name(Vector3(middle, 3.4, counter.position.y - 0.55), "OAT MILK   OAT MILK   OAT MILK\nSOLD OUT: EVERYTHING ELSE", 0.0062, CHALK)
	for i in 9:
		var at := Vector3(counter.position.x + 0.8 + i * 1.05, 1.1, counter.get_center().y)
		if i % 4 == 1:  # A steel pot with a lid, still warm.
			_stone.lathe(at, [Vector2(0.28, 0), Vector2(0.3, 0.3), Vector2(0.33, 0.32), Vector2(0.24, 0.4), Vector2(0.05, 0.44), Vector2(0.06, 0.5), Vector2(0.01, 0.52)], Color(Color("b9c1c4"), Mason.METAL), 14)
		else:
			_stone.box(at, Vector3(0.24, 0.36, 0.24), [Color("efe7cf"), Color("cfe0d6")][i % 2], 0.3 * Mason.wobble(i))
			_stone.barrel(at + Vector3(-0.12, 0.36, 0), at + Vector3(0.12, 0.36, 0), 0.12, 0.1, [Color("efe7cf"), Color("cfe0d6")][i % 2], 3)
	for lamp: Vector2 in [Vector2(-41, 12), Vector2(-31, 12), Vector2(-36, 20)]:
		terrain.light(lamp, 9.0, 0.7)


func _lecture_hall() -> void:
	# Rows of benches behind the class, curved a little, all facing the stage.
	for row: Array in map["benches"]:
		var area := _area(row)
		_stand(area, 0.9, Nav.Kind.LOW)
		_shadow(area, 0.9)
		var middle := Vector3(area.get_center().x, 0, area.position.y)
		_stone.rounded(middle + Vector3(0, 0.58, 0.28), Vector3(area.size.x, 0.08, 0.4), 0.12, WOOD)
		_stone.rounded(middle + Vector3(0, 0.32, 0.74), Vector3(area.size.x, 0.08, 0.38), 0.12, WOOD.lightened(0.08))
		var back: Array[Vector3] = [middle + Vector3(-area.size.x * 0.5, 0.78, 0.95), middle + Vector3(area.size.x * 0.5, 0.78, 0.95)]
		_stone.tube(back, 0.05, 0.05, WOOD.darkened(0.1), 6)
		for x: float in [0.2, area.size.x - 0.4]:
			_slab(Rect2(area.position + Vector2(x, 0.1), Vector2(0.2, 0.8)), 0, 0.5, Color("3a3944"))
	_chalk(Vector2(36.5, 9.3), "RAISE YOUR HAND\nTHEN PUT IT DOWN", 0.011)
	for spot: Vector2 in [Vector2(29, -8), Vector2(44, -8), Vector2(36.5, 4)]:
		terrain.light(spot, 9.0, 0.6)
	# One projector screen on the back wall, still on the same slide.
	_light.box(Vector3(36.5, 2.2, -10.94), Vector3(8, 2.6, 0.12), Color("9fb7ae"))
	_name(Vector3(36.5, 3.5, -10.8), "LESSON 1 OF 1\nAGREE", 0.011, Color("24433c"))


## Dome tents and old ridge tents, each in its own colour and turned its own way, with a lamp still on inside.
func _tent(at: Vector2, index: int) -> void:
	_stand(Rect2((at - Vector2(1.5, 1.5)).round(), Vector2(3, 3)), 1.4, Nav.Kind.LOW)
	var turn := Basis(Vector3.UP, [0.3, -0.5, 1.1, 0.1, -0.9][index % 5])
	var base := Vector3(at.x, 0, at.y)
	var cloth := Color(TENTS[index % TENTS.size()], Mason.CLOTH)
	var inside := base + Vector3(0, 0.5, 0)
	var p := func(x: float, y: float, z: float) -> Vector3: return base + turn * Vector3(x, y, z)
	_stone.box(base + Vector3(0, 0.01, 0), Vector3(3.1, 0.04, 3.5), Color(Color("5d6b70"), Mason.CLOTH), [0.3, -0.5, 1.1, 0.1, -0.9][index % 5])
	var pegs := []
	if index % 3 == 1:
		# A ridge tent: two poles, and cloth that hangs between them.
		var rows := []
		for i in 9:
			var z := lerpf(-1.6, 1.6, i / 8.0)
			var sag := 0.16 * (1.0 - (z / 1.6) ** 2)
			var row := []
			for k in 11:
				var out := (k - 5) / 5.0
				row.append(p.call(out * 1.4, (1.75 - sag) * (1.0 - absf(out)) - 0.22 * sin(absf(out) * PI) * (1.0 - 0.4 * absf(z) / 1.6), z))
			rows.append(row)
		_stone.sheet(rows, inside, cloth)
		_stone.tri(p.call(1.4, 0, -1.6), p.call(0, 1.75, -1.6), p.call(-1.4, 0, -1.6), cloth.darkened(0.3))
		_light.tri(p.call(-0.5, 0.05, 1.3), p.call(0, 1.5, 1.3), p.call(0.5, 0.05, 1.3), WARM.darkened(0.6))
		for side: float in [-1.0, 1.0]:  # The flaps, tied back.
			_stone.sheet([[p.call(0, 1.75, 1.6), p.call(0, 1.75, 1.6), p.call(0, 1.75, 1.6)], [p.call(side * 0.75, 0.8, 1.6), p.call(side * 0.5, 0.82, 1.72), p.call(side * 0.3, 0.85, 1.66)], [p.call(side * 1.4, 0, 1.6), p.call(side * 1.0, 0, 1.74), p.call(side * 0.7, 0, 1.66)]], inside, cloth.darkened(0.12))
			pegs.append([p.call(0, 1.72, side * 1.6), p.call(0, 0.02, side * 2.3)])
		_stone.ball(p.call(0, 1.78, 1.6), Vector3.ONE * 0.06, TRIM, 6, 4)
	else:
		# A dome: cloth over two crossed poles, so it dips between them.
		var rows := []
		for r in 7:
			var up := r / 6.0 * PI / 2.0
			var row := []
			for i in 25:
				var around := TAU * i / 24.0
				var dip := 1.0 - 0.13 * sin(around * 2.0) ** 2 * cos(up * 0.8)
				row.append(p.call(cos(around + PI / 4.0) * cos(up) ** 0.8 * 1.6 * dip, sin(up) * 1.5 * (1.0 - 0.05 * sin(around * 2.0) ** 2), sin(around + PI / 4.0) * cos(up) ** 0.8 * 1.6 * dip))
			rows.append(row)
		_stone.sheet(rows, inside, cloth)
		for side: float in [0.0, PI / 2.0]:
			var pole: Array[Vector3] = []
			for i in 13:
				var a := PI * i / 12.0
				var out := signf(cos(a)) * absf(cos(a)) ** 0.8 * 1.62
				pole.append(p.call(cos(side + PI / 4.0) * out, sin(a) * 1.53, sin(side + PI / 4.0) * out))
			_stone.tube(pole, 0.035, 0.035, Color(cloth.darkened(0.45), Mason.CLOTH), 5)
		# The door: an arch of light under a little porch roof.
		var out := turn * Vector3.BACK
		_light.arch(p.call(0, 0.05, 1.5), out, 0.62, WARM.darkened(0.6))
		var porch := []
		for z: float in [1.0, 1.95]:
			var row := []
			for i in 9:
				var a := PI * i / 8.0
				row.append(p.call(cos(a) * 0.8, sin(a) * (1.1 if z < 1.5 else 0.82) + 0.02, z))
			porch.append(row)
		_stone.sheet(porch, p.call(0, 0.1, 1.5), cloth.lightened(0.12))
		for i in 4:
			var corner := Vector3(1, 0, 1).rotated(Vector3.UP, i * PI / 2.0)
			pegs.append([p.call(corner.x * 0.95, 0.9, corner.z * 0.95), p.call(corner.x * 1.55, 0.02, corner.z * 1.55)])
	for peg: Array in pegs:
		var rope: Array[Vector3] = [peg[0], peg[1]]
		_stone.tube(rope, 0.015, 0.015, TRIM, 3)
		_stone.box(peg[1], Vector3(0.05, 0.16, 0.05), Color(Color("aab2b5"), Mason.METAL), 0.5)
	terrain.shade_round(at, 1.3, 1.3)
	var door: Vector3 = p.call(0, 0, 2.3)
	terrain.light(Vector2(door.x, door.z), 3.0, 0.5)


func _fir(at: Vector2, index: int) -> void:
	_stand(Rect2((at - Vector2.ONE * 0.5).round(), Vector2.ONE), 3.0, Nav.Kind.LOW)
	_plant("fir_tall" if at.y < -10.0 else "fir", at, [1.0, 0.85, 1.15][index % 3])
	terrain.shade_round(at, 1.5, 4.0, 0.5)


## Pallets, mattresses and a canteen table: what the camp calls a barricade.
func _pallets(mason: Mason, area: Rect2) -> void:
	var z := area.get_center().y
	for i in int(area.size.x / 1.2):
		var x := area.position.x + 0.7 + i * 1.2
		var tilt := 0.12 * sin(i * 2.3)
		match i % 4:
			0, 2:
				for plank in 4:
					mason.box(Vector3(x, 0.1 + plank * 0.3, z + 0.05 * plank), Vector3(1.15, 0.2, 0.1), WOOD.lightened(0.07 * (plank % 2)), tilt)
				mason.box(Vector3(x - 0.4, 0, z - 0.12), Vector3(0.12, 1.3, 0.12), WOOD.darkened(0.2), tilt)
				mason.box(Vector3(x + 0.4, 0, z - 0.12), Vector3(0.12, 1.3, 0.12), WOOD.darkened(0.2), tilt)
			1:
				# A mattress on its side, with a band around it.
				mason.rounded(Vector3(x, 0, z), Vector3(1.15, 1.15, 0.36), 0.16, Color(Color("b9a9c9"), Mason.CLOTH), tilt)
				mason.rounded(Vector3(x, 0.5, z), Vector3(1.18, 0.1, 0.39), 0.17, Color(Color("7d6a94"), Mason.CLOTH), tilt)
			3:
				mason.rounded(Vector3(x, 0, z), Vector3(1.0, 0.55, 0.7), 0.1, Color(Color("c9a832"), Mason.METAL), tilt)
				mason.rounded(Vector3(x, 0.55, z), Vector3(0.8, 0.5, 0.6), 0.1, Color(Color("2f8f9a"), Mason.METAL), -tilt)


## The founder stands in this pond instead of a fountain.
func _centrepiece(_base: Vector3) -> void:
	pass


## The founder points both ways, so nobody can say he was wrong.
func _founder(base: Vector3) -> void:
	var bronze := Color(Color("5f9a86"), Mason.METAL)
	_stone.lathe(base - Vector3(0, 0.7, 0), [Vector2(1.9, 0), Vector2(1.9, 0.45), Vector2(1.75, 0.6), Vector2(1.5, 0.68), Vector2(0.9, 0.7)], TRIM.darkened(0.08), 20)
	_stone.box(base, Vector3(1.5, 1.1, 1.5), TRIM)
	_stone.box(base, Vector3(1.75, 0.2, 1.75), TRIM.darkened(0.05))
	_stone.rounded(base + Vector3(0, 1.1, 0), Vector3(1.9, 0.16, 1.9), 0.2, TRIM.lightened(0.05))
	var feet := base + Vector3(0, 1.26, 0)
	# A gown that flares at the hem, a collar, a head, and a square cap with its tassel.
	var gown := []
	for r in 8:
		var up := r / 7.0
		var row := []
		for i in 29:
			var around := TAU * i / 28.0
			var fold := 1.0 + 0.1 * cos(around * 7.0) * (1.0 - up)
			row.append(feet + Vector3(cos(around) * lerpf(0.68, 0.3, up ** 0.7) * fold, up * 1.75, sin(around) * lerpf(0.55, 0.24, up ** 0.7) * fold))
		gown.append(row)
	_stone.sheet(gown, feet + Vector3(0, 0.8, 0), bronze)
	_stone.ball(feet + Vector3(0, 1.72, 0), Vector3(0.46, 0.22, 0.27), bronze, 12, 6)
	_stone.lathe(feet, [Vector2(0.15, 1.8), Vector2(0.11, 1.95), Vector2(0.12, 2.05)], bronze, 9)
	_stone.ball(feet + Vector3(0, 2.25, 0), Vector3(0.23, 0.29, 0.26), bronze, 12, 9)
	_stone.ball(feet + Vector3(0, 2.2, 0.25), Vector3(0.05, 0.07, 0.07), bronze, 6, 4)
	_stone.ball(feet + Vector3(0, 2.07, 0.14), Vector3(0.14, 0.17, 0.13), bronze.darkened(0.12), 8, 5)
	_stone.lathe(feet + Vector3(0, 2.36, 0), [Vector2(0.25, 0), Vector2(0.24, 0.16)], bronze, 10)
	_stone.box(feet + Vector3(0, 2.52, 0), Vector3(0.78, 0.05, 0.78), bronze, 0.5)
	_stone.column(feet + Vector3(0.36, 2.28, 0.1), 0.05, 0.02, 0.28, bronze.lightened(0.2), 6)
	for side: float in [-1.0, 1.0]:
		# Wide sleeves, and a finger each.
		var sleeve: Array[Vector3] = [feet + Vector3(side * 0.34, 1.72, 0), feet + Vector3(side * 0.7, 1.7, 0.1), feet + Vector3(side * 1.1, 1.82, 0.16)]
		_stone.tube(sleeve, 0.17, 0.24, bronze, 9)
		var arm: Array[Vector3] = [feet + Vector3(side * 1.05, 1.82, 0.16), feet + Vector3(side * 1.36, 1.9, 0.2)]
		_stone.tube(arm, 0.08, 0.06, bronze, 7)
		_stone.ball(feet + Vector3(side * 1.4, 1.91, 0.2), Vector3(0.11, 0.08, 0.08), bronze, 7, 5)
		var finger: Array[Vector3] = [feet + Vector3(side * 1.46, 1.93, 0.2), feet + Vector3(side * 1.68, 1.98, 0.22)]
		_stone.tube(finger, 0.035, 0.025, bronze, 5)
	_name(base + Vector3(0, 0.5, 1.02), "OUR FOUNDER\nAGREED", 0.0048, Color("3a3944"))


func _banner(at: Vector3, text: String) -> void:
	var rows := []
	for r in 4:
		var row := []
		for i in 17:
			var x := i / 8.0 - 1.0
			row.append(at + Vector3(x * 4.7, 0.55 - r * 0.5 - 0.1 * (1.0 - x * x), -0.07 + 0.06 * sin(x * 9.0 + r * 0.4)))
		rows.append(row)
	_stone.sheet(rows, at + Vector3(0, 0, -3), Color(Color("c4472f"), Mason.CLOTH))
	_name(at + Vector3(0, -0.2, 0.02), text, 0.0105, Color("f6ecd0"))


func _chalk(at: Vector2, text: String, size: float, turn := 0.0) -> void:
	_name(Vector3(at.x, 0.06, at.y), text, size, Color(CHALK, 0.3))
	var label := get_child(-1) as Label3D
	label.outline_size = 0
	label.rotation = Vector3(-PI / 2, turn, 0)


## A board that leans back, so that it reads from the camera above.
func _sign(at: Vector2, text: String) -> void:
	_stand(Rect2(at - Vector2(1.5, 0.5), Vector2(3, 1)), 1.5, Nav.Kind.LOW)
	var base := Vector3(at.x, 0, at.y)
	for x: float in [-1.4, 1.4]:
		_stone.box(base + Vector3(x, 0, -0.35), Vector3(0.14, 1.5, 0.14), WOOD.darkened(0.2))
	var face: Array[Vector3] = [base + Vector3(-1.9, 0.55, 0.45), base + Vector3(-1.9, 1.9, -0.5), base + Vector3(1.9, 1.9, -0.5), base + Vector3(1.9, 0.55, 0.45)]
	var rim := Vector3(0, -0.03, -0.03)
	_stone.quad(face[0] + Vector3(-0.1, -0.08, 0.05) + rim, face[1] + Vector3(-0.1, 0.07, -0.05) + rim, face[2] + Vector3(0.1, 0.07, -0.05) + rim, face[3] + Vector3(0.1, -0.08, 0.05) + rim, TRIM)
	_stone.quad(face[0], face[1], face[2], face[3], Color(Color("356450"), Mason.PLASTER))
	_shadow(Rect2(at - Vector2(1.9, 0.4), Vector2(3.8, 0.5)), 1.4)
	var wide := 0.0
	for line in text.split("\n"):
		wide = maxf(wide, Look.LOUD.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x)
	_name(base + Vector3(0, 1.26, -0.05), text, minf(0.0068, 3.1 / wide))
	(get_child(-1) as Label3D).rotation.x = -atan2(0.95, 1.35)


## Letters on a wall, leaning back a little so the camera above can read them.
func _name(at: Vector3, text: String, size: float, colour := Color("f6ecd0")) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Look.LOUD
	label.font_size = 72
	label.pixel_size = size * 1.15
	label.outline_size = 0 if colour.get_luminance() < 0.3 else 10
	label.modulate = colour
	label.position = at + Vector3(0, 0, 0.1)
	label.rotation.x = -0.35
	add_child(label)
