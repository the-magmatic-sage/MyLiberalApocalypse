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
const HOUSES := {"cream": Color("dcc89c"), "sand": Color("d3b88c"), "rose": Color("d8bfa0")}
const ROOFS := {"cream": Color("8f5a48"), "sand": Color("5f8a8c"), "rose": Color("8f5a48")}
## Height of the shadow of things that can break.
const BREAKABLE := 1.1
const CARS := {"teal": Color("3d8f92"), "cream": Color("e4dcc4"), "plum": Color("7a4a78")}
const HEDGE := Color("47703a", 0.5)  # 0.5 is Mason.LEAF
const GLOW := Color("ffc46a")
## How far over white lamps and windows shine. Everything over white blooms.
const LIT := 2.2
const SURFACES := {
	"road": Terrain.Kind.ASPHALT, "walk": Terrain.Kind.SLABS, "drive": Terrain.Kind.SLABS,
	"terrace": Terrain.Kind.BRICKS, "garden": Terrain.Kind.LAWN,
}

var id := ""
var map: Dictionary
var half := 30.0
var terrain: Terrain

var _nav: Nav
var _stone := Mason.new()
var _light := Mason.new()
var _rng := RandomNumberGenerator.new()
## Things Larry can break: area on the ground, its body and its look.
var _hedges: Array[Dictionary] = []
var _planters: Array[Dictionary] = []


func _init(new_id: String, nav: Nav) -> void:
	id = new_id
	map = Db.row("maps", id)
	half = float(map["half"])
	terrain = Terrain.new(half)
	_nav = nav


func _ready() -> void:
	_rng.seed = 2045  # The same weeds every time.
	_lay_ground()
	for row: Array in map["houses"]:
		_house(row)
	_clubhouse(_area(map["clubhouse"]))
	_gatehouse(_area(map["gatehouse"]))
	for row: Array in map["walls"]:
		var area := _area(row)
		_stand(area, 2.2, Nav.Kind.TALL)
		_shadow(area, 2.2)
		_slab(area, 0, 2.0, WALL)
		_slab(area.grow(0.12), 2.0, 0.2, WALL.darkened(0.25))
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
	for row: Array in map["cars"]:
		_car(Vector2(row[0], row[1]), CARS[row[2]])
	for row: Array in map["houses"]:
		_garden(row)
	_street()
	_pond(Vector2(map["pond"][0], map["pond"][1]), float(map["pond"][2]))
	_tower(Vector2(map["tower"][0], map["tower"][1]))
	for row: Array in map["signs"]:
		_sign(Vector2(row[0], row[1]), row[2])
	_clutter(Clutter.PLACES.get(id, []))
	add_child(_stone.finish())
	add_child(_light.finish(true, LIT))
	terrain.seal()
	for row: Array in map["lawn_hedges"]:
		var area := _area(row)
		var mason := Mason.new()
		_hedge(mason, area)
		_hedges.append({"area": area, "standing": false, "body": _body(area, 1.2), "view": mason.finish()})
	for row: Array in map["planters"]:
		var area := Rect2(row[0] - 1.0, row[1] - 1.0, 2, 2)
		_planters.append({"area": area, "standing": false, "body": _body(area, 1.1), "view": _planter(area)})
	for thing in _hedges + _planters:
		terrain.shade_box(thing["area"], BREAKABLE)
	terrain.finish()
	add_child(terrain)
	for thing in _hedges + _planters:
		add_child(thing["body"])
		add_child(thing["view"])
	restore_green()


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
		props.add(name_, Vector3(at.x, low, at.y), turn)
		if low > 0.0:
			continue
		if Props.SOLID.has(name_):
			var size: Vector3 = Props.SOLID[name_]
			_nav.block(Props.area(name_, at, turn), Nav.Kind.LOW)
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
		if name_ == "barricade":
			terrain.light(at, 2.6, 0.5)
	for view in props.finish():
		add_child(view)


