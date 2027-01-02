extends RefCounted
## What the hero holds for the heavy swing: a hand that really holds it, numbers that are fair, and the choice kept.


func test_every_model_is_there_and_light(t: Node) -> void:
	for id: String in Melee.ids():
		var melee := Melee.new(id)
		var mesh := melee._model.mesh
		var triangles := mesh.get_faces().size() / 3.0
		t.check(triangles > 150 and triangles < 2450, "%s has %d triangles" % [id, triangles])
		var box := mesh.get_aabb()
		t.check(box.end.z > 0.4 and box.position.z < -0.03, "%s should be held by its handle" % id)
		t.check(SoundTable.ROWS.has(melee.sound()), "%s has no sound" % id)
		melee.free()
	for hero: String in Db.table("characters"):
		t.check(Melee.OWN.get(hero, "") in Melee.ids(), "%s brings nothing to swing" % hero)


## Short and quick or long and slow: the harm each does to one zombie, for its width and reach, stays close together.
func test_no_swing_is_far_ahead(t: Node) -> void:
	for id: String in Melee.ids():
		var row := Melee.row(id)
		var often := 1.0 / (float(row["windup"]) + float(row["recovery"]))
		var worth := float(row["damage"]) * often * (1.0 + float(row.get("crit", 0.0))) * sqrt(float(row["arc_degrees"]) / 150.0) * float(row["range"]) / 3.0
		t.check(worth > 50.0 and worth < 95.0, "%s is worth %.0f" % [id, worth])
		t.check(often < 3.6 and row["move"] in ["swing", "stab", "spin"], "%s is too fast or has no move" % id)
	var hammer := Melee.row("hammer")
	t.check([hammer["damage"], hammer["arc_degrees"], hammer["range"], hammer["windup"]] == [60.0, 150.0, 3.0, 0.35], "Chad's own stays as DESIGN.md says")


func test_a_knife_is_quicker_than_an_axe(t: Node) -> void:
	var player := Player.new()
	player.swarm = Swarm.new(20.0)
	t.add_child(player.swarm)
	t.add_child(player)
	player.practising = true
	player.set_physics_process(false)
	var hits: Array[int] = []
	player.swung.connect(func(_hits: int) -> void: hits.append(1))
	for id: String in ["letter_opener", "tree_hugger"]:
		player.figure.arm(Melee.new(id))
		hits.clear()
		for i in 120:  # As if the key were hit again the moment it works
			player._swing_wait -= 1.0 / 60.0
			if player._swing_wait <= 0.0 and player._swing_windup <= 0.0:
				player._swing_windup = player.figure.melee.windup()
			player._update_swing(1.0 / 60.0)
		t.check(hits.size() >= 5 if id == "letter_opener" else hits.size() <= 2, "%s landed %d blows in 2 seconds" % [id, hits.size()])
	player.swarm.queue_free()
	player.queue_free()
	await _frames(t, 2)


func test_the_hand_swings_it_and_gives_the_gun_back(t: Node) -> void:
	for hero: String in ["chad", "roxy"]:
		var player := Player.new()
		player.swarm = Swarm.new(20.0)
		t.add_child(player.swarm)
		t.add_child(player)
		player.set_physics_process(false)
		player.become(hero)
		await _frames(t, 5)
		var melee := player.figure.melee
		t.check(melee.id == Melee.OWN[hero] and not melee._model.visible, "%s should start with both hands on the gun" % hero)
		player.figure.wind_up(0.35)
		await _frames(t, 21)
		t.check(melee.busy == 1.0 and melee._model.visible, "%s should have it up after the wind-up" % hero)
		t.check(not player.rig().is_ready(), "the gun is out of the way while %s swings" % hero)
		t.check(_side(player) < -0.2, "%s should wind up on the right, got %.2f" % [hero, _side(player)])
		player.figure.swing()
		await _frames(t, 14)
		t.check(_side(player) > 0.2, "%s should end on the left, got %.2f" % [hero, _side(player)])
		await _frames(t, 30)
		t.check(melee.busy == 0.0 and not melee._model.visible and player.rig().is_ready(), "%s should hold the gun again" % hero)
		player.swarm.queue_free()
		player.queue_free()
	await _frames(t, 2)


func test_the_choice_is_kept_and_unknown_ones_dropped(t: Node) -> void:
	Armoury.path = "user://test_melee.cfg"
	Armoury.reset()
	t.check(Armoury.melee("dot") == Melee.OWN["dot"], "without a choice Dot brings her own")
	Armoury.swung["dot"] = "khopesh"
	Progress.unlock("melee", "khopesh")
	Armoury.save()
	Armoury.load_saved()
	t.check(Armoury.melee("dot") == "khopesh" and Armoury.melee("chad") == "hammer", "only Dot's choice should change")
	var file := ConfigFile.new()
	file.set_value("swung", "dot", "banana")
	file.save(Armoury.path)
	Armoury.load_saved()
	t.check(Armoury.melee("dot") == Melee.OWN["dot"], "an unknown thing in the file should be dropped")
	DirAccess.remove_absolute(Armoury.path)
	Armoury.reset()


## How far to the hero's left the head of the weapon is.
func _side(player: Player) -> float:
	var melee := player.figure.melee
	return player.to_local(melee._model.global_transform * Vector3(0, 0, melee._length)).x


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().process_frame
