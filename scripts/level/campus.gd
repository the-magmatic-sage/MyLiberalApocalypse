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
const TRIM := Color("ddd6c2")
const ROOF := Color(Color("3f5c68"), Mason.METAL)
const WOOD := Color("8a5f3d")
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
	_slab(area, 0, 1.8, BRICKS)
	_slab(area.grow(0.12), 1.8, 0.2, TRIM)


## A closed building: brick, lit windows on the side the camera sees, a metal roof and a name.
func _hall(area: Rect2, height: float, text: String) -> void:
	_stand(area, height, Nav.Kind.TALL)
	_shadow(area, height)
	_slab(area, 0, height, BRICKS)
	_slab(area.grow(0.15), 0, 0.4, TRIM)
	_slab(area.grow(0.2), height, 0.25, TRIM)
	_stone.roof(area.grow(0.6), height + 0.25, 1.5, ROOF)
	_seams(area.grow(0.6), height + 0.25, 1.5, ROOF)
	var z := area.end.y
	for i in int(area.size.x / 3.0):
		var x := area.position.x + 1.5 + i * 3.0
		if absf(x - area.get_center().x) < 1.6:
			continue
		_window(Vector3(x, 1.2, z), i % 4 != 2)
	# The door is locked. So is the syllabus.
	_stone.box(Vector3(area.get_center().x, 0, z + 0.06), Vector3(1.9, 2.4, 0.2), WOOD.darkened(0.25))
	_stone.box(Vector3(area.get_center().x, 2.4, z + 0.3), Vector3(2.6, 0.2, 0.9), TRIM)
	_name(Vector3(area.get_center().x, 3.35, z + 0.25), text, 0.0062)


func _window(at: Vector3, lit: bool) -> void:
	_stone.box(at + Vector3(0, -0.12, 0.05), Vector3(1.5, 1.84, 0.12), TRIM)
	(_light if lit else _stone).box(at + Vector3(0, 0, 0.08), Vector3(1.2, 1.6, 0.14), WARM.darkened(0.25) if lit else Color("2b3a44"))
	_stone.box(at + Vector3(0, 0, 0.12), Vector3(0.08, 1.6, 0.14), TRIM)
	_stone.box(at + Vector3(0, 0.76, 0.12), Vector3(1.2, 0.08, 0.14), TRIM)
	if lit:
		terrain.light(Vector2(at.x, at.z + 1.0), 2.8, 0.55)


func _library(area: Rect2) -> void:
	_stand(area, 6.0, Nav.Kind.TALL)
	_shadow(area, 6.0)
	_slab(area, 0, 5.8, BRICKS)
	_slab(area.grow(0.2), 5.8, 0.4, TRIM)
	_stone.roof(area.grow(0.6), 6.2, 2.2, ROOF)
	_seams(area.grow(0.6), 6.2, 2.2, ROOF)
	var z := area.end.y
	for i in 12:
		var x := lerpf(area.position.x + 2.0, area.end.x - 2.0, i / 11.0)
		if absf(x) < 8.0:
			continue
		for y: float in [0.9, 3.5]:
			_window(Vector3(x, y, z), (i + int(y)) % 5 != 0)
	_chalk(Vector2(0, -22), "THIS SPACE IS FOR EVERYONE\nPLEASE LEAVE", 0.02)
	_chalk(Vector2(-13, -30), "SILENCE!\nWE ARE LISTENING", 0.013, 0.3)
	_chalk(Vector2(13.5, -29), "NO LEADERS\nASK DEREK", 0.013, -0.25)
	# The steps and the columns. Nobody has needed the steps in years.
	var porch := Rect2(-8, z, 16, 3)
	_stand(porch, 1.0, Nav.Kind.TALL)
	_shadow(porch, 5.2)
	for i in 3:
		_slab(Rect2(-8.0 + i * 0.3, z, 16.0 - i * 0.6, 3.0 - i * 0.5), i * 0.2, 0.2, TRIM.darkened(0.08 * i))
	_light.box(Vector3(0, 0.6, z + 0.1), Vector3(13, 3.6, 0.12), WARM.darkened(0.35))
	terrain.light(Vector2(0, z + 4.0), 11.0, 0.9)
	for i in 6:
		_stone.column(Vector3(-6.5 + i * 2.6, 0.6, z + 1.5), 0.42, 0.34, 4.6, TRIM, 10)
	_slab(Rect2(-8, z, 16, 2.4), 5.2, 0.7, TRIM)
	_stone.quad(Vector3(-8.2, 5.9, z + 2.5), Vector3(0, 8.0, z + 2.5), Vector3(0, 8.0, z + 2.5), Vector3(8.2, 5.9, z + 2.5), TRIM.darkened(0.06))
	_stone.quad(Vector3(-8.2, 5.9, z), Vector3(0, 8.0, z), Vector3(0, 8.0, z + 2.5), Vector3(-8.2, 5.9, z + 2.5), ROOF)
	_stone.quad(Vector3(0, 8.0, z), Vector3(8.2, 5.9, z), Vector3(8.2, 5.9, z + 2.5), Vector3(0, 8.0, z + 2.5), ROOF)
	_name(Vector3(0, 5.55, z + 2.55), "LIBRARY", 0.009, Color("3a3944"))


