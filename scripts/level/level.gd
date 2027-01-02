class_name Level
extends Node3D
## Builds a place from a row of data/maps.json: what you see, what blocks you, and the swarm's Nav.
## Everything that stands still is one mesh. Hedges and planters that Larry can wreck are separate.

const WALL := Color("dcc89c")
const LAWN: Array[Color] = [Color("8b8a4c"), Color("969555")]
const PAINT := {
	"road": Color("3f4049"), "walk": Color("cdbf9f"), "drive": Color("9c9384"),
	"terrace": Color("b98d6c"), "garden": Color("7d8c4b"),
}
## Height of the shadow of things that can break.
const BREAKABLE := 1.1
const CARS := {"teal": Color("3d8f92"), "cream": Color("e4dcc4"), "plum": Color("7a4a78")}
const DRIVES := ["pickup", "suv", "hatchback", "sedan", "minivan", "hatchback"]  # what is parked, in the order of the map's cars
const HEDGE := Color("47703a", 0.5)  # 0.5 is Mason.LEAF
const GLOW := Color("ffc46a")
## How far over white lamps and windows shine. Everything over white blooms.
const LIT := 2.2
const SURFACES := {
	"road": Terrain.Kind.ASPHALT, "walk": Terrain.Kind.SLABS, "drive": Terrain.Kind.SLABS,
	"terrace": Terrain.Kind.BRICKS, "garden": Terrain.Kind.LAWN,
}

## Short cuts people take across the grass.
const TRAILS := [
	[Vector2(-24, 7), Vector2(-15, 1.5), Vector2(-6, -1.6), Vector2(6, -1.6), Vector2(15, 1.5), Vector2(24, 7)],
	[Vector2(-24, -18), Vector2(-17, -11), Vector2(-10, -5), Vector2(-6, -2)],
	[Vector2(24, -20), Vector2(18, -12), Vector2(10.5, -5), Vector2(6, -2)],
	[Vector2(-5, 46), Vector2(-14, 41), Vector2(-24, 42), Vector2(-31, 37)],
	[Vector2(9, 39), Vector2(18, 41.5), Vector2(25, 37), Vector2(31, 38)],
	[Vector2(-17, -40), Vector2(-24, -39), Vector2(-31, -34)], [Vector2(17, -40), Vector2(24, -39), Vector2(31, -34)],
]
## Flat things on the ground: what, x, z, size in metres, degrees.
const DETAILS := [
	[Terrain.Detail.PATCH, -11, 28.4, 2.8, 0], [Terrain.Detail.PATCH, 28.3, 2, 2.6, 90], [Terrain.Detail.PATCH, -28.2, -7, 2.2, 90], [Terrain.Detail.PATCH, 9, -25.7, 2.6, 0],
	[Terrain.Detail.TAR, 17, 26, 4.5, 4], [Terrain.Detail.TAR, -25.9, 17, 4.5, 84], [Terrain.Detail.TAR, 26.5, -13, 4.5, 95], [Terrain.Detail.TAR, -9, -27.5, 4.5, -3], [Terrain.Detail.TAR, -1.5, 40, 3.5, 88],
	[Terrain.Detail.SKID, 8, 27.6, 6, 3], [Terrain.Detail.SKID, -26.5, 3, 6, 86], [Terrain.Detail.SKID, 2, 46, 5, 84], [Terrain.Detail.SKID, 20, -27.8, 6, -8],
	[Terrain.Detail.MANHOLE, -25.6, -15, 0.9, 20], [Terrain.Detail.MANHOLE, 25.7, 15, 0.9, 0], [Terrain.Detail.MANHOLE, 2, 36.5, 0.9, 50], [Terrain.Detail.MANHOLE, 13, -25.6, 0.9, 10],
	[Terrain.Detail.DRAIN, -29.6, -19, 1.0, 90], [Terrain.Detail.DRAIN, -29.6, 15, 1.0, 90], [Terrain.Detail.DRAIN, 29.6, -4, 1.0, 90], [Terrain.Detail.DRAIN, 29.6, 20, 1.0, 90],
	[Terrain.Detail.DRAIN, -16, 29.6, 1.0, 0], [Terrain.Detail.DRAIN, 16, 29.6, 1.0, 0], [Terrain.Detail.DRAIN, -12, -29.6, 1.0, 0], [Terrain.Detail.DRAIN, 18, -29.6, 1.0, 0],
	[Terrain.Detail.OIL, -33, -24.4, 1.4, 0], [Terrain.Detail.OIL, 33.2, 9, 1.5, 70], [Terrain.Detail.OIL, -33, 43, 1.2, 130], [Terrain.Detail.OIL, 6, 35, 1.6, 200], [Terrain.Detail.OIL, 27.5, -19, 1.3, 20],
	[Terrain.Detail.PAPERS, -7, -36, 2.4, 20], [Terrain.Detail.PAPERS, 8, -42, 2.6, 140], [Terrain.Detail.PAPERS, -1, 27.5, 2.2, 75], [Terrain.Detail.PAPERS, -27.5, 9, 2.0, 210],
]

var id := ""
var map: Dictionary
var half := 30.0
var terrain: Terrain

var _nav: Nav
var _stone := Mason.new()
var _plants := Plants.new()
var _light := Mason.new()
var _rng := RandomNumberGenerator.new()
## Things Larry can break: area on the ground, its body and its look.
var _hedges: Array[Dictionary] = []
var _planters: Array[Dictionary] = []
## What closes a shortcut, and the objective that opens it.
var _barriers: Array[Dictionary] = []


func _init(new_id: String, nav: Nav) -> void:
	id = new_id
	map = Db.row("maps", id)
	half = float(map["half"])
	terrain = Terrain.new(half)
	_nav = nav


