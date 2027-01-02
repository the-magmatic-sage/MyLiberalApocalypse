class_name Occupation
extends Boss
## The Occupation: two Protesters with one cause and opposite signs. Side by side they shrug off half of
## everything. Their own barricades stop them, and when both get stuck at the same one, they turn on each other.

const HAIR: Array[Color] = [Color(1.0, 0.25, 0.75), Color(0.35, 1.0, 0.45)]
const GLOW: Array[Color] = [Color(0.4, 0.95, 1.0), Color(0.4, 0.95, 1.0)]
const COVER := Vector2(3, 2)

var twins: Array[Protester] = []
## What they have thrown: area on the ground, its look and its body.
var barricades: Array[Dictionary] = []

var _pause := 1.6
var _turn := 0
var _hero := Vector2.ZERO
var _link := MeshInstance3D.new()
var _flying := Node3D.new()
var _from := Vector3.ZERO
var _deaf := 0.0


func _init() -> void:
	super("occupation")
	open = false
	for i in 2:
		var twin := Protester.new(HAIR[i], GLOW[i], i)
		twin.was_hit.connect(_hit_twin.bind(twin))
		twins.append(twin)
		add_child(twin)
	var beam := BoxMesh.new()
	beam.size = Vector3(0.35, 0.06, 1)
	_link.mesh = beam
	_link.material_override = Arena.paint(Color(1.0, 0.55, 0.9, 0.5))
	_link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_link.top_level = true
	add_child(_link)
	_flying.add_child(_pile())
	_flying.top_level = true
	_flying.visible = false
	add_child(_flying)


func begin() -> void:
	super()
	var middle := at
	for i in 2:
		twins[i].at = (middle + Vector2(-4 + 8 * i, 0)).clamp(arena.position + Vector2(3, 3), arena.end - Vector2(3, 3))
		swarm.foes.append(twins[i])
	said.emit(middle, "WHOSE SQUARE? OUR SQUARE!")
	Sfx.play("megaphone", middle)


func leave() -> void:
	super()
	for twin in twins:
		swarm.foes.erase(twin)
	while not barricades.is_empty():
		_remove(barricades[0])


func up() -> Array[Protester]:
	return twins.filter(func(twin: Protester) -> bool: return twin.move != Protester.Move.DOWN)


func shadow_spots() -> Array[Vector2]:
	return [twins[0].at, twins[1].at]


func hint() -> String:
	var all := up()
	if all.any(func(twin: Protester) -> bool: return twin.move == Protester.Move.FIGHT):
		return "THEY ARE FIGHTING! HIT THEM NOW"
	if phase > 1 and all.any(func(twin: Protester) -> bool: return twin.move == Protester.Move.HELD):
		return "STUCK! HIT NOW"
	if all.any(func(twin: Protester) -> bool: return twin.move == Protester.Move.SIT):
		return "Sitting in. Hit from behind."
	if united():
		return "Armoured together. Lure both to one barricade."
	return "Lure both to one barricade." if phase == 1 else "Lure it into a barricade."


## Close together they feel like a movement.
func united() -> bool:
	return up().size() == 2 and twins[0].at.distance_to(twins[1].at) < float(row["solidarity"]["radius"]) \
		and twins.all(func(twin: Protester) -> bool: return twin.move != Protester.Move.FIGHT)