## A wall of a room without a roof, low enough to see over.
func _cut_wall(area: Rect2) -> void:
	_stand(area, 2.2, Nav.Kind.TALL)
	var height := 2.6 if area.size.x > area.size.y and area.position.y < 4.0 else 1.5
	_shadow(area, height)
	_slab(area, 0, height, BRICKS)
	_slab(area.grow(0.08), height, 0.14, TRIM)


func _canteen() -> void:
	for row: Array in map["tables"]:
		var at := Vector2(row[0], row[1])
		_stand(Rect2(at - Vector2(1.5, 1.0), Vector2(3, 2)), 0.9, Nav.Kind.LOW)
		var base := Vector3(at.x, 0, at.y)
		_stone.box(base + Vector3(0, 0.72, 0), Vector3(2.7, 0.1, 0.9), Color("d9c9a0"))
		for side: float in [-1.0, 1.0]:
			_stone.box(base + Vector3(side, 0, 0), Vector3(0.1, 0.72, 0.7), Color("5b646a"))
			_stone.box(base + Vector3(0, 0.36, side * 0.8), Vector3(2.7, 0.1, 0.34), Color("2f8f9a"))
			_stone.column(base + Vector3(side * 0.7, 0.82, 0.1), 0.09, 0.07, 0.26, Color("f4efe0"), 7)
		_shadow(Rect2(at - Vector2(1.35, 0.9), Vector2(2.7, 1.8)), 0.8)
	var counter := _area(map["counter"])
	_stand(counter, 1.2, Nav.Kind.LOW)
	_slab(counter, 0, 1.0, Color("2f6f74"))
	_slab(counter.grow(0.1), 1.0, 0.1, TRIM)
	_shadow(counter, 1.1)
	# The menu board hangs over the only dish.
	var middle := counter.get_center().x
	_light.box(Vector3(middle, 2.75, counter.position.y - 0.7), Vector3(8.4, 1.3, 0.14), Color("24433c"))
	_name(Vector3(middle, 3.4, counter.position.y - 0.55), "OAT MILK   OAT MILK   OAT MILK\nSOLD OUT: EVERYTHING ELSE", 0.0062, CHALK)
	for i in 9:
		_stone.box(Vector3(counter.position.x + 0.8 + i * 1.05, 1.1, counter.get_center().y), Vector3(0.24, 0.42, 0.24), [Color("efe7cf"), Color("cfe0d6")][i % 2])
	for spot: Vector2 in [Vector2(-41, 12), Vector2(-31, 12), Vector2(-36, 20)]:
		terrain.light(spot, 9.0, 0.7)


func _lecture_hall() -> void:
	# Rows of benches behind the class, curved a little, all facing the stage.
	for row: Array in map["benches"]:
		var area := _area(row)
		_stand(area, 0.9, Nav.Kind.LOW)
		_shadow(area, 0.9)
		_slab(Rect2(area.position + Vector2(0, 0.1), Vector2(area.size.x, 0.35)), 0.55, 0.1, WOOD)
		_slab(Rect2(area.position + Vector2(0, 0.55), Vector2(area.size.x, 0.35)), 0.3, 0.1, WOOD.lightened(0.08))
		for x: float in [0.2, area.size.x - 0.4]:
			_slab(Rect2(area.position + Vector2(x, 0.1), Vector2(0.2, 0.8)), 0, 0.5, Color("3a3944"))
	_chalk(Vector2(36.5, 9.3), "RAISE YOUR HAND\nTHEN PUT IT DOWN", 0.011)
	for spot: Vector2 in [Vector2(29, -8), Vector2(44, -8), Vector2(36.5, 4)]:
		terrain.light(spot, 9.0, 0.6)
	# One projector screen on the back wall, still on the same slide.
	_light.box(Vector3(36.5, 2.2, -10.94), Vector3(8, 2.6, 0.12), Color("9fb7ae"))
	_name(Vector3(36.5, 3.5, -10.8), "LESSON 1 OF 1\nAGREE", 0.011, Color("24433c"))


