class_name Larry
extends Boss
## Lawnmower Larry mows in straight lines. His mower shrugs off most damage, so make him hit a planter.

enum Move { TURN, AIM, MOW, STUNNED }

const BODY := 1.1

var move := Move.TURN

var _left := 1.5
var _way := Vector2(0, 1)
var _stop := Vector2.ZERO
var _planter := -1
var _again := false
var _rider := Node3D.new()
var _stars := Node3D.new()
var _age := 0.0


func _init() -> void:
	super("larry")
	radius = 1.3
	_build()


func step(delta: float, hero: Vector2) -> void:
	_age += delta
	_left -= delta
	phase = phase_now()
	match move:
		Move.TURN:
			_way = _way.slerp((hero - at).normalized(), minf(1.0, delta * 6.0)).normalized() if hero.distance_to(at) > 0.5 else _way
			if _left <= 0.0:
				_aim(hero)
		Move.AIM:
			_rider.position.x = sin(_age * 60.0) * 0.04
			if _left <= 0.0:
				move = Move.MOW
				shook.emit(0.15)
		Move.MOW:
			_mow(delta, hero)
		Move.STUNNED:
			_stars.rotation.y += delta * 5.0
			if _left <= 0.0:
				_turn()
	_stars.visible = move == Move.STUNNED
	rotation.y = atan2(_way.x, _way.y)


func take_hit(amount: float) -> void:
	super(amount)
	lose(amount if move == Move.STUNNED else amount * (1.0 - float(row["armour"])))


func _turn() -> void:
	move = Move.TURN
	_left = float(row["turn_seconds"])


func _aim(hero: Vector2) -> void:
	move = Move.AIM
	_left = float(row["aim_seconds"] if phase == 1 else row["fast_aim_seconds"])
	if hero.distance_to(at) > 0.5:
		_way = (hero - at).normalized()
	_planter = -1
	var inside := arena.grow(-1.2)
	_stop = at
	# He stops at the first planter on his line, at the tape, or when he runs out of reach.
	for i in int(float(row["reach"]) / 0.4):
		var ahead := _stop + _way * 0.4
		if not inside.has_point(ahead):
			break
		_stop = ahead
		_planter = level.planter_at(_stop, BODY)
		if _planter >= 0:
			break
	warnings.lane(at, _stop + _way * BODY, float(row["width"]), _left)


func _mow(delta: float, hero: Vector2) -> void:
	at = at.move_toward(_stop, float(row["speed"]) * delta)
	level.cut_hedges(at, BODY)
	swarm.damage_arc(at, _way, 360.0, BODY + 0.3, 200.0, 10.0, Wounds.Kind.BLADE, true)
	if hero.distance_to(at) < float(row["width"]) * 0.5 + 0.35:
		hit_hero.emit(float(row["damage"]))
	if at.distance_to(_stop) > 0.05:
		return
	shook.emit(0.4)
	if _planter >= 0:
		level.break_planter(_planter)
		move = Move.STUNNED
		_left = float(row["stun_seconds"])
		_again = false
		said.emit(at, "MY PETUNIAS!")
	elif phase > 1 and not _again:
		_again = true  # Angry now: two lines in a row.
		_aim(hero)
	else:
		_again = false
		_turn()


func _build() -> void:
	var mason := Mason.new()
	var paint := Color("4f8f8c")
	mason.box(Vector3(0, 0.35, 0.1), Vector3(1.5, 0.5, 2.1), paint)
	mason.box(Vector3(0, 0.8, 0.85), Vector3(1.05, 0.4, 0.9), paint.lightened(0.15))
	mason.box(Vector3(0, 0.12, 0.2), Vector3(2.4, 0.3, 1.3), Color("d8d2bf"))
	for x: float in [-0.85, 0.85]:
		mason.box(Vector3(x, 0, -0.75), Vector3(0.4, 1.0, 1.0), Color("26242c"))
		mason.box(Vector3(x, 0, 1.15), Vector3(0.3, 0.6, 0.6), Color("26242c"))
		mason.ball(Vector3(x * 0.4, 1.02, 1.32), Vector3.ONE * 0.13, Color("fff0b0"), 6, 4)
	add_child(mason.finish())
	# Larry: pale green, sunburnt pride, straw hat, knee socks.
	var man := Mason.new()
	var skin := Color("a9b98a")
	man.box(Vector3(0, 0.9, -0.45), Vector3(0.8, 0.9, 0.55), Color("f1ead6"))
	man.ball(Vector3(0, 1.2, -0.2), Vector3(0.44, 0.38, 0.34), Color("f1ead6"), 9, 5)
	man.ball(Vector3(0, 2.1, -0.4), Vector3(0.33, 0.38, 0.34), skin, 9, 6)
	man.box(Vector3(0, 1.94, -0.08), Vector3(0.34, 0.1, 0.08), Color("8d8a80"))
	man.column(Vector3(0, 2.3, -0.4), 0.72, 0.76, 0.07, Color("e0bd72"), 12)
	man.column(Vector3(0, 2.36, -0.4), 0.38, 0.3, 0.32, Color("e0bd72"), 10)
	for x: float in [-0.5, 0.5]:
		man.box(Vector3(x, 1.25, -0.05), Vector3(0.2, 0.2, 0.95), skin)
		man.box(Vector3(x * 0.6, 0.75, 0.15), Vector3(0.26, 0.26, 0.8), Color("8d7a58"))
		man.box(Vector3(x * 0.6, 0.35, 0.5), Vector3(0.22, 0.5, 0.22), Color.WHITE)
	_rider.add_child(man.finish())
	add_child(_rider)
	var stars := Mason.new()
	for i in 5:
		var spot := Vector2.from_angle(TAU * i / 5.0) * 0.9
		stars.ball(Vector3(spot.x, 3.0, spot.y), Vector3.ONE * 0.17, Color("ffe27a"), 6, 4)
	_stars.add_child(stars.finish(true))
	_stars.visible = false
	add_child(_stars)


func hint() -> String:
	return "STUNNED! HIT HIM NOW" if move == Move.STUNNED else "Armoured. Make him hit a planter."