func _slab(area: Rect2, bottom: float, height: float, colour: Color) -> void:
	var middle := area.get_center()
	_stone.box(Vector3(middle.x, bottom, middle.y), Vector3(area.size.x, height, area.size.y), colour)


func _flat(area: Rect2, height: float, colour: Color, kind := Terrain.Kind.LAWN) -> void:
	terrain.flat(area, height, kind, colour)


## The shadow of a block standing on this area.
func _shadow(area: Rect2, height: float) -> void:
	terrain.shade_box(area, height)


func _tuft(at: Vector2, tint: Color, size := 1.0) -> void:
	var colour := Color(tint, Mason.LEAF)
	var low := terrain.relief(at)
	for i in 3:
		var lean := Vector2.from_angle(_rng.randf() * TAU) * 0.16 * size
		_stone.tri(Vector3(at.x - 0.09 * size, low, at.y), Vector3(at.x + lean.x, low + 0.38 * size, at.y + lean.y), Vector3(at.x + 0.09 * size, low, at.y), colour.lightened(0.1 * i))


func _lay_ground() -> void:
	terrain.lay_hills(30.0, Color("b0754a"))
	# Mown in stripes. The association insists.
	for i in range(int(-half), int(half), 2):
		_flat(Rect2(i, -half, 2, half * 2), 0.0, LAWN[posmod(i >> 1, 2)])
	for row: Array in map["paint"]:
		if row[4] == "lawn":
			continue
		var area := _area(row)
		var height: float = {"garden": 0.01, "walk": 0.03, "drive": 0.04, "road": 0.02, "terrace": 0.03}[row[4]]
		_flat(area, height, PAINT[row[4]], SURFACES[row[4]])
		if row[4] != "garden":
			terrain.wear(area)
		if row[4] == "road" and maxf(area.size.x, area.size.y) > 20.0:
			_dashes(area)
	var green := _area(map["green"])
	for i in int(green.size.y / 2.0):
		_flat(Rect2(green.position.x, green.position.y + i * 2, green.size.x, 2), 0.015, Color("78964c") if i % 2 == 0 else Color("84a154"))


	for i in 900:
		var at := Vector2(_rng.randf_range(-half, half), _rng.randf_range(-half, half))
		if _is_lawn(at):
			_tuft(at, Color("a39a58") if i % 3 else Color("6f7f3e"), _rng.randf_range(0.7, 1.4))
	for i in 260:
		# Scrub and stones on the orange dirt outside the walls.
		var at := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(half, half + 26)
		if maxf(absf(at.x), absf(at.y)) > half + 1.0:
			if i % 4 == 0:
				_stone.ball(Vector3(at.x, 0.1 + terrain.relief(at), at.y), Vector3(0.6, 0.35, 0.5) * _rng.randf_range(0.5, 1.6), Color("9c6a48"), 6, 4)
			else:
				_tuft(at, Color("8d8a4c"), 1.8)


func _is_lawn(at: Vector2) -> bool:
	for row: Array in map["paint"]:
		if row[4] != "lawn" and _area(row).grow(0.3).has_point(at):
			return false
	return not _area(map["green"]).has_point(at) and at.distance_to(Vector2(map["pond"][0], map["pond"][1])) > float(map["pond"][2]) + 1.0