func _ready() -> void:
	_rng.seed = 2045  # The same weeds every time.
	_build()
	_clutter(Clutter.PLACES.get(id, []) + _parked(map.get("cars", [])))
	add_child(_stone.finish())
	for view in _plants.finish():
		add_child(view)
	add_child(_light.finish(true, LIT))
	terrain.seal()
	_build_breakables()
	for row: Dictionary in map.get("gates", []):
		var area := _area(row["area"])
		_barriers.append({"area": area, "standing": false, "body": _body(area, 1.4), "view": _barrier(area), "after": int(row["after"])})
	for thing in _hedges + _planters + _barriers:
		terrain.shade_box(thing["area"], BREAKABLE)
	terrain.finish()
	add_child(terrain)
	for thing in _hedges + _planters + _barriers:
		add_child(thing["body"])
		add_child(thing["view"])
	restore_green()


## Everything that stands still. Other places build their own.
func _build() -> void:
	_lay_ground()
	var houses := Houses.new(_stone, _light, terrain)
	var seen := []
	for row: Array in map["houses"]:
		var area := _area(row)
		_stand(area, 3.0, Nav.Kind.TALL)
		_shadow(area, 3.3)
		houses.build(area, row[4], row[5] == "east", row[4] in seen)
		seen.append(row[4])
	_clubhouse(_area(map["clubhouse"]))
	_gatehouse(_area(map["gatehouse"]))
	for row: Array in map["walls"]:
		var area := _area(row)
		_stand(area, 2.2, Nav.Kind.TALL)
		_shadow(area, 2.2)
		_coped_wall(area, 2.0, Color(WALL, Mason.PLASTER), Color(WALL.darkened(0.2), Mason.STONE))
	_gate(_area(map["gate"]))
	for row: Array in map["fences"]:
		var area := _area(row)
		_stand(area, 1.3, Nav.Kind.LOW)
		_fence(area)
	for row: Array in map["hedges"]:
		_stand(_area(row), 1.2, Nav.Kind.LOW)
		_hedge(_stone, _area(row))
		_shadow(_area(row), 1.1)
	for row: Array in map["trees"]:
		_tree(Vector2(row[0], row[1]))
	for row: Array in map["cacti"]:
		_prickly_pear(Vector2(row[0], row[1]))
	for row: Array in map["houses"]:
		_garden(row)
	_street()
	_pond(Vector2(map["pond"][0], map["pond"][1]), float(map["pond"][2]))
	_tower(Vector2(map["tower"][0], map["tower"][1]))
	for row: Array in map["signs"]:
		_sign(Vector2(row[0], row[1]), row[2])


func _build_breakables() -> void:
	for row: Array in map["lawn_hedges"]:
		var area := _area(row)
		var mason := Mason.new()
		_hedge(mason, area)
		_hedges.append({"area": area, "standing": false, "body": _body(area, 1.2), "view": mason.finish()})
	for row: Array in map["planters"]:
		var area := Rect2(row[0] - 1.0, row[1] - 1.0, 2, 2)
		_planters.append({"area": area, "standing": false, "body": _body(area, 1.1), "view": _planter(area)})


## A shortcut's barrier stands until its objective is done. Returns whether one has just opened.
func open_shortcuts(objective: int) -> bool:
	var opened := false
	for thing in _barriers:
		var shut: bool = objective <= thing["after"]
		opened = opened or (thing["standing"] and not shut)
		_set_standing(thing, shut)
	return opened


func _barrier(area: Rect2) -> Node3D:
	var mason := Mason.new()
	_hedge(mason, area)
	return mason.finish()


## Puts back every hedge and planter on the green.
func restore_green() -> void:
	for thing in _hedges + _planters:
		_set_standing(thing, true)


func cut_hedges(at: Vector2, radius: float) -> void:
	for thing in _hedges:
		if thing["standing"] and (thing["area"] as Rect2).grow(radius).has_point(at):
			_set_standing(thing, false)


## The standing planter this spot would hit, or -1.
func planter_at(at: Vector2, radius: float) -> int:
	for i in _planters.size():
		if _planters[i]["standing"] and (_planters[i]["area"] as Rect2).grow(radius).has_point(at):
			return i
	return -1


func break_planter(index: int) -> void:
	_set_standing(_planters[index], false)
	if _planters.all(func(thing: Dictionary) -> bool: return not thing["standing"]):
		for thing in _planters:
			_set_standing(thing, true)


func _set_standing(thing: Dictionary, standing: bool) -> void:
	if thing["standing"] == standing:
		return
	thing["standing"] = standing
	(thing["view"] as Node3D).visible = standing
	(thing["body"] as StaticBody3D).collision_layer = 1 if standing else 0
	_nav.block(thing["area"], Nav.Kind.LOW if standing else Nav.Kind.OPEN)
	terrain.set_shaded(thing["area"], BREAKABLE, standing)


func _stand(area: Rect2, height: float, kind: Nav.Kind) -> void:
	_nav.block(area, kind)
	add_child(_body(area, height))


