extends RefCounted
## Citizens: who scares them, what saves them, what turns them.

const TICK := 1.0 / 60.0


func test_standing_close_saves(t: Node) -> void:
	var swarm := Swarm.new()
	var citizens := Citizens.new(swarm)
	var thanked: Array[Vector2] = []
	citizens.saved.connect(func(at: Vector2) -> void: thanked.append(at))
	citizens.add(Vector2(1.5, 0))
	_run(citizens, swarm, Vector2.ZERO, 1.0)
	t.check(thanked.is_empty(), "one second should not be enough")
	_run(citizens, swarm, Vector2.ZERO, 0.7)
	t.check(thanked.size() == 1 and citizens.saved_count == 1, "standing close should save them once")
	t.check(swarm.prey[0] == Vector2.INF, "zombies should forget a saved citizen")
	_run(citizens, swarm, Vector2.ZERO, 4.0)
	t.check(citizens.alive() == 0, "a saved citizen should leave")
	citizens.free()
	swarm.free()


func test_bitten_citizen_turns(t: Node) -> void:
	var swarm := Swarm.new()
	var citizens := Citizens.new(swarm)
	var looks: Array[float] = []
	citizens.turned.connect(func(at: Vector2, look: float) -> void:
		looks.append(look)
		swarm.spawn("follower", at, look))
	# The corner leaves nowhere to run.
	var corner := Vector2(30, 30)
	var citizen := citizens.add(corner)
	for n in 5:
		swarm.spawn("follower", corner - Vector2(3, n * 0.8))
	_run(citizens, swarm, Vector2(-25, -25), 8.0)
	t.check(citizens.lost_count == 1, "a cornered citizen should be bitten")
	t.check(looks.size() == 1 and looks[0] == citizen.look, "the zombie should keep the citizen's body")
	t.check(swarm.count == 6, "the horde should grow by one, got %d" % swarm.count)
	citizens.free()
	swarm.free()


func test_citizens_run_from_zombies(t: Node) -> void:
	var swarm := Swarm.new()
	var citizens := Citizens.new(swarm)
	var citizen := citizens.add(Vector2(10, 0))
	swarm.spawn("follower", Vector2(7, 0))
	_run(citizens, swarm, Vector2(-15, 0), 1.0)
	t.check(citizen.at.x > 11.0, "they should run away, got %.1f" % citizen.at.x)
	t.check(citizen.clip == CrowdLook.Clip.RUN, "running should look like panic")
	citizens.free()
	swarm.free()


func test_zombies_chase_the_nearer_one(t: Node) -> void:
	var swarm := Swarm.new()
	swarm.spawn("follower", Vector2(10, 0))
	swarm.prey = PackedVector2Array([Vector2(14, 0)])
	swarm.hunt_radius = 7.0
	for i in 30:
		swarm.step(TICK, Vector2.ZERO)
	t.check(swarm.position_of(0).x > 10.5, "a close citizen should draw the zombie away from the hero")
	swarm.prey = PackedVector2Array([Vector2.INF])
	for i in 60:
		swarm.step(TICK, Vector2.ZERO)
	t.check(swarm.position_of(0).x < 10.5, "without the citizen it should go back to the hero")
	swarm.free()


func test_shots_pass_through(t: Node) -> void:
	var swarm := Swarm.new()
	var citizens := Citizens.new(swarm)
	var citizen := citizens.add(Vector2(3, 0))
	swarm.spawn("follower", Vector2(6, 0))
	swarm.damage_ray(Vector2.ZERO, Vector2(1, 0), 20.0, 1000.0, 0.0, 1)
	swarm.damage_arc(Vector2.ZERO, Vector2(1, 0), 360.0, 5.0, 1000.0, 0.0)
	t.check(swarm.count == 0, "the shot should reach the zombie behind the citizen")
	t.check(citizen.mood == Citizens.Mood.FREE and citizen.infection == 0.0, "the citizen should be unharmed")
	citizens.free()
	swarm.free()


func test_never_more_than_the_limit(t: Node) -> void:
	var swarm := Swarm.new()
	var citizens := Citizens.new(swarm)
	for i in 20:
		citizens._arrive(Vector2.ZERO)
	t.check(citizens.alive() == int(Db.table("citizens")["most"]), "the limit should hold, got %d" % citizens.alive())
	citizens.clear()
	t.check(citizens.alive() == 0, "clear should remove everyone")
	citizens.free()
	swarm.free()


func _run(citizens: Citizens, swarm: Swarm, hero: Vector2, seconds: float) -> void:
	for i in int(seconds / TICK):
		swarm.step(TICK, hero)
		citizens.step(TICK, hero)