## Small things behind each house: a grill or a paddling pool, chairs and a washing line. None of them block.
func _garden(row: Array) -> void:
	var house := _area(row)
	var out := 1.0 if row[5] == "east" else -1.0
	var x := house.end.x + 3.0 if house.position.x > 0.0 else house.position.x - 3.0
	var z := house.get_center().y
	_flat(Rect2(x - 2.0, z + 6.0, 4.0, 3.0), 0.03, Color("b98d6c"), Terrain.Kind.BRICKS)
	for i in 2:
		var seat := Vector3(x - 1.0 + i * 2.0, 0.04, z + 7.5)
		_stone.box(seat, Vector3(0.7, 0.35, 0.9), [Color("e8e2d2"), Color("5f8a8c")][i], 0.3 * out)
		_stone.box(seat + Vector3(0, 0.3, -0.4), Vector3(0.7, 0.5, 0.12), [Color("e8e2d2"), Color("5f8a8c")][i], 0.3 * out)
	for i in 26:
		var spot := Vector2(x + _rng.randf_range(-1.2, 7.5) * signf(house.position.x), z + _rng.randf_range(-15, 15))
		_tuft(spot, Color("88a957"), 1.1)
		if i % 4 == 0:
			_stone.ball(Vector3(spot.x, 0.25, spot.y), Vector3.ONE * 0.11, [Color("f2f0ea"), Color("ffd78a"), Color("b9a3d6")][i % 3], 5, 4)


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
		_stone.box(Vector3(x, 0, house.get_center().y + 2.0), Vector3(0.12, 1.0, 0.12), Color("6a5340"))
		_stone.box(Vector3(x, 1.0, house.get_center().y + 2.0), Vector3(0.35, 0.32, 0.6), Color("4f5a68"))
	var hall := _area(map["clubhouse"])
	for i in 40:
		var x := lerpf(hall.position.x, hall.end.x, (i + 0.5) / 40.0)
		var drop := 3.0 - 0.45 * absf(sin(i / 40.0 * PI * 4.0))
		_stone.tri(Vector3(x - 0.3, drop, hall.end.y + 1.1), Vector3(x + 0.3, drop, hall.end.y + 1.1), Vector3(x, drop - 0.55, hall.end.y + 1.1),
			[Color("8f5a48"), Color("efe3c6"), Color("5f8a8c")][i % 3])


func _lamp(at: Vector2) -> void:
	_stone.column(Vector3(at.x, 0, at.y), 0.12, 0.08, 3.4, Color("3a3944"), 6)
	_light.ball(Vector3(at.x, 3.55, at.y), Vector3.ONE * 0.3, GLOW, 7, 5)
	terrain.light(at, 5.0, 1.0)
	terrain.shade_round(at, 0.1, 3.4)


func _dashes(area: Rect2) -> void:
	var middle := area.get_center()
	var wide := area.size.x > area.size.y
	for i in range(1, int(maxf(area.size.x, area.size.y) / 4.0)):
		var along := i * 4.0 - 1.0
		_flat(Rect2(area.position.x + along, middle.y - 0.1, 1.8, 0.2) if wide
			else Rect2(middle.x - 0.1, area.position.y + along, 0.2, 1.8), 0.045, Color("d9c98a"), Terrain.Kind.ROAD_PAINT)


func _house(row: Array) -> void:
	var area := _area(row)
	var wall: Color = HOUSES[row[4]]
	_stand(area, 3.0, Nav.Kind.TALL)
	_slab(area, 0, 0.5, wall.darkened(0.3))
	_slab(area.grow(-0.05), 0.5, 2.3, wall)
	_shadow(area, 3.3)
	_stone.roof(area.grow(0.5), 2.7, 1.5, Color(ROOFS[row[4]], Mason.METAL))
	_seams(area.grow(0.5), 2.7, 1.5, Color(ROOFS[row[4]], Mason.METAL))
	_stone.box(Vector3(area.get_center().x + 1.5, 3.2, area.get_center().y - 2.0), Vector3(0.8, 1.4, 0.8), Color(wall.darkened(0.35), Mason.BRICK))
	# The door and lit windows face the road; the south side faces the camera.
	var side := -1.0 if row[5] == "west" else 1.0
	var front := area.get_center().x + side * area.size.x * 0.5
	_stone.box(Vector3(front, 0, area.get_center().y), Vector3(0.3, 2.1, 1.1), Color("3d5f63"))
	for z: float in [-3.8, 3.8]:
		_light.box(Vector3(front, 1.1, area.get_center().y + z), Vector3(0.16, 1.0, 1.5), GLOW)
		terrain.light(Vector2(front + side * 0.8, area.get_center().y + z), 2.6, 0.7)
	for x: float in [-2.2, 2.2]:
		_light.box(Vector3(area.get_center().x + x, 1.1, area.end.y), Vector3(1.5, 1.0, 0.16), GLOW)
		terrain.light(Vector2(area.get_center().x + x, area.end.y + 0.8), 2.6, 0.7)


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
	_slab(area, 0, 3.2, Color("e9dfc8"))
	_shadow(area, 3.6)
	_stone.roof(area.grow(0.7), 3.2, 1.6, Color(Color("5f8a8c"), Mason.METAL))
	_seams(area.grow(0.7), 3.2, 1.6, Color(Color("5f8a8c"), Mason.METAL))
	for i in 7:
		var x := lerpf(area.position.x + 1.0, area.end.x - 1.0, i / 6.0)
		_stone.column(Vector3(x, 0, area.end.y + 0.5), 0.28, 0.24, 3.2, Color("f3ecdb"), 8)
		if i < 6:
			_light.box(Vector3(x + 2.5, 0.7, area.end.y), Vector3(2.2, 1.8, 0.14), GLOW)
			terrain.light(Vector2(x + 2.5, area.end.y + 1.2), 3.4, 0.8)


