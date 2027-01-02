class_name Board
extends Boss
## The Board: three zombies fused into one committee table. They vote on every attack, and the colour
## of the raised paddles shows what is coming. Break seats to force ties. A tie stuns the whole table.

enum Move { PAUSE, VOTE, ACT, TIED, RECESS }

const MOTIONS: Array[String] = ["fine", "slam", "stampede"]
const COLOURS := {"fine": Color("ffd24a"), "slam": Color("5fd0ff"), "stampede": Color("c58bff")}
const NAMES: Array[String] = ["PRESIDENT", "SECRETARY", "TREASURER"]
const SPACING := 2.1


class Seat:
	extends Foe
	var health := 0.0
	var out_for := 0.0
	var vote := ""
	var offset := Vector2.ZERO
	var person := Node3D.new()
	var paddle := MeshInstance3D.new()
	var full := 1.0

	func title() -> String:
		return "SEAT"

	func hint() -> String:
		return "" if open else "BROKEN"

	func share() -> float:
		return clampf(health / full, 0.0, 1.0)


var move := Move.PAUSE
var seats: Array[Seat] = []
var motion := ""

var _left := 2.0
var _slide := Vector2.INF
var _stars := Node3D.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	super("board")
	radius = 2.6
	open = false
	_build()


func begin() -> void:
	super()
	for seat in seats:
		swarm.foes.append(seat)
	_place_seats()


func leave() -> void:
	super()
	for seat in seats:
		swarm.foes.erase(seat)


func step(delta: float, hero: Vector2) -> void:
	_left -= delta
	for seat in seats:
		if seat.out_for > 0.0 and move != Move.TIED:
			seat.out_for -= delta
			if seat.out_for <= 0.0:
				_return_seat(seat)
	match move:
		Move.PAUSE:
			if hero.distance_to(at) > 5.0:
				at = at.move_toward(hero.clamp(arena.position + Vector2(4.5, 3), arena.end - Vector2(4.5, 3)), 1.6 * delta)
			if _left <= 0.0:
				_call_vote()
		Move.VOTE:
			if _left <= 0.0:
				_count_votes(hero)
		Move.ACT:
			if _slide != Vector2.INF and _left <= 0.6:
				at = at.move_toward(_slide, float(row["stampede"]["speed"]) * delta)
			if _left <= 0.0:
				_rest()
		Move.TIED:
			_stars.rotation.y += delta * 4.0
			if _left <= 0.0:
				for seat in seats:
					if seat.out_for > 0.0:
						_return_seat(seat)
				_rest()
		Move.RECESS:
			if _left <= 0.0:
				extra_alive = 0
				_rest()
	_place_seats()
	_show(delta)


## Hits on the table itself only land while it is tied.
func take_hit(amount: float) -> void:
	super(amount)
	_lose(amount * float(row["tie_power"]))


func standing() -> Array[Seat]:
	return seats.filter(func(seat: Seat) -> bool: return seat.out_for <= 0.0)


func _hit_seat(amount: float, seat: Seat) -> void:
	if seat.out_for > 0.0:
		return
	seat.health -= amount
	_lose(amount * float(row["seat_share"]))
	if seat.health > 0.0 or health <= 0.0:
		return
	seat.out_for = float(row["seat_out_seconds"])
	seat.open = false
	seat.vote = ""
	said.emit(seat.at, "%s ABSTAINS" % NAMES[seats.find(seat)])
	if standing().size() <= 1 and move != Move.RECESS:
		_tie("NO QUORUM!", float(row["quorum_seconds"]))


func _lose(amount: float) -> void:
	# A phase cannot be skipped: damage stops at its mark, and the recess follows.
	var floor_health := float(row["health"]) * (1.0 - float(phase) / float(row["phases"]))
	lose(minf(amount, health - floor_health) if phase < int(row["phases"]) else amount)
	if health > 0.0 and phase < int(row["phases"]) and health <= floor_health + 0.5:
		phase += 1
		_recess()