func step(delta: float, hero: Vector2) -> void:
	_hero = hero
	_pause -= delta
	_deaf -= delta
	var buffed := united()
	for twin in twins:
		twin.left -= delta
		twin.body.speed = 0.0
		match twin.move:
			Protester.Move.WALK:
				_walk(twin, delta, buffed)
			Protester.Move.SLAM, Protester.Move.SHOUT, Protester.Move.THROW:
				if twin.left <= 0.0:
					_finish(twin)
			Protester.Move.SIT:
				if twin.left <= 0.0:
					twin.start(Protester.Move.WALK, 0.0)
			Protester.Move.HELD:
				twin.look_at_spot((twin.held_by["area"] as Rect2).get_center(), delta * 8.0)
				if twin.left <= 0.0:
					_break_free(twin)
			Protester.Move.FIGHT:
				_fight(twin, delta)
		twin.show_marks(delta, buffed)
	if twins.all(func(twin: Protester) -> bool: return twin.move != Protester.Move.FIGHT):
		_keep_apart()
	if _pause <= 0.0:
		_attack()
	# The stage asks where the boss is. The answer is between them, or the one still up.
	var standing := up()
	if not standing.is_empty():
		at = (standing[0].at + standing[-1].at) * 0.5
	_show_link(buffed)
	if _flying.visible:
		_fly()


func _walk(twin: Protester, delta: float, buffed: bool) -> void:
	twin.look_at_spot(_hero, delta * 4.0)
	if twin.at.distance_to(_hero) < 3.2:
		return
	var pace := float(row["speed"] if up().size() == 2 else row["alone_speed"]) * (float(row["solidarity"]["speed"]) if buffed else 1.0)
	twin.body.speed = pace
	var next := twin.at + twin.facing * pace * delta
	for thing in barricades:
		if (thing["area"] as Rect2).grow(0.8).has_point(next):
			_get_stuck(twin, thing)
			return
	twin.at = next.clamp(arena.position + Vector2(1.5, 1.5), arena.end - Vector2(1.5, 1.5))


## Each barricade belongs to whoever reached it first. The second one sees that differently.
func _get_stuck(twin: Protester, thing: Dictionary) -> void:
	twin.held_by = thing
	twin.start(Protester.Move.HELD, float(row["barricade"]["hold_seconds"]))
	for other in twins:
		if other != twin and other.move == Protester.Move.HELD and other.held_by == thing:
			for one in twins:
				one.start(Protester.Move.FIGHT, float(row["fight"]["seconds"]))
			warnings.clear()
			said.emit(thing["area"].get_center(), "THIS IS OUR SPACE! NO, OURS!")
			Sfx.play("boss_phase", twin.at)
			shook.emit(0.5)
			return
	said.emit(twin.at, "WHO PUT THIS HERE?")


func _break_free(twin: Protester) -> void:
	if twin.held_by in barricades:
		Sfx.play("board_smash", twin.at)
		_remove(twin.held_by)
	for other in twins:
		if other.move == Protester.Move.HELD and other.held_by == twin.held_by:
			other.start(Protester.Move.WALK, 0.0)
	twin.start(Protester.Move.WALK, 0.0)


func _fight(twin: Protester, delta: float) -> void:
	var other := twins[1 - twins.find(twin)]
	twin.look_at_spot(other.at, delta * 8.0)
	if twin.at.distance_to(other.at) > 3.0:
		twin.body.speed = 3.0
		twin.at = twin.at.move_toward(other.at, 3.0 * delta)
	_harm(twin, float(row["fight"]["harm"]) * delta)
	if twin.move == Protester.Move.FIGHT and twin.left <= 0.0:
		for one in up():
			if one.held_by in barricades:
				_remove(one.held_by)
			one.start(Protester.Move.WALK, 0.0)
		_pause = 1.0


func _keep_apart() -> void:
	if up().size() < 2:
		return
	var gap := twins[1].at - twins[0].at
	if gap.length() < 3.0:
		var push := (gap.normalized() if gap.length() > 0.1 else Vector2.RIGHT) * (3.0 - gap.length()) * 0.1
		for i in 2:
			if twins[i].move == Protester.Move.WALK:
				twins[i].at += push * (i * 2 - 1)