func _gatehouse(area: Rect2) -> void:
	_stand(area, 3.0, Nav.Kind.TALL)
	_slab(area, 0, 2.6, Color(Color("b07a5c"), Mason.BRICK))
	_shadow(area, 3.0)
	_stone.roof(area.grow(0.6), 2.6, 1.2, Color(Color("8f5a48"), Mason.METAL))
	_seams(area.grow(0.6), 2.6, 1.2, Color(Color("8f5a48"), Mason.METAL))
	_light.box(Vector3(area.position.x, 1.1, area.get_center().y), Vector3(0.14, 1.0, 2.0), GLOW)


func _gate(area: Rect2) -> void:
	_stand(area, 1.2, Nav.Kind.LOW)
	for x: float in [area.position.x - 0.6, area.end.x + 0.6]:
		_stone.box(Vector3(x, 0, area.get_center().y), Vector3(1.4, 3.4, 1.4), Color(Color("b07a5c"), Mason.BRICK))
		_shadow(Rect2(x - 0.7, area.get_center().y - 0.7, 1.4, 1.4), 3.4)
		terrain.light(Vector2(x, area.get_center().y - 1.0), 4.5, 0.8)
		_light.ball(Vector3(x, 3.8, area.get_center().y), Vector3.ONE * 0.45, GLOW)


func _fence(area: Rect2) -> void:
	var middle := area.get_center().y
	var wood := Color("a97b4d")
	_shadow(Rect2(area.position.x, middle - 0.05, area.size.x, 0.1), 1.2)
	_stone.box(Vector3(area.get_center().x, 0.7, middle), Vector3(area.size.x, 0.12, 0.1), wood.darkened(0.2))
	for i in int(area.size.x / 0.5):
		_stone.box(Vector3(area.position.x + 0.25 + i * 0.5, 0, middle), Vector3(0.38, 1.25 if i % 2 == 0 else 1.15, 0.12), wood)


func _hedge(mason: Mason, area: Rect2) -> void:
	var middle := area.get_center()
	mason.box(Vector3(middle.x, 0, middle.y), Vector3(area.size.x, 1.1, area.size.y), HEDGE)
	var wide := area.size.x > area.size.y
	for i in int(maxf(area.size.x, area.size.y)):
		var along := area.position + (Vector2(i + 0.5, area.size.y * 0.5) if wide else Vector2(area.size.x * 0.5, i + 0.5))
		mason.ball(Vector3(along.x, 1.05, along.y), Vector3(0.58, 0.3, 0.58), HEDGE.lightened(0.06 if i % 2 == 0 else 0.13), 7, 4)