func _recess() -> void:
	move = Move.RECESS
	_left = float(row["recess_seconds"])
	_slide = Vector2.INF
	extra_alive = 24
	_set_table_open(false)
	for seat in seats:
		seat.open = false
		seat.vote = ""
	said.emit(at, "RECESS! EVERYBODY OUT!")
	shook.emit(0.5)
	# The fines keep coming while they are away.
	for i in int(_left):
		warnings.circle(arena.position + Vector2(_rng.randf(), _rng.randf()) * arena.size, float(row["fine"]["radius"]),
			1.2, float(row["fine"]["damage"]), i * 0.9)


func _rest() -> void:
	move = Move.PAUSE
	motion = ""
	_slide = Vector2.INF
	_left = float(row["pause_seconds"])
	_set_table_open(false)
	for seat in seats:
		if seat.out_for <= 0.0:
			seat.open = true
			seat.vote = ""


func _call_vote() -> void:
	move = Move.VOTE
	_left = float(row["vote_seconds"])
	var voters := standing()
	for seat in voters:
		seat.vote = MOTIONS[_rng.randi_range(0, 2)]
	# A full table never ties: that is why seats have to go.
	if voters.size() == 3 and voters[0].vote != voters[1].vote and voters[1].vote != voters[2].vote and voters[0].vote != voters[2].vote:
		voters[2].vote = voters[0].vote


func _count_votes(hero: Vector2) -> void:
	var counts: Dictionary[String, int] = {}
	for seat in standing():
		if seat.vote != "":  # A seat that came back during the vote has none.
			counts[seat.vote] = counts.get(seat.vote, 0) + 1
	if counts.is_empty():
		_rest()
		return
	var most: int = counts.values().max()
	var leaders := counts.keys().filter(func(id: String) -> bool: return counts[id] == most)
	if leaders.size() > 1:
		_tie("TIE VOTE!", float(row["tie_seconds"]))
		return
	motion = leaders[0]
	move = Move.ACT
	var rules: Dictionary = row[motion]
	_left = float(rules["delay"]) + 0.5
	# In front of the table, clear of the boss bar.
	said.emit(at + Vector2(0, 3.5), "MOTION TO %s!" % motion.to_upper())
	match motion:
		"fine":
			for i in int(rules["count"]) + (phase - 1) * int(rules["per_phase"]):
				var near := hero + (Vector2.ZERO if i == 0 else Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.5, 5.0))
				warnings.circle(near, float(rules["radius"]), float(rules["delay"]), float(rules["damage"]), i * float(rules["every"]))
		"slam":
			warnings.circle(at, float(rules["radius"]), float(rules["delay"]), float(rules["damage"]))
		"stampede":
			var way := (hero - at).normalized() if hero.distance_to(at) > 0.5 else Vector2(0, 1)
			_slide = (at + way * float(rules["length"])).clamp(arena.position + Vector2(4.5, 3), arena.end - Vector2(4.5, 3))
			warnings.lane(at, _slide, float(rules["width"]), float(rules["delay"]), float(rules["damage"]))


func _tie(text: String, seconds: float) -> void:
	move = Move.TIED
	_left = seconds
	_slide = Vector2.INF
	_set_table_open(true)
	for seat in seats:
		seat.open = false
		seat.vote = ""
	warnings.clear()
	said.emit(at, text)


func _set_table_open(value: bool) -> void:
	open = value


func _return_seat(seat: Seat) -> void:
	seat.out_for = 0.0
	seat.health = float(row["seat_health"])
	seat.full = seat.health
	seat.open = move not in [Move.TIED, Move.RECESS]


func _place_seats() -> void:
	for seat in seats:
		seat.at = at + seat.offset


func _show(delta: float) -> void:
	_stars.visible = move == Move.TIED
	for seat in seats:
		var out := seat.out_for > 0.0
		var lean := 1.25 if out else (0.35 * sin(_left * 9.0 + seat.offset.x) if move == Move.TIED else 0.0)
		seat.person.rotation.x = lerpf(seat.person.rotation.x, lean, minf(1.0, delta * 10.0))
		seat.visible = move != Move.RECESS
		seat.paddle.visible = seat.vote != "" and move in [Move.VOTE, Move.ACT]
		if seat.paddle.visible:
			(seat.paddle.material_override as StandardMaterial3D).albedo_color = COLOURS[seat.vote]