func _attack() -> void:
	var standing := up()
	if standing.is_empty():
		return
	_turn += 1
	var twin := standing[_turn % standing.size()]
	if twin.move != Protester.Move.WALK:
		_pause = 0.3
		return
	var alone := standing.size() == 1
	_pause = float(row["pause_seconds"]) * (0.85 if alone else 1.0)
	twin.moves_made += 1
	var gap := twin.at.distance_to(_hero)
	if twin.moves_made % 5 == 0:
		twin.look_at_spot(_hero, 1.0)
		twin.start(Protester.Move.SIT, float(row["sit_in"]["seconds"]))
		said.emit(twin.at, "SIT-IN!")
	elif gap < 5.5:
		var slam: Dictionary = row["slam"]
		twin.look_at_spot(_hero, 1.0)
		twin.start(Protester.Move.SLAM, float(slam["delay"]))
		twin.mark = twin.at + twin.facing * float(slam["reach"])
		warnings.circle(twin.mark, float(slam["radius"]), twin.left, float(slam["damage"]))
		said.emit(twin.at, twin.slogan())
		Sfx.play("boss_windup", twin.at)
	elif (twin.moves_made % 2 == 1 or barricades.is_empty()) and not _flying.visible:
		var throw: Dictionary = row["barricade"]
		twin.look_at_spot(_hero, 1.0)
		twin.start(Protester.Move.THROW, 0.45)
		twin.mark = _hero.clamp(arena.position + Vector2(3.5, 3), arena.end - Vector2(3.5, 3))
		_from = Vector3(twin.at.x, 3.4, twin.at.y)
		_flying.visible = true
		_flying.set_meta("age", -0.35)
		_flying.set_meta("to", twin.mark)
		warnings.circle(twin.mark, float(throw["radius"]), float(throw["delay"]) + 0.35, float(throw["damage"]))
	else:
		var shout: Dictionary = row["megaphone"]
		twin.look_at_spot(_hero, 1.0)
		twin.start(Protester.Move.SHOUT, float(shout["delay"]))
		twin.mark = twin.at + twin.facing * float(shout["length"])
		warnings.lane(twin.at, twin.mark, float(shout["width"]), twin.left + 0.05)
		Sfx.play("boss_windup", twin.at)


func _finish(twin: Protester) -> void:
	match twin.move:
		Protester.Move.SLAM:
			twin.strike()
			Sfx.play("sign_slam", twin.at)
			shook.emit(0.45)
			twin.move = Protester.Move.WALK
			twin.left = 0.0
		Protester.Move.SHOUT:
			_shout(twin)
			twin.start(Protester.Move.WALK, 0.0)
		Protester.Move.THROW:
			twin.strike()
			twin.move = Protester.Move.WALK


func _shout(twin: Protester) -> void:
	var shout: Dictionary = row["megaphone"]
	Sfx.play("megaphone", twin.at)
	shook.emit(0.3)
	swarm.hurry(twin.at, float(shout["hurry_radius"]), float(shout["hurry_seconds"]))
	var on_line := Geometry2D.get_closest_point_to_segment(_hero, twin.at, twin.mark)
	if on_line.distance_to(_hero) > float(shout["width"]) * 0.5 + 0.2:
		return
	for thing in barricades:
		if _crosses(thing["area"], twin.at, _hero):
			said.emit(_hero, "COVER")
			return
	hit_hero.emit(float(shout["damage"]))
	shoved.emit(twin.facing * float(shout["push"]))


static func _crosses(area: Rect2, from: Vector2, to: Vector2) -> bool:
	for i in 24:
		if area.has_point(from.lerp(to, i / 23.0)):
			return true
	return false


func _fly() -> void:
	var age: float = _flying.get_meta("age") + get_physics_process_delta_time()
	_flying.set_meta("age", age)
	var to: Vector2 = _flying.get_meta("to")
	var share := clampf(age / float(row["barricade"]["delay"]), 0.0, 1.0)
	_flying.global_position = _from.lerp(Vector3(to.x, 0, to.y), share) + Vector3(0, 4.0 * sin(share * PI), 0)
	_flying.rotation.x = share * TAU
	if share >= 1.0:
		_flying.visible = false
		_land(to)


