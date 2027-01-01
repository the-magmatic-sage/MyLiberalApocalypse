extends RefCounted
## The props: all there, light enough, and never in the way of the mission.


func test_every_placed_prop_exists(t: Node) -> void:
	for place: String in Clutter.PLACES:
		for row: Array in Clutter.PLACES[place]:
			t.check(Props.mesh(row[0]) != null, "there is no model of %s" % row[0])
	for id: String in Props.SOLID.keys() + Props.LOOSE.keys():
		t.check(Props.mesh(id) != null, "there is no model of %s" % id)


func test_props_stand_on_the_ground_and_stay_light(t: Node) -> void:
	for id: String in ["barricade", "skip", "tv", "keg", "pole", "cone", "jersey", "compass"]:
		var mesh := Props.mesh(id)
		t.check(absf(mesh.get_aabb().position.y) < 0.03, "%s should stand on 0, not %.2f" % [id, mesh.get_aabb().position.y])
		t.check(mesh.get_faces().size() / 3 <= 700, "%s has too many triangles" % id)


func test_vehicles_stand_on_their_wheels_and_stay_light(t: Node) -> void:
	for id: String in Props.PAINTED.keys() + Props.WALLS + ["wreck", "tow_truck", "dump_truck", "mixer", "excavator", "forklift", "police", "taxi", "camper"]:
		var mesh := Props.mesh(id)
		var box := mesh.get_aabb()
		t.check(absf(box.position.y) < 0.06, "%s should stand on 0, not %.2f" % [id, box.position.y])
		t.check(mesh.get_faces().size() / 3 <= 1500, "%s has too many triangles" % id)
		if Props.SOLID.has(id) and id != "excavator":  # its arm reaches over what it blocks
			var size: Vector3 = Props.SOLID[id]
			t.check(absf(box.size.z * 0.5 - size.y) < 0.45, "%s blocks %.1f m but is %.1f m long" % [id, size.y * 2.0, box.size.z])


func test_a_car_takes_the_colour_it_is_given(t: Node) -> void:
	var colours: PackedColorArray = Props.painted("sedan", Color.RED).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	t.check(colours.has(Color.RED), "the body should be red")
	t.check(colours.has(Color.WHITE), "the wheels and lamps should keep their own colour")


func test_solid_props_keep_out_of_the_mission(t: Node) -> void:
	var row: Dictionary = Db.row("missions", "pleasant_acres")
	for prop: Array in Clutter.PLACES["pleasant_acres"]:
		if prop.size() > 4 or not Props.SOLID.has(prop[0]):
			continue
		var at := Vector2(prop[1], prop[2])
		var area := Props.area(prop[0], at, deg_to_rad(prop[3]))
		t.check(at.distance_to(Vector2(row["start"][0], row["start"][1])) > 4.0, "%s stands where the hero starts" % [prop])
		for goal: Dictionary in row["objectives"]:
			if goal.has("arena"):
				var a: Array = goal["arena"]
				t.check(not area.intersects(Rect2(a[0], a[1], a[2] - a[0], a[3] - a[1])), "%s stands in a boss arena" % [prop])
			else:
				var reach := float(goal.get("radius", 6.0)) * 0.9
				t.check(at.distance_to(Vector2(goal["at"][0], goal["at"][1])) > reach, "%s stands on an objective" % [prop])


func test_every_objective_can_still_be_reached(t: Node) -> void:
	var nav := Nav.new(54.0)
	var level := Level.new("pleasant_acres", nav)
	t.get_tree().root.add_child.call_deferred(level)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	var row: Dictionary = Db.row("missions", "pleasant_acres")
	var start := Vector2i(row["start"][0], row["start"][1])
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + way
			if absi(next.x) < 53 and absi(next.y) < 53 and not seen.has(next) and nav.is_open(Vector2(next) + Vector2(0.5, 0.5)):
				seen[next] = true
				queue.append(next)
	for goal: Dictionary in row["objectives"]:
		var at := Vector2i(goal["at"][0], goal["at"][1])
		var near := false
		for x in range(-3, 4):
			for y in range(-3, 4):
				near = near or seen.has(at + Vector2i(x, y))
		t.check(near, "no way to %s" % goal["text"])
	# No closed pocket: a zombie that starts in one would never get out.
	var open := 0
	for x in range(-52, 52):
		for y in range(-52, 52):
			open += int(nav.is_open(Vector2(x + 0.5, y + 0.5)))
	t.check(open - seen.size() < 60, "%d metres of open ground are walled in" % (open - seen.size()))
	level.queue_free()
	await t.get_tree().process_frame


func test_plants_stay_low_and_light(t: Node) -> void:
	for id: String in Plants.KINDS:
		for version in 3:
			var mesh := Plants.mesh(id, version)
			t.check(mesh.get_faces().size() / 3 <= 400, "%s has too many triangles" % id)
			if id in Plants.LOW_ONES:
				t.check(mesh.get_aabb().end.y < 0.9, "%s is %.1f m high and could hide the hero" % [id, mesh.get_aabb().end.y])