## Two sheets of cloth over a ridge, each in its own colour and turned its own way.
func _tent(at: Vector2, index: int) -> void:
	_stand(Rect2((at - Vector2(1.5, 1.5)).round(), Vector2(3, 3)), 1.4, Nav.Kind.LOW)
	var turn := Basis(Vector3.UP, [0.3, -0.5, 1.1, 0.1, -0.9][index % 5])
	var base := Vector3(at.x, 0, at.y)
	var cloth := TENTS[index % TENTS.size()]
	var p := func(x: float, y: float, z: float) -> Vector3: return base + turn * Vector3(x, y, z)
	var low := 1.35
	var long := 1.55
	_stone.quad(p.call(-low, 0, long), p.call(-low, 0, -long), p.call(0, 1.75, -long), p.call(0, 1.75, long), cloth)
	_stone.quad(p.call(low, 0, -long), p.call(low, 0, long), p.call(0, 1.75, long), p.call(0, 1.75, -long), cloth.darkened(0.12))
	_stone.tri(p.call(low, 0, -long), p.call(0, 1.75, -long), p.call(-low, 0, -long), cloth.darkened(0.3))
	# The front is open, with someone's lamp still on inside.
	_stone.tri(p.call(-low, 0, long), p.call(0, 1.75, long), p.call(-0.45, 0, long + 0.02), cloth.darkened(0.2))
	_stone.tri(p.call(0.45, 0, long + 0.02), p.call(0, 1.75, long), p.call(low, 0, long), cloth.darkened(0.2))
	_light.tri(p.call(-0.45, 0.02, long - 0.3), p.call(0, 1.5, long - 0.3), p.call(0.45, 0.02, long - 0.3), WARM.darkened(0.45))
	_stone.box(p.call(0, 1.7, 0), Vector3(0.08, 0.08, 0.08), TRIM)
	terrain.shade_round(at, 1.2, 1.3)
	var door: Vector3 = p.call(0, 0, long + 0.8)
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
				mason.box(Vector3(x, 0, z), Vector3(1.15, 1.15, 0.34), Color("b9a9c9"), tilt)
			3:
				mason.box(Vector3(x, 0, z), Vector3(1.0, 0.55, 0.7), Color("c9a832"), tilt)
				mason.box(Vector3(x, 0.55, z), Vector3(0.8, 0.5, 0.6), Color("2f8f9a"), -tilt)


## The founder points both ways, so nobody can say he was wrong.
func _founder(base: Vector3) -> void:
	var bronze := Color(Color("5f9a86"), Mason.METAL)
	_stone.box(base, Vector3(1.7, 1.1, 1.7), TRIM)
	_stone.box(base + Vector3(0, 1.1, 0), Vector3(1.9, 0.15, 1.9), TRIM.lightened(0.05))
	var feet := base + Vector3(0, 1.25, 0)
	for side: float in [-1.0, 1.0]:
		_stone.column(feet + Vector3(side * 0.2, 0, 0), 0.17, 0.15, 0.95, bronze, 8)
		_stone.box(feet + Vector3(side * 0.85, 1.72, 0), Vector3(1.1, 0.2, 0.2), bronze)
		_stone.box(feet + Vector3(side * 1.5, 1.78, 0), Vector3(0.3, 0.08, 0.08), bronze)
	_stone.column(feet + Vector3(0, 0.85, 0), 0.46, 0.34, 1.15, bronze, 10)
	_stone.ball(feet + Vector3(0, 2.3, 0), Vector3(0.3, 0.36, 0.32), bronze, 10, 7)
	_stone.box(feet + Vector3(0, 2.62, 0), Vector3(0.8, 0.07, 0.8), bronze, 0.5)
	_name(base + Vector3(0, 0.55, 0.9), "OUR FOUNDER\nAGREED", 0.0048, Color("3a3944"))


func _banner(at: Vector3, text: String) -> void:
	_stone.box(at + Vector3(0, -0.95, -0.1), Vector3(9.4, 1.5, 0.06), Color("c4472f"))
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
	_stone.quad(face[0], face[1], face[2], face[3], Color("2f5a4a"))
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