func _body(area: Rect2, height: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(area.size.x, height, area.size.y)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	body.position = Vector3(area.get_center().x, height * 0.5, area.get_center().y)
	return body


func _clutter(rows: Array) -> void:
	var props := Props.new()
	for row: Array in rows:
		var name_: String = row[0]
		var at := Vector2(row[1], row[2])
		var turn := deg_to_rad(row[3])
		var low: float = row[4] if row.size() > 4 else 0.0
		props.add(name_, Vector3(at.x, low, at.y), turn, row[5] if row.size() > 5 else Color.TRANSPARENT)
		if low > 0.0:
			continue
		if Props.SOLID.has(name_):
			var size: Vector3 = Props.SOLID[name_]
			_nav.block(Props.area(name_, at, turn), Nav.Kind.TALL if name_ in Props.WALLS else Nav.Kind.LOW)
			var body := _body(Rect2(-size.x, -size.y, size.x * 2.0, size.y * 2.0), size.z)
			body.position += Vector3(at.x, 0, at.y)
			body.rotation.y = turn
			add_child(body)
			if size.x == size.y:
				terrain.shade_round(at, size.x, size.z)
			else:
				_shadow(Props.area(name_, at, turn), size.z)
		elif Props.LOOSE.has(name_):
			terrain.shade_round(at, Props.LOOSE[name_].x, Props.LOOSE[name_].y)
		if name_ == "raised_bed":
			for i in 5:
				_plants.add(["hosta", "daisies", "roses", "poppies", "fern"][(i + int(at.y)) % 5 if at.y > 0 else i], Vector3(at.x - 0.76 + i * 0.38, 0.26, at.y + 0.12 * (i % 2)), i, 0.7)
		if name_ == "flower_pot":
			_plants.add(["roses", "agave", "daisies"][absi(int(at.y)) % 3], Vector3(at.x, 0.3, at.y), turn, 0.75)
		if name_ == "barricade":
			terrain.light(at, 2.6, 0.5)
	for view in props.finish():
		add_child(view)


## The cars in the drives, nose to the road or to the house.
func _parked(cars: Array) -> Array:
	var rows := []
	for i in cars.size():
		var car: Array = cars[i]
		rows.append([DRIVES[i % DRIVES.size()], car[0], car[1], 90.0 if (car[0] < 0) == (i % 3 > 0) else -90.0, 0.0, CARS[car[2]]])
	return rows


func _slab(area: Rect2, bottom: float, height: float, colour: Color) -> void:
	var middle := area.get_center()
	_stone.box(Vector3(middle.x, bottom, middle.y), Vector3(area.size.x, height, area.size.y), colour)


func _flat(area: Rect2, height: float, colour: Color, kind := Terrain.Kind.LAWN) -> void:
	terrain.flat(area, height, kind, colour)


## The shadow of a block standing on this area.
func _shadow(area: Rect2, height: float) -> void:
	terrain.shade_box(area, height)


func _plant(id: String, at: Vector2, size := 1.0) -> void:
	_plants.add(id, Vector3(at.x, terrain.relief(at), at.y), _rng.randf() * TAU, size)


func _lay_ground() -> void:
	terrain.lay_hills(30.0, Color("b0754a"))
	# Mown in stripes. The association insists.
	terrain.lay_plan(LAWN[1], PAINT["road"], PAINT["walk"], PAINT["terrace"], 0.1, 2.0)
	for row: Array in map["paint"]:
		var area := _area(row)
		match row[4]:
			"garden":
				terrain.plan.tint_lawn(area, PAINT["garden"])
			"road":
				terrain.plan.pave(area, GroundPlan.Layer.ROAD)
				if maxf(area.size.x, area.size.y) > 20.0:
					_dashes(area)
			"walk":
				terrain.plan.pave(area, GroundPlan.Layer.SLABS)
			"drive":
				terrain.plan.pave(area, GroundPlan.Layer.SLABS)
				terrain.plan.shade_slabs(area, 0.62)
			"terrace":
				terrain.plan.pave(area, GroundPlan.Layer.BRICKS)
	# The van's forecourt opens onto the ring road.
	terrain.plan.pave(Rect2(-9, 30, 18, 1), GroundPlan.Layer.ROAD)
	terrain.plan.tint_lawn(_area(map["green"]), Color("84a154"))
	_road_south()
	for row: Array in map["houses"]:
		# Dug earth all around the house, for the flowers along its front.
		terrain.plan.pave(_area(row).grow(1.0), GroundPlan.Layer.SOIL)
	_wear_and_tear(TRAILS, DETAILS, map["trees"], ["grass", "grass_dry", "grass", "grass_tall"])

	for i in 900:
		var at := Vector2(_rng.randf_range(-half, half), _rng.randf_range(-half, half))
		if _is_lawn(at):
			_plant(["grass", "grass", "grass_dry", "grass", "grass_tall"][i % 5], at, _rng.randf_range(0.7, 1.15))
	for i in 260:
		# Scrub and stones on the orange dirt outside the walls.
		var at := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(half, half + 26)
		if maxf(absf(at.x), absf(at.y)) > half + 1.0:
			if i % 4 == 0:
				_stone.ball(Vector3(at.x, 0.1 + terrain.relief(at), at.y), Vector3(0.6, 0.35, 0.5) * _rng.randf_range(0.5, 1.6), Color("9c6a48"), 6, 4)
			else:
				_plant(["agave", "grass_dry", "grass_dry", "grass_blue"][i % 4], at, _rng.randf_range(1.0, 1.7))


## The van's road, on through the gate and out of the map.
func _road_south() -> void:
	terrain.plan.pave(Rect2(-4, half - 1.0, 8, 10), GroundPlan.Layer.ROAD)
	terrain.flat(Rect2(-8, half, 16, 30), 0.0, Terrain.Kind.PLANNED, Color.WHITE)


## What ten years without the association's permission do to a place: trails, stains, leaves under the
## trees, and weeds along every path. Its own dice, so that nothing else on the map moves.
func _wear_and_tear(trails: Array, details: Array, trees: Array, weeds: Array[String]) -> void:
	for points: Array in trails:
		terrain.trail(points, 1.3)
	for row: Array in details:
		terrain.detail(row[0], Vector2(row[1], row[2]), row[3], deg_to_rad(row[4]))
	var dice := RandomNumberGenerator.new()
	dice.seed = 2046
	for row: Array in trees:
		for i in 3:
			terrain.detail(Terrain.Detail.LEAVES, Vector2(row[0], row[1]) + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.8, 2.8), dice.randf_range(1.8, 2.8), dice.randf() * TAU)
	for row: Array in map["paint"]:
		if row[4] in ["lawn", "garden", "tiles"]:
			continue
		var area := _area(row).grow(0.28)
		var round_it := (area.size.x + area.size.y) * 2.0
		for i in int(round_it / 2.2):
			var along := dice.randf() * round_it
			var wide := area.size.x
			var high := area.size.y
			var at := area.position
			if along < wide:
				at += Vector2(along, 0)
			elif along < wide + high:
				at += Vector2(wide, along - wide)
			elif along < wide * 2.0 + high:
				at += Vector2(along - wide - high, high)
			else:
				at += Vector2(0, along - wide * 2.0 - high)
			if _is_lawn(at, 0.15) and maxf(absf(at.x), absf(at.y)) < half - 1.0:
				_plants.add(weeds[i % weeds.size()], Vector3(at.x, 0, at.y), dice.randf() * TAU, dice.randf_range(0.4, 0.75))


