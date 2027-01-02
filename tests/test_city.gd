extends RefCounted
## The city kit: every piece can be built, fills the ground it says it does, and stays cheap to draw.


func _build(kind: String, degrees := 0.0, look := "brick", floors := 0) -> City:
	var city := City.new()
	city.add(kind, Vector2(5, 5), degrees, look, floors)
	return city


func _bounds(views: Array[MeshInstance3D]) -> AABB:
	var box := views[0].mesh.get_aabb()
	for view in views:
		box = box.merge(view.mesh.get_aabb())
	return box


func test_every_piece_fills_the_ground_it_says(t: Node) -> void:
	for kind: String in City.BUILDINGS.keys() + City.PIECES.keys():
		for degrees: float in [0.0, 90.0]:
			var views := _build(kind, degrees).finish()
			t.check(views.size() in [1, 2], "%s should be one or two meshes" % kind)
			var box := _bounds(views)
			# Awnings, cornices and steps may reach out a little, and these hang over people's heads.
			var over: float = {"traffic_light": 4.0, "street_lamp": 2.0, "office": 2.4, "corner": 1.3}.get(kind, 0.85)
			var ground := City.area(kind, Vector2(5, 5), degrees).grow(over)
			t.check(ground.encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)), "%s at %d degrees is %s, outside %s" % [kind, degrees, box, ground])
			if kind != "rooftop":
				t.check(box.position.y > -0.8, "%s reaches %.2f under the ground" % [kind, box.position.y])
			for view in views:
				view.free()


func test_pieces_are_cheap(t: Node) -> void:
	for kind: String in City.BUILDINGS.keys() + City.PIECES.keys():
		var triangles := 0
		for view in _build(kind).finish():
			triangles += view.mesh.get_faces().size() / 3
			view.free()
		t.check(triangles > 20, "%s is nearly empty" % kind)
		t.check(triangles <= (2200 if City.BUILDINGS.has(kind) else 700), "%s has %d triangles" % [kind, triangles])


func test_neighbours_share_their_draw_calls(t: Node) -> void:
	var city := City.new()
	for i in 3:
		city.add("shop", Vector2(4 + i * 8, 5), 0, ["brick", "teal", "plum"][i])
		city.add("bench", Vector2(4 + i * 8, 12))
	var views := city.finish()
	t.check(views.size() == 2, "six pieces on one tile should be two meshes, not %d" % views.size())
	for view in views:
		view.free()


func test_a_taller_house_has_more_floors(t: Node) -> void:
	for kind: String in City.FLOORS:
		var usual := _build(kind).finish()
		var taller := _build(kind, 0.0, "brick", int(City.FLOORS[kind]) + 2).finish()
		t.check(_bounds(taller).size.y > _bounds(usual).size.y + City.FLOOR, "%s should grow with its floors" % kind)
		for view in usual + taller:
			view.free()


## Nothing that stands for a tall building may look damaged, and no two towers of different looks are alike.
func test_towers_do_not_come_in_pairs(t: Node) -> void:
	var heights := {}
	for look: String in ["brick", "plum", "ochre"]:
		var views := _build("tower", 0.0, look).finish()
		heights[snappedf(_bounds(views).size.y, 0.1)] = true
		for view in views:
			view.free()
	t.check(heights.size() == 3, "the three hats of a tower should differ in height")
