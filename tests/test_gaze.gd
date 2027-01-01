extends RefCounted
## The hero's head points at the place the player aims at, near or far.


func test_the_eyes_are_on_the_target(t: Node) -> void:
	for hero: String in ["chad", "dot"]:
		await _try(t, hero)


func _try(t: Node, hero: String) -> void:
	var player := Player.new()
	player.swarm = Swarm.new(20.0)
	t.add_child(player.swarm)
	t.add_child(player)
	player.set_physics_process(false)
	player.become(hero)
	var body := player.figure
	var head := body.find_child("Head", true, false) as Node3D
	if body is HeroBody:
		head = BoneAttachment3D.new()
		(head as BoneAttachment3D).bone_name = "Head"
		body.find_children("*", "Skeleton3D", true, false)[0].add_child(head)
	var level := await _eyes(t, head)
	for target: Vector3 in [Vector3(0, 0.9, 2), Vector3(1.5, 0.9, 3), Vector3(-4, 0.9, 6), Vector3(0, 0.9, 12)]:
		body.looking = player.to_global(target)
		var eyes := await _eyes(t, head)
		var line := (target - Vector3(0, Figure.EYES, 0)).normalized()
		t.check(eyes.angle_to(line) < 0.12, "looking at %s is %.2f radians off" % [target, eyes.angle_to(line)])
		t.check(eyes.y < level.y, "the head should tip down to %s" % target)
	body.looking = player.to_global(Vector3(-5, 0.9, -5))
	t.check((await _eyes(t, head)).z > 0.3, "the head should never turn backwards")
	player.swarm.queue_free()
	player.queue_free()
	await t.get_tree().process_frame


## Where the face points, once it has settled. At rest the head's own axes face the world's.
func _eyes(t: Node, head: Node3D) -> Vector3:
	var sum := Vector3.ZERO
	for i in 100:
		await t.get_tree().process_frame
		if i >= 40:
			sum += head.global_basis.z.normalized()
	return sum.normalized()