func _is_lawn(at: Vector2, clear := 0.3) -> bool:
	for row: Array in map["paint"]:
		if row[4] != "lawn" and _area(row).grow(clear).has_point(at):
			return false
	return not _area(map["green"]).has_point(at) and at.distance_to(Vector2(map["pond"][0], map["pond"][1])) > float(map["pond"][2]) + 1.0


## Small things behind each house: a grill or a paddling pool, chairs and a washing line. None of them block.
func _garden(row: Array) -> void:
	var house := _area(row)
	var out := 1.0 if row[5] == "east" else -1.0
	var x := house.end.x + 3.0 if house.position.x > 0.0 else house.position.x - 3.0
	var z := house.get_center().y
	terrain.plan.pave(Rect2(x - 2.0, z + 6.0, 4.0, 3.0).grow(0.25), GroundPlan.Layer.BRICKS)
	for i in 2:
		var seat := Vector3(x - 1.0 + i * 2.0, 0.04, z + 7.5)
		# A garden chair: slats, arms and a round back that leans.
		var paint := Color([Color("e8e2d2"), Color("5f8a8c")][i], Mason.WOOD)
		var way := 0.3 * out
		var basis := Basis(Vector3.UP, way)
		for k in 4:
			_stone.box(seat + basis * Vector3(0, 0.3, 0.3 - k * 0.2), Vector3(0.66, 0.05, 0.16), paint, way)
			_stone.box(seat + basis * Vector3(-0.27 + k * 0.18, 0.34 + 0.02, -0.42), Vector3(0.15, 0.62 - 0.1 * absf(k - 1.5), 0.05), paint, way)
		for side: float in [-1.0, 1.0]:
			_stone.rounded(seat + basis * Vector3(side * 0.4, 0.52, 0.0), Vector3(0.15, 0.05, 0.85), 0.06, paint, way)
			for end: float in [-0.35, 0.35]:
				_stone.box(seat + basis * Vector3(side * 0.4, 0, end), Vector3(0.07, 0.52, 0.07), paint.darkened(0.1), way)
	for i in 26:
		var spot := Vector2(x + _rng.randf_range(-1.2, 7.5) * signf(house.position.x), z + _rng.randf_range(-15, 15))
		_plant(["grass_tall", "hosta", "daisies", "grass", "fern", "poppies"][i % 6], spot, _rng.randf_range(0.8, 1.15))
	# A bed along the front of the house, open at the door.
	var front := house.position.x - 0.5 if house.position.x > 0.0 else house.end.x + 0.5
	for i in 11:
		var along := i - 5.0
		if absf(along) > 1.5:
			_plant(["roses", "hosta", "fern"][i % 3], Vector2(front, z + along), _rng.randf_range(0.85, 1.05))


func _street() -> void:
	# Lamps along the ring road, mailboxes in front of the houses, bunting over the terrace.
	for side: float in [-1.0, 1.0]:
		for z: float in [-26.0, -9.0, 9.0, 26.0]:
			_lamp(Vector2(side * 31.5, z))
		for x: float in [-14.0, 14.0]:
			_lamp(Vector2(x, side * 31.5))
	for row: Array in map["houses"]:
		var house := _area(row)
		var x := house.position.x - 1.6 if house.position.x > 0.0 else house.end.x + 1.6
		var box := Vector3(x, 1.0, house.get_center().y + 2.0)
		var tin := Color(Color("4f5a68"), Mason.METAL)
		_stone.box(box - Vector3(0, 1.0, 0), Vector3(0.12, 1.0, 0.12), Color(Color("8a7258"), Mason.WOOD))
		_stone.box(box, Vector3(0.34, 0.18, 0.6), tin)
		_stone.barrel(box + Vector3(0, 0.18, -0.3), box + Vector3(0, 0.18, 0.3), 0.17, 0.17, tin)
		_stone.box(box + Vector3(0.2, 0.1, 0.1), Vector3(0.03, 0.3, 0.12), Color("c4472f"))
	var hall := _area(map["clubhouse"])
	for i in 40:
		var x := lerpf(hall.position.x, hall.end.x, (i + 0.5) / 40.0)
		var drop := 3.0 - 0.45 * absf(sin(i / 40.0 * PI * 4.0))
		_stone.tri(Vector3(x - 0.3, drop, hall.end.y + 1.1), Vector3(x + 0.3, drop, hall.end.y + 1.1), Vector3(x, drop - 0.55, hall.end.y + 1.1),
			[Color("8f5a48"), Color("efe3c6"), Color("5f8a8c")][i % 3])


func _lamp(at: Vector2) -> void:
	# Cast iron, with a swan neck that holds the lantern over the path.
	var iron := Color(Color("41434f"), Mason.METAL)
	var foot := Vector3(at.x, 0, at.y)
	_stone.lathe(foot, [Vector2(0.3, 0), Vector2(0.3, 0.12), Vector2(0.17, 0.24), Vector2(0.2, 0.5), Vector2(0.12, 0.62), Vector2(0.08, 1.2), Vector2(0.065, 2.6), Vector2(0.12, 2.68), Vector2(0.06, 2.76)], iron, 8)
	var neck: Array[Vector3] = []
	for i in 9:
		var bow := PI * i / 8.0
		neck.append(foot + Vector3(0, 3.2 + 0.42 * sin(bow), 0.32 - 0.32 * cos(bow)) + Vector3(0, -0.5 * maxf(0.0, 1.0 - i / 2.0), 0))
	_stone.tube(neck, 0.06, 0.035, iron, 6)
	var lamp := foot + Vector3(0, 2.72, 0.64)
	_stone.lathe(lamp, [Vector2(0.2, 0.34), Vector2(0.17, 0.42), Vector2(0.05, 0.54)], iron, 10)
	_light.ball(lamp + Vector3(0, 0.12, 0), Vector3(0.3, 0.3, 0.3), GLOW, 10, 7)
	terrain.light(at, 5.0, 1.0)
	terrain.shade_round(at, 0.1, 3.4)