func _land(spot: Vector2) -> void:
	var area := Rect2((spot - COVER * 0.5).round(), COVER)
	Sfx.play("barricade_land", spot)
	if area.grow(0.6).has_point(_hero):
		shoved.emit((_hero - area.get_center() + Vector2(0, 0.01)).normalized() * 12.0)
	while barricades.size() >= int(row["barricade"]["most"]):
		_remove(barricades[0])
	var view := _pile()
	view.position = Vector3(area.get_center().x, 0, area.get_center().y)
	view.top_level = true
	add_child(view)
	var body := Foe.solid(Vector3(COVER.x, 1.3, COVER.y))
	view.add_child(body)
	swarm.nav.block(area, Nav.Kind.LOW)
	barricades.append({"area": area, "view": view})


func _remove(thing: Dictionary) -> void:
	barricades.erase(thing)
	swarm.nav.block(thing["area"], Nav.Kind.OPEN)
	(thing["view"] as Node).queue_free()


func _hit_twin(amount: float, twin: Protester) -> void:
	if twin.move == Protester.Move.DOWN:
		return
	if twin.move == Protester.Move.SIT:
		if twin.facing.dot((_hero - twin.at).normalized()) > 0.1:
			if _deaf <= 0.0:
				_deaf = 1.5
				said.emit(twin.at, "CAN'T HEAR YOU!")
			return
		amount *= float(row["sit_in"]["behind"])
	elif twin.move == Protester.Move.FIGHT or (phase > 1 and twin.move == Protester.Move.HELD):
		amount *= float(row["fight"]["extra"])
	elif united():
		amount *= 1.0 - float(row["solidarity"]["armour"])
	twin.body.flash()
	_harm(twin, amount)


## They share one pool of health. At half, whoever took more of it goes down, and the other is left with the rest.
func _harm(twin: Protester, amount: float) -> void:
	if phase > 1:
		lose(amount)
		return
	twin.taken += amount
	var half := float(row["health"]) * 0.5
	lose(minf(amount, health - half))
	if health > half + 0.5:
		return
	phase = 2
	var fallen := twins[0] if twins[0].taken > twins[1].taken else twins[1]
	fallen.start(Protester.Move.DOWN, 0.0)
	swarm.foes.erase(fallen)
	var last := up()[0]
	last.start(Protester.Move.WALK, 0.0)
	said.emit(last.at, "FINALLY! MY TURN TO LEAD!")
	Sfx.play("boss_phase", last.at)
	shook.emit(0.6)
	_pause = 1.5


func _show_link(buffed: bool) -> void:
	_link.visible = buffed
	if buffed:
		var gap := twins[1].at - twins[0].at
		_link.global_position = Vector3(at.x, 0.1, at.y)
		_link.global_rotation = Vector3(0, atan2(gap.x, gap.y), 0)
		_link.scale.z = gap.length()


## Pallets, a mattress and somebody's desk.
static func _pile() -> Node3D:
	var mason := Mason.new()
	var wood := Color("8a5f3d")
	for x: float in [-1.0, 0.1, 1.05]:
		for plank in 4:
			mason.box(Vector3(x, 0.08 + plank * 0.3, 0.45 - 0.16 * plank), Vector3(0.95, 0.2, 0.1), wood.lightened(0.09 * (plank % 2)), 0.1 * x)
	mason.box(Vector3(-0.4, 0, -0.35), Vector3(1.5, 0.9, 0.35), Color("b9a9c9"), 0.15)
	mason.box(Vector3(0.9, 0, -0.5), Vector3(0.9, 0.7, 0.6), Color("c9a832"), -0.2)
	mason.box(Vector3(0.9, 0.7, -0.5), Vector3(0.7, 0.4, 0.5), Color("2f8f9a"), 0.3)
	return mason.finish()