func _build() -> void:
	var table := Mason.new()
	table.box(Vector3(0, 0.95, 0.5), Vector3(6.6, 0.18, 1.5), Color("7c4f37"))
	table.box(Vector3(0, 0.1, 1.2), Vector3(6.4, 0.85, 0.1), Color("3f6f72"))
	for x: float in [-3.0, 3.0]:
		table.box(Vector3(x, 0, 0.5), Vector3(0.25, 0.95, 1.2), Color("5f3b2a"))
	for x: float in [-2.2, 0.1, 1.9]:
		table.box(Vector3(x, 1.13, 0.7), Vector3(0.5, 0.05, 0.6), Color("f4efe0"))
	# One lump of shared flesh behind the table.
	table.ball(Vector3(0, 0.75, -0.45), Vector3(3.1, 0.75, 0.7), Color("93a77c"), 14, 6)
	add_child(table.finish())
	add_child(Foe.solid(Vector3(6.8, 2, 2.6)))  # Nobody hides inside the table.
	var shirts: Array[Color] = [Color("2f4a6d"), Color("b9a3d6"), Color("7fa05f")]
	var hairs: Array[Color] = [Color("dcd8cc"), Color("c98a4a"), Color("3a3034")]
	for i in 3:
		var seat := Seat.new()
		seat.radius = 0.95
		seat.health = float(row["seat_health"])
		seat.full = seat.health
		seat.offset = Vector2((i - 1) * SPACING, 0)
		seat.was_hit.connect(_hit_seat.bind(seat))
		var body := Mason.new()
		body.ball(Vector3(0, 0.75, 0), Vector3(0.72, 0.85, 0.5), shirts[i], 10, 6)
		body.ball(Vector3(0, 1.75, 0.1), Vector3(0.42, 0.48, 0.42), Color("a9b98a"), 10, 6)
		body.ball(Vector3(0, 2.0, -0.03), Vector3(0.48, 0.36 + 0.1 * (i % 2), 0.46), hairs[i], 9, 5)
		for x: float in [-0.16, 0.16]:
			body.box(Vector3(x, 1.72, 0.49), Vector3(0.2, 0.14, 0.05), Color("5ff0ff") if i != 1 else Color("25202c"))
		body.box(Vector3(-0.72, 0.7, 0.4), Vector3(0.24, 0.24, 0.9), shirts[i].darkened(0.1))
		seat.person.position.y = 0.55
		seat.person.add_child(body.finish())
		var disc := CylinderMesh.new()
		disc.top_radius = 0.62
		disc.bottom_radius = 0.62
		disc.height = 0.14
		disc.radial_segments = 16
		seat.paddle.mesh = disc
		seat.paddle.rotation.x = 0.9
		seat.paddle.position = Vector3(0.35, 3.1, 0.2)
		seat.paddle.material_override = Arena.paint(Color(1, 1, 1, 0.99))
		seat.paddle.visible = false
		seat.person.add_child(seat.paddle)
		seat.add_child(seat.person)
		seat.top_level = true
		add_child(seat)
		seats.append(seat)
	var stars := Mason.new()
	for i in 8:
		var spot := Vector2.from_angle(TAU * i / 8.0) * 2.2
		stars.ball(Vector3(spot.x, 3.4, spot.y * 0.5), Vector3.ONE * 0.2, Color("ffe27a"), 6, 4)
	_stars.add_child(stars.finish(true))
	_stars.visible = false
	add_child(_stars)


func hint() -> String:
	match move:
		Move.TIED:
			return "TIED! HIT THE TABLE NOW"
		Move.RECESS:
			return "Recess. Hold out against the crowd."
	return "The table is safe. Break two seats."