func _dashes(area: Rect2) -> void:
	var middle := area.get_center()
	var wide := area.size.x > area.size.y
	for i in range(1, int(maxf(area.size.x, area.size.y) / 4.0)):
		var along := i * 4.0 - 1.0
		_flat(Rect2(area.position.x + along, middle.y - 0.1, 1.8, 0.2) if wide
			else Rect2(middle.x - 0.1, area.position.y + along, 0.2, 1.8), 0.045, Color("d9c98a"), Terrain.Kind.ROAD_PAINT)


## A garden wall with a round coping and a pier every few metres.
func _coped_wall(area: Rect2, height: float, colour: Color, cap: Color) -> void:
	_slab(area, 0, height, colour)
	_slab(area.grow(0.05), 0, 0.35, cap.darkened(0.15))
	var wide := area.size.x > area.size.y
	var long := maxf(area.size.x, area.size.y)
	var half := minf(area.size.x, area.size.y) * 0.5
	var middle := Vector3(area.get_center().x, 0, area.get_center().y)
	var along := Vector3.RIGHT if wide else Vector3.BACK
	_slab(area.grow(0.12), height, 0.08, cap)
	_stone.barrel(middle - along * (long * 0.5 + 0.1) + Vector3.UP * (height + 0.08), middle + along * (long * 0.5 + 0.1) + Vector3.UP * (height + 0.08), half + 0.1, 0.2, cap)
	var count := maxi(1, roundi(long / 6.0))
	for i in count + 1:
		var at := middle + along * (i / float(count) - 0.5) * (long - half * 2.0)
		_stone.box(at, Vector3.ONE * (half * 2.0 + 0.16) * Vector3(1, 0, 1) + Vector3.UP * (height + 0.25), colour)
		_stone.lathe(at + Vector3.UP * (height + 0.25), [Vector2(half + 0.24, 0), Vector2(half + 0.24, 0.1), Vector2(half + 0.05, 0.2), Vector2(0.1, 0.32), Vector2(0.01, 0.34)], cap, 12)


## Glass in a wall that faces the camera, with an arch on top, a stone rim and bars.
func _arched_window(at: Vector3, size: Vector2, lit: bool, trim: Color, tint := GLOW) -> void:
	var glass := Color(tint, Mason.GLASS_LIT if lit else Mason.GLASS)
	var half := size.x * 0.5
	var top := at + Vector3(0, size.y, 0)
	_stone.plate(at + Vector3(0, size.y * 0.5, 0.03), Vector3.BACK, size, glass)
	_stone.arch(top + Vector3(0, 0, 0.03), Vector3.BACK, half, glass)
	_stone.arch_rim(top, Vector3.BACK, half, 0.16, 0.14, trim)
	for side: float in [-1.0, 1.0]:
		_stone.box(at + Vector3(side * (half + 0.08), 0, 0), Vector3(0.16, size.y, 0.28), trim)
	_stone.box(at + Vector3(0, -0.14, 0.06), Vector3(size.x + 0.5, 0.14, 0.4), trim)
	_stone.box(top + Vector3(0, half + 0.02, 0.06), Vector3(0.2, 0.28, 0.24), trim)
	var bar := Color("e9e2d0")
	_stone.box(at + Vector3(0, 0, 0.04), Vector3(0.06, size.y + half - 0.03, 0.08), bar)
	_stone.box(top + Vector3(0, -0.03, 0.04), Vector3(size.x, 0.06, 0.08), bar)
	_stone.box(at + Vector3(0, size.y * 0.5, 0.04), Vector3(size.x, 0.05, 0.08), bar)
	if lit:
		terrain.light(Vector2(at.x, at.z + 1.0), 2.8, 0.55)


## A column with a foot and a head. `height` includes both.
func _pillar(at: Vector3, radius: float, height: float, colour: Color) -> void:
	_stone.box(at, Vector3(radius * 2.7, 0.12, radius * 2.7), colour)
	_stone.lathe(at, [Vector2(radius * 1.3, 0.12), Vector2(radius * 1.35, 0.2), Vector2(radius * 1.02, 0.3), Vector2(radius, 0.4),
		Vector2(radius * 0.98, height * 0.45), Vector2(radius * 0.84, height - 0.34), Vector2(radius * 1.0, height - 0.3), Vector2(radius * 0.88, height - 0.24), Vector2(radius * 1.25, height - 0.12)], colour, 14)
	_stone.box(at + Vector3(0, height - 0.12, 0), Vector3(radius * 2.7, 0.12, radius * 2.7), colour)


## A patch of ivy on a wall that faces the camera.
func _ivy(at: Vector3, size: Vector2) -> void:
	for layer in 2:
		_stone.plate(at + Vector3(0.1 * layer, 0.08 * layer, 0.05 + 0.07 * layer), Vector3.BACK, size * (1.0 - 0.12 * layer), Color(Color("4d6e35").lightened(0.1 * layer), Mason.LEAF))