func _tree(at: Vector2) -> void:
	_stand(Rect2(at - Vector2.ONE * 0.5, Vector2.ONE), 3.0, Nav.Kind.LOW)
	var base := Vector3(at.x, 0, at.y)
	_stone.column(base, 0.4, 0.25, 2.4, Color("5b4536"), 7)
	# Live oaks: wide, low and a little untidy.
	var leaf := Color(Color("5a7040"), Mason.LEAF)
	for blob: Array in [[0, 2.9, 0, 1.9], [1.2, 2.6, 0.5, 1.2], [-1.2, 2.7, -0.3, 1.3], [0.2, 2.7, -1.2, 1.1]]:
		_stone.ball(base + Vector3(blob[0], blob[1], blob[2]), Vector3(blob[3], blob[3] * 0.6, blob[3]), leaf.lightened(0.05 * blob[3]), 9, 6)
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


func _car(at: Vector2, colour: Color) -> void:
	_stand(Rect2(at - Vector2(2.5, 1.2), Vector2(5, 2.4)), 1.4, Nav.Kind.LOW)
	var base := Vector3(at.x, 0, at.y)
	_shadow(Rect2(at - Vector2(2.25, 0.95), Vector2(4.5, 1.9)), 1.2)
	_stone.box(base + Vector3(0, 0.4, 0), Vector3(4.5, 0.65, 1.9), colour)
	_stone.box(base + Vector3(-0.3, 1.05, 0), Vector3(2.4, 0.6, 1.6), Color("2b3140"))
	_stone.box(base + Vector3(-0.3, 1.6, 0), Vector3(2.1, 0.08, 1.5), colour)
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.9, 0.9]:
			_stone.box(base + Vector3(x, 0, z), Vector3(0.75, 0.7, 0.3), Color("22222a"))


func _pond(at: Vector2, radius: float) -> void:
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
	_stone.column(Vector3(at.x, 0.1, at.y), 1.6, 1.2, 0.7, Color("c9bda5"), 12)
	_stone.column(Vector3(at.x, 0.8, at.y), 0.3, 0.2, 1.4, Color("c9bda5"), 8)
	_stone.ball(Vector3(at.x, 2.4, at.y), Vector3(0.6, 0.4, 0.6), Color("a9d4e6"))


func _tower(at: Vector2) -> void:
	for x: float in [-2.0, 2.0]:
		for z: float in [-2.0, 2.0]:
			_stone.box(Vector3(at.x + x, 0, at.y + z), Vector3(0.35, 7, 0.35), Color("8a8f99"))
	_stone.column(Vector3(at.x, 7, at.y), 3.4, 3.4, 3.0, Color("dfe3e2"), 16)
	_stone.column(Vector3(at.x, 10, at.y), 3.6, 0.2, 1.4, Color("b5605a"), 16)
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
		_stone.box(base + Vector3(x, 0, 0), Vector3(0.16, 1.0, 0.16), Color("6a5340"))
	_stone.box(base + Vector3(0, 0.8, 0), Vector3(3.4, 1.7, 0.16), Color("2f5a4a"))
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
	mason.box(middle, Vector3(2.0, 0.8, 2.0), Color("cbbfa8"))
	mason.box(middle + Vector3(0, 0.8, 0), Vector3(2.2, 0.15, 2.2), Color("e2d8c2"))
	for i in 7:
		var spot := Vector2.from_angle(TAU * i / 6.0) * (0.0 if i == 6 else 0.62)
		mason.ball(middle + Vector3(spot.x, 1.05, spot.y), Vector3(0.4, 0.32, 0.4), Color(Color("5d8748"), Mason.LEAF), 7, 4)
		mason.ball(middle + Vector3(spot.x, 1.33, spot.y), Vector3.ONE * 0.16, [Color("5470c0"), Color("f2f0ea"), Color("c2447a")][i % 3], 6, 4)
	return mason.finish()


static func _area(row: Variant) -> Rect2:
	return Rect2(row[0], row[1], row[2] - row[0], row[3] - row[1])