## Standing seams of a metal roof, on its two long slopes.
func _seams(area: Rect2, bottom: float, height: float, colour: Color) -> void:
	var wide := area.size.x > area.size.y
	var short := minf(area.size.x, area.size.y)
	var long := maxf(area.size.x, area.size.y)
	var middle := area.get_center()
	for i in range(1, int(long)):
		var along := i - long * 0.5
		# Near the ends the seam meets the hip, so it starts lower.
		var reach := minf(1.0, (long * 0.5 - absf(along)) / (short * 0.5))
		for side: float in [-1.0, 1.0]:
			var low := Vector2(along, side * short * 0.5)
			var high := Vector2(along, side * short * 0.5 * (1.0 - reach))
			if not wide:
				low = Vector2(low.y, low.x)
				high = Vector2(high.y, high.x)
			var a := Vector3(middle.x + low.x, bottom + 0.03, middle.y + low.y)
			var b := Vector3(middle.x + high.x, bottom + height * reach + 0.03, middle.y + high.y)
			var w := Vector3(0.05, 0, 0) if wide else Vector3(0, 0, 0.05)
			_stone.quad(a - w, b - w, b + w, a + w, colour.lightened(0.14))


func _clubhouse(area: Rect2) -> void:
	_stand(area, 4.0, Nav.Kind.TALL)
	var stucco := Color(Color("ecdcbc"), Mason.PLASTER)
	var tin := Color(Color("5f8a8c"), Mason.METAL)
	var trim := Color(Color("f3ecdb"), Mason.STONE)
	_slab(area, 0, 3.2, stucco)
	_slab(area.grow(0.08), 0, 0.5, Color(Color("b98d6c"), Mason.BRICK))
	_slab(area.grow(0.12), 3.0, 0.2, trim)
	_shadow(area, 3.6)
	_stone.roof(area.grow(0.7), 3.2, 1.6, tin)
	_seams(area.grow(0.7), 3.2, 1.6, tin)
	# A bell tower with a little dome on the ridge. Nobody has rung it since the vote.
	var ridge := Vector3(area.get_center().x, 4.5, area.get_center().y)
	_stone.box(ridge, Vector3(1.5, 0.7, 1.5), stucco)
	_stone.box(ridge + Vector3(0, 0.7, 0), Vector3(1.75, 0.1, 1.75), trim)
	_stone.lathe(ridge + Vector3(0, 0.8, 0), [Vector2(0.84, 0), Vector2(0.8, 0.25), Vector2(0.62, 0.55), Vector2(0.3, 0.76), Vector2(0.07, 0.85), Vector2(0.05, 1.2), Vector2(0.01, 1.3)], Color(Color("b5723f"), Mason.METAL), 14)
	# The porch: round columns, arched doors and a curved roof over the middle.
	for i in 7:
		var x := lerpf(area.position.x + 1.0, area.end.x - 1.0, i / 6.0)
		_pillar(Vector3(x, 0, area.end.y + 0.5), 0.24, 3.1, trim)
		if i < 6:
			var wide := (area.size.x - 2.0) / 6.0
			_arched_window(Vector3(x + wide * 0.5, 0.35, area.end.y), Vector2(minf(1.9, wide - 1.0), 1.55), true, trim)
			terrain.light(Vector2(x + wide * 0.5, area.end.y + 1.2), 3.4, 0.5)
	_stone.box(Vector3(area.get_center().x, 3.0, area.end.y + 0.5), Vector3(area.size.x - 1.2, 0.24, 0.5), trim)
	var door := Vector3(area.get_center().x, 3.2, area.end.y - 1.2)
	_stone.barrel(door, door + Vector3(0, 0, 2.3), 2.2, 1.15, tin, 10)
	_stone.arch(door + Vector3(0, 0.02, 2.33), Vector3.BACK, 1.0, Color(GLOW, Mason.GLASS_LIT))
	_stone.arch_rim(door + Vector3(0, 0, 2.3), Vector3.BACK, 1.0, 0.16, 0.06, trim)


func _gatehouse(area: Rect2) -> void:
	_stand(area, 3.0, Nav.Kind.TALL)
	_shadow(area, 3.0)
	var brick := Color(Color("b07a5c"), Mason.BRICK)
	var trim := Color(Color("e2d5bb"), Mason.STONE)
	var tin := Color(Color("8f5a48"), Mason.METAL)
	_slab(area, 0, 2.6, brick)
	_slab(area.grow(0.07), 0, 0.35, trim)
	_slab(area.grow(0.1), 2.45, 0.15, trim)
	_stone.roof(area.grow(0.6), 2.6, 1.2, tin)
	_seams(area.grow(0.6), 2.6, 1.2, tin)
	_stone.lathe(Vector3(area.get_center().x, 3.65, area.get_center().y), [Vector2(0.3, 0), Vector2(0.24, 0.2), Vector2(0.06, 0.3), Vector2(0.14, 0.45), Vector2(0.01, 0.6)], tin, 10)
	_arched_window(Vector3(area.get_center().x, 0.8, area.end.y), Vector2(minf(1.6, area.size.x - 1.4), 0.9), true, trim)
	_stone.plate(Vector3(area.position.x - 0.02, 1.55, area.get_center().y), Vector3.LEFT, Vector2(2.0, 1.0), Color(GLOW, Mason.GLASS_LIT))
	_stone.box(Vector3(area.position.x - 0.1, 0.95, area.get_center().y), Vector3(0.4, 0.1, 2.3), trim)


func _gate(area: Rect2) -> void:
	_stand(area, 1.2, Nav.Kind.LOW)
	var trim := Color(Color("ddcfb4"), Mason.STONE)
	for x: float in [area.position.x - 0.6, area.end.x + 0.6]:
		var foot := Vector3(x, 0, area.get_center().y)
		_stone.box(foot, Vector3(1.4, 3.2, 1.4), Color(Color("b07a5c"), Mason.BRICK))
		_stone.box(foot, Vector3(1.56, 0.45, 1.56), trim)
		_stone.box(foot + Vector3(0, 3.0, 0), Vector3(1.64, 0.22, 1.64), trim)
		_stone.lathe(foot + Vector3(0, 3.22, 0), [Vector2(0.72, 0), Vector2(0.6, 0.12), Vector2(0.3, 0.2), Vector2(0.24, 0.34)], trim, 14)
		_shadow(Rect2(x - 0.7, area.get_center().y - 0.7, 1.4, 1.4), 3.4)
		terrain.light(Vector2(x, area.get_center().y - 1.0), 4.5, 0.8)
		_light.ball(Vector3(x, 3.85, area.get_center().y), Vector3.ONE * 0.36, GLOW, 12, 8)


func _fence(area: Rect2) -> void:
	var middle := area.get_center().y
	var wood := Color(Color("b58a5c"), Mason.WOOD)
	_shadow(Rect2(area.position.x, middle - 0.05, area.size.x, 0.1), 1.2)
	for y: float in [0.3, 0.85]:
		_stone.box(Vector3(area.get_center().x, y, middle - 0.08), Vector3(area.size.x, 0.1, 0.07), wood.darkened(0.2))
	for i in int(area.size.x / 0.5):
		# Every board leans a little and ends in a round head.
		var at := Vector3(area.position.x + 0.25 + i * 0.5, 0, middle)
		var tall := 1.02 + 0.1 * Mason.wobble(at.x * 1.7 + middle)
		var tone := wood.lightened(0.12 * absf(Mason.wobble(at.x + middle * 3.0)))
		_stone.box(at, Vector3(0.4, tall, 0.07), tone)
		for side: float in [0.036, -0.036]:
			_stone.arch(at + Vector3(0, tall, side), Vector3.BACK * signf(side), 0.2, tone, 5)
		if i % 5 == 0:
			_stone.box(at + Vector3(-0.25, 0, -0.1), Vector3(0.14, 1.3, 0.14), wood.darkened(0.3))


func _hedge(mason: Mason, area: Rect2) -> void:
	mason.hedge(area, 1.2, HEDGE.lightened(0.08))


func _tree(at: Vector2) -> void:
	_stand(Rect2(at - Vector2.ONE * 0.5, Vector2.ONE), 3.0, Nav.Kind.LOW)
	var base := Vector3(at.x, 0, at.y)
	var bark := Color(Color("7a604a"), Mason.BARK)
	_stone.lathe(base, [Vector2(0.62, 0), Vector2(0.42, 0.25), Vector2(0.32, 0.9), Vector2(0.28, 1.7), Vector2(0.34, 2.2)], bark, 9)
	# Live oaks: wide, low and a little untidy.
	var leaf := Color(Color("5f7a42"), Mason.LEAF)
	for blob: Array in [[0, 3.1, 0, 1.5], [1.35, 2.7, 0.55, 1.1], [-1.4, 2.8, -0.35, 1.2], [0.2, 2.8, -1.35, 1.05], [-0.5, 2.65, 1.15, 0.95]]:
		var tip := base + Vector3(blob[0], blob[1], blob[2])
		if absf(blob[0]) + absf(blob[2]) > 0.1:
			var limb: Array[Vector3] = [base + Vector3(0, 1.5, 0), base + Vector3(blob[0] * 0.35, 2.05, blob[2] * 0.35), tip - Vector3(0, 0.2, 0)]
			_stone.tube(limb, 0.2, 0.08, bark, 6)
		_stone.bush(tip, Vector3(blob[3], blob[3] * 0.62, blob[3]), leaf.lightened(0.07 * (blob[1] - 2.6) * 2.0 + 0.1 * Mason.wobble(at.x + blob[0])), 11, 6)
		terrain.shade_round(at + Vector2(blob[0], blob[2]), blob[3] * 0.85, blob[1] + 0.3, blob[1] - 0.5)
	terrain.shade_round(at, 0.35, 2.4)


func _prickly_pear(at: Vector2) -> void:
	_stand(Rect2(at - Vector2.ONE * 0.5, Vector2.ONE), 1.0, Nav.Kind.LOW)
	var base := Vector3(at.x, 0, at.y)
	for pad: Array in [[0, 0.5, 0, 0.55], [0.5, 1.05, 0.05, 0.42], [-0.45, 1.1, 0, 0.45], [0.05, 1.45, 0.05, 0.36]]:
		_stone.ball(base + Vector3(pad[0], pad[1], pad[2]), Vector3(pad[3], pad[3] * 1.2, 0.18), Color(Color("5f9160"), Mason.LEAF), 8, 5)
	terrain.shade_round(at, 0.5, 1.7)
	for fruit: Array in [[0.55, 1.6], [-0.5, 1.68], [0.05, 1.92]]:
		_stone.ball(base + Vector3(fruit[0], fruit[1], 0.05), Vector3.ONE * 0.13, Color("c2447a"), 6, 4)


func _pond(at: Vector2, radius: float) -> void:
	for i in 28:
		var spot := at + Vector2.from_angle(i * TAU / 28.0) * (radius + _rng.randf_range(0.9, 1.4))
		_plant(["grass_tall", "fern", "grass_blue", "grass_tall", "hosta", "grass_blue"][i % 6], spot, _rng.randf_range(0.8, 1.1))
	var reach := floori(radius)
	for y in range(-reach, reach):
		var width := floorf(sqrt(radius * radius - (y + 0.5) ** 2))
		var row := Rect2(at.x - width, at.y + y, width * 2.0, 1)
		_stand(row, 1.0, Nav.Kind.LOW)
	# The basin is its own mesh, hidden from the camera under the water.
	var basin := Mason.new()
	basin.column(Vector3(at.x, 0, at.y), radius + 0.5, radius + 0.3, 0.12, Color("b3a894"), 40)
	var rim := basin.finish()
	rim.layers = Pond.GROUND_LAYER
	add_child(rim)
	add_child(Pond.new(at, radius - 0.1))
	terrain.set_pond(at, radius)
	terrain.shade_round(at, 0.5, 2.4)
	_centrepiece(Vector3(at.x, 0.1, at.y))


## What stands in the middle of the pond. Here a fountain of two bowls.
func _centrepiece(base: Vector3) -> void:
	var stone := Color(Color("d6c9b0"), Mason.STONE)
	_stone.lathe(base, [Vector2(1.5, 0), Vector2(1.5, 0.2), Vector2(1.25, 0.32), Vector2(0.5, 0.5), Vector2(0.32, 0.8), Vector2(0.4, 1.0), Vector2(1.15, 1.25), Vector2(1.3, 1.4), Vector2(1.2, 1.42), Vector2(0.3, 1.25)], stone, 18)
	_stone.lathe(base + Vector3(0, 1.25, 0), [Vector2(0.24, 0), Vector2(0.16, 0.4), Vector2(0.24, 0.6), Vector2(0.62, 0.78), Vector2(0.7, 0.88), Vector2(0.62, 0.9), Vector2(0.15, 0.8), Vector2(0.14, 1.0), Vector2(0.01, 1.15)], stone, 14)
	for bowl: Array in [[1.36, 1.14], [2.08, 0.56]]:
		_stone.column(base + Vector3(0, bowl[0], 0), bowl[1], bowl[1], 0.01, Color(Color("5fa9bd"), Mason.METAL), 14)


func _tower(at: Vector2) -> void:
	var steel := Color(Color("8a8f99"), Mason.METAL)
	var shell := Color(Color("dfe3e2"), Mason.METAL)
	var middle := Vector3(at.x, 0, at.y)
	for i in 4:
		var one := Vector3(1, 0, 1).rotated(Vector3.UP, i * PI / 2.0)
		var two := Vector3(1, 0, 1).rotated(Vector3.UP, (i + 1) * PI / 2.0)
		var leg: Array[Vector3] = [middle + one * 2.5, middle + one * 1.9 + Vector3.UP * 7.3]
		_stone.tube(leg, 0.2, 0.16, steel, 6)
		for brace: Array in [[one, two, 0.3, 3.4], [two, one, 0.3, 3.4], [one, two, 3.6, 6.8], [two, one, 3.6, 6.8]]:
			var bar: Array[Vector3] = [middle + brace[0] * (2.5 - 0.08 * brace[2]) + Vector3.UP * brace[2], middle + brace[1] * (2.5 - 0.08 * brace[3]) + Vector3.UP * brace[3]]
			_stone.tube(bar, 0.05, 0.05, steel, 4)
	_stone.column(middle, 0.3, 0.3, 7.0, steel, 8)
	_stone.lathe(middle, [Vector2(0.3, 6.2), Vector2(1.6, 6.5), Vector2(2.8, 6.95), Vector2(3.38, 7.5), Vector2(3.4, 9.9)], shell, 20)
	_stone.lathe(middle, [Vector2(3.75, 7.35), Vector2(3.75, 7.5), Vector2(3.4, 7.5)], steel, 20)
	_stone.lathe(middle, [Vector2(3.55, 9.9), Vector2(3.5, 10.05), Vector2(2.9, 10.6), Vector2(1.7, 11.1), Vector2(0.4, 11.35), Vector2(0.25, 11.7), Vector2(0.01, 11.8)], Color(Color("b5605a"), Mason.METAL), 20)
	var points: Array[Vector3] = []
	for i in 10:
		var size := 1.25 if i % 2 == 0 else 0.5
		points.append(Vector3(at.x + sin(TAU * i / 10) * size, 8.5 + cos(TAU * i / 10) * size, at.y + 3.45))
	for i in 10:
		_stone.tri(Vector3(at.x, 8.5, at.y + 3.45), points[i], points[(i + 1) % 10], Color("4c6f9c"))


func _sign(at: Vector2, text: String) -> void:
	_stand(Rect2(at - Vector2(1.5, 0.5), Vector2(3, 1)), 1.5, Nav.Kind.LOW)
	var base := Vector3(at.x, 0, at.y)
	for x: float in [-1.3, 1.3]:
		_stone.box(base + Vector3(x, 0, -0.1), Vector3(0.18, 2.6, 0.16), Color(Color("8a7258"), Mason.WOOD))
		_stone.ball(base + Vector3(x, 2.68, -0.1), Vector3.ONE * 0.13, Color(Color("c9a25a"), Mason.METAL), 8, 5)
	_stone.box(base + Vector3(0, 0.72, 0), Vector3(3.56, 1.8, 0.1), Color(Color("d9cfae"), Mason.PLASTER))
	_stone.box(base + Vector3(0, 0.8, 0), Vector3(3.4, 1.64, 0.16), Color(Color("356450"), Mason.PLASTER))
	_stone.barrel(base + Vector3(0, 2.44, -0.08), base + Vector3(0, 2.44, 0.08), 1.1, 0.34, Color(Color("356450"), Mason.PLASTER), 10)
	_shadow(Rect2(at - Vector2(1.7, 0.08), Vector2(3.4, 0.16)), 2.2)
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.0052
	label.outline_size = 8
	label.position = base + Vector3(0, 1.65, 0.12)
	label.modulate = Color("f6ecd0")
	add_child(label)


func _planter(area: Rect2) -> MeshInstance3D:
	var mason := Mason.new()
	var middle := Vector3(area.get_center().x, 0, area.get_center().y)
	mason.rounded(middle, Vector3(2.0, 0.8, 2.0), 0.35, Color(Color("cbbfa8"), Mason.STONE))
	mason.rounded(middle + Vector3(0, 0.74, 0), Vector3(2.24, 0.2, 2.24), 0.42, Color(Color("e2d8c2"), Mason.STONE))
	for i in 7:
		var spot := Vector2.from_angle(TAU * i / 6.0) * (0.0 if i == 6 else 0.62)
		mason.bush(middle + Vector3(spot.x, 1.05, spot.y), Vector3(0.45, 0.34, 0.45), Color(Color("5d8748"), Mason.LEAF), 7, 4)
		mason.ball(middle + Vector3(spot.x, 1.33, spot.y), Vector3.ONE * 0.16, [Color("5470c0"), Color("f2f0ea"), Color("c2447a")][i % 3], 6, 4)
	return mason.finish()


static func _area(row: Variant) -> Rect2:
	return Rect2(row[0], row[1], row[2] - row[0], row[3] - row[1])
