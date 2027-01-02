class_name Tenure
extends Boss
## Professor Tenure steers his students through three chalkboards. Nothing touches him while one stands.
## With none left he tries the same on the hero, loses the staring match and stands there, open, until the
## boards are back. He never takes control away from the player.

enum Move { TEACH, QUIZ, GROUP, STARE, STUNNED }

const VIOLET := Color(0.74, 0.4, 1.0)
const LESSONS: Array[String] = ["AGREE\nOR FAIL", "2 + 2 =\nFEELINGS", "THERE IS\nNO TEST"]


class Slate:
	extends Foe
	var health := 0.0
	var most := 0.0
	var index := 0
	var standing := true
	var jolt := 0.0
	var whole := Node3D.new()
	var broken := Node3D.new()
	var body := Foe.solid(Vector3(3.0, 2.2, 0.8))

	func title() -> String:
		return "BOARD" if standing else ""

	func share() -> float:
		return health / most


var move := Move.TEACH
var slates: Array[Slate] = []

var _left := 2.0
var _spawn_in := 0.5
var _tags := 0
var _students: Array[Array] = [[], [], []]  # Tags, by the board that steers them
var _last := Move.GROUP
var _lane: Array[Vector2] = []
var _struck := false
var _board: Slate
var _body := BossBody.new("tenure", Color.WHITE, VIOLET)
var _stars := Node3D.new()
var _gaze := MeshInstance3D.new()
var _walk := Vector2.INF
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	super("tenure")
	radius = 0.8
	open = false
	_build()


func begin() -> void:
	super()
	for slate in slates:
		swarm.foes.append(slate)
		slate.at = Vector2(row["boards"][slate.index][0], row["boards"][slate.index][1])
	at = arena.position + Vector2(arena.size.x * 0.5, 3.2)
	said.emit(at, "CLASS IS IN SESSION!")


func leave() -> void:
	super()
	for slate in slates:
		swarm.foes.erase(slate)
	for group in _students:
		for tag: int in group:
			swarm.release(tag)
		group.clear()


func hint() -> String:
	if move == Move.STUNNED:
		return "STUNNED! HIT HIM NOW"
	return "He is losing the debate. Wait for it." if move == Move.STARE else "Armoured. Smash all three boards."


func standing() -> Array[Slate]:
	return slates.filter(func(slate: Slate) -> bool: return slate.standing)


func step(delta: float, hero: Vector2) -> void:
	_left -= delta
	_fill_class(delta)
	_body.speed = 0.0
	match move:
		Move.TEACH:
			_stroll(delta, hero)
			if standing().is_empty():
				_stare()
			elif _left <= 0.0:
				_teach(hero)
		Move.QUIZ:
			_quiz()
		Move.GROUP:
			_group_project(delta)
		Move.STARE:
			_look_at(hero, delta * 6.0)
			_show_gaze(hero)
			if _left <= 0.0:
				_lose_the_debate()
		Move.STUNNED:
			_stars.rotation.y += delta * 4.0
			if _left <= 0.0:
				_new_term()
	_gaze.visible = move == Move.STARE
	_stars.visible = move == Move.STUNNED
	_body.shine(0.0 if open else 0.55 + 0.25 * sin(_left * 5.0), VIOLET)
	for slate in slates:
		slate.jolt = move_toward(slate.jolt, 0.0, delta * 5.0)
		slate.whole.rotation.z = 0.07 * slate.jolt * sin(slate.jolt * 30.0)


## Only ever reached while he is open. He keeps enough health for one more lesson the first time.
func take_hit(amount: float) -> void:
	super(amount)
	_body.flash()
	var mark := float(row["health"]) * (1.0 - float(phase) / float(row["phases"]))
	lose(minf(amount, maxf(0.0, health - mark)) if phase < int(row["phases"]) else amount)
	if health > 0.0 and health <= mark + 0.5 and phase < int(row["phases"]):
		phase += 1
		_left = minf(_left, 0.6)


func _hit_slate(amount: float, slate: Slate) -> void:
	slate.health -= amount
	slate.jolt = 1.0
	if slate.health > 0.0 or not slate.standing:
		return
	_stand(slate, false)
	Sfx.play("board_smash", slate.at)
	shook.emit(0.35)
	var freed: Array = _students[slate.index]
	said.emit(slate.at, "WAIT, WHAT?" if not freed.is_empty() else "CLASS DISMISSED")
	for tag: int in freed:
		swarm.release(tag)
	freed.clear()
	if slate == _board:
		_rest()


func _stand(slate: Slate, up: bool) -> void:
	slate.standing = up
	slate.open = up
	slate.health = slate.most
	slate.whole.visible = up
	slate.broken.visible = not up
	slate.body.collision_layer = 1 if up else 0


## Each standing board keeps its own students. New ones come in late, as students do.
func _fill_class(delta: float) -> void:
	for group in _students:
		for i in range(group.size() - 1, -1, -1):
			if swarm.tagged(group[i]) < 0:
				group.remove_at(i)
	_spawn_in -= delta
	if _spawn_in > 0.0 or move in [Move.STARE, Move.STUNNED]:
		return
	for slate in standing():
		if _students[slate.index].size() < int(row["students_per_board"]):
			_tags += 1
			var door := slate.at + Vector2(_rng.randf_range(-1.5, 1.5), 1.2)
			if swarm.spawn("student", door, -1.0, _tags):
				_students[slate.index].append(_tags)
				_spawn_in = float(row["student_every"])
			return


func _stroll(delta: float, hero: Vector2) -> void:
	# He keeps the room between himself and the hero, and never hurries.
	if _walk == Vector2.INF or at.distance_to(_walk) < 0.4:
		var inside := arena.grow(-3.0)
		_walk = Vector2(_rng.randf_range(inside.position.x, inside.end.x), _rng.randf_range(inside.position.y, inside.position.y + inside.size.y * 0.45))
		if _walk.distance_to(hero) < 5.0:
			_walk.x = inside.position.x if hero.x > inside.get_center().x else inside.end.x
	var before := at
	at = at.move_toward(_walk, 1.5 * delta)
	for slate in slates:
		if slate.standing and at.distance_to(slate.at) < 1.9:
			at = slate.at + (at - slate.at).normalized() * 1.9
	_body.speed = before.distance_to(at) / maxf(delta, 0.001)
	_look_at(hero, delta * 3.0)


func _look_at(spot: Vector2, share: float) -> void:
	var way := spot - at
	if way.length() > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.y), minf(1.0, share))


func _teach(hero: Vector2) -> void:
	_last = Move.GROUP if _last == Move.QUIZ else Move.QUIZ
	var all := _everyone()
	if all.size() < 3:
		_left = 1.0
		return
	Sfx.play("boss_windup", at)
	if _last == Move.GROUP:
		# The most battered board gets the group.
		var boards := standing()
		boards.sort_custom(func(a: Slate, b: Slate) -> bool: return a.health < b.health)
		_board = boards[0]
		move = Move.GROUP
		_left = float(row["group"]["seconds"]) + float(row["group"]["walk"])
		said.emit(at, "GROUP PROJECT!")
		_body.reach("LeftHand", Vector3(0.62, 0.3, 0.3))
		for i in all.size():
			swarm.command(all[i], _board.at + Vector2.from_angle(TAU * i / all.size() + 0.3) * 2.5, 9.0)
		return
	move = Move.QUIZ
	_struck = false
	_left = float(row["quiz"]["line_up"]) + float(row["quiz"]["delay"])
	said.emit(at, "POP QUIZ!")
	_body.reach("RightHand", Vector3(-0.3, 0.1, 0.62))
	# Across the room, through the hero. They queue at the end that is further away from him.
	var way := Vector2.from_angle(_rng.randf_range(-0.5, 0.5) + (PI * 0.5 if _rng.randf() < 0.4 else 0.0))
	var ends: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		var end := hero
		while arena.grow(-1.0).has_point(end + way * side * 0.5) and end.distance_to(hero) < float(row["quiz"]["length"]) * 0.5:
			end += way * side * 0.5
		ends.append(end)
	if ends[0].distance_to(hero) < ends[1].distance_to(hero):
		ends.reverse()
	_lane = ends
	var back := (ends[1] - ends[0]).normalized()
	for i in all.size():
		swarm.command(all[i], ends[0] + back * 0.9 * floorf(i / 2.0) + back.orthogonal() * (0.55 if i % 2 else -0.55), 9.0)
	warnings.lane(ends[0], ends[1], float(row["quiz"]["width"]), _left, float(row["quiz"]["damage"]))


func _quiz() -> void:
	if _left <= 0.0 and not _struck:
		_struck = true
		_left = 0.01 + _lane[0].distance_to(_lane[1]) / float(row["quiz"]["speed"])
		Sfx.play("screech", _lane[0])
		for tag: int in _everyone():
			swarm.command(tag, _lane[1], float(row["quiz"]["speed"]))
	elif _left <= 0.0:
		_rest()


func _group_project(delta: float) -> void:
	# Only one of them works. Without him the board stays as it is.
	var all := _everyone()
	if _left < float(row["group"]["seconds"]) and not all.is_empty():
		_board.health = minf(_board.most, _board.health + float(row["group"]["repair"]) * delta)
	if _left <= 0.0:
		said.emit(_board.at, "ONE OF THEM DID IT")
		_rest()


func _rest() -> void:
	move = Move.TEACH
	_board = null
	_left = float(row["pause_seconds"])
	_body.relax()
	for tag: int in _everyone():
		swarm.command(tag, Vector2.INF)


func _stare() -> void:
	move = Move.STARE
	_left = float(row["stare_seconds"])
	_body.lean = 0.3
	_body.reach("LeftHand", Vector3(0.3, 0.42, 0.34))
	_body.reach("RightHand", Vector3(-0.3, 0.42, 0.34))
	said.emit(at, "LOOK INTO MY EYES...")
	Sfx.play("boss_windup", at)


func _lose_the_debate() -> void:
	move = Move.STUNNED
	open = true
	_left = float(row["stun_seconds"])
	_body.lean = 0.55
	_body.reach("LeftHand", Vector3(0.24, 0.3, 0.2))
	_body.reach("RightHand", Vector3(-0.24, 0.3, 0.2))
	_body.arguing = 0.5
	said.emit(at, "WHY ARE YOU SO CALM?!")
	shook.emit(0.4)
	Sfx.play("boss_phase", at)


func _new_term() -> void:
	open = false
	_body.arguing = 0.0
	_body.lean = 0.0
	for slate in slates:
		_stand(slate, true)
	_spawn_in = 0.3
	said.emit(at, "NEW TERM. NEW RULES.")
	_rest()
	_left = 2.0


func _everyone() -> Array:
	return _students[0] + _students[1] + _students[2]


func _show_gaze(hero: Vector2) -> void:
	var gap := hero - at
	_gaze.global_position = Vector3(at.x + gap.x * 0.5, 1.72, at.y + gap.y * 0.5)
	_gaze.global_rotation = Vector3(0, atan2(gap.x, gap.y), 0)
	_gaze.scale = Vector3(1.0 + 0.4 * sin(_left * 30.0), 1, maxf(0.1, gap.length()))


func _build() -> void:
	add_child(_body)
	add_child(Foe.solid(Vector3(1.0, 2, 0.8)))
	for i in LESSONS.size():
		var slate := Slate.new()
		slate.index = i
		slate.radius = 1.5
		slate.most = float(row["board_health"])
		slate.health = slate.most
		slate.top_level = true
		slate.was_hit.connect(_hit_slate.bind(slate))
		_draw_slate(slate)
		slate.add_child(slate.whole)
		slate.add_child(slate.broken)
		slate.add_child(slate.body)
		slate.broken.visible = false
		add_child(slate)
		slates.append(slate)
	var stars := Mason.new()
	for i in 6:
		var spot := Vector2.from_angle(TAU * i / 6.0) * 0.7
		stars.ball(Vector3(spot.x, 2.35, spot.y), Vector3.ONE * 0.14, Color("ffe27a"), 6, 4)
	_stars.add_child(stars.finish(true, 1.3))
	_stars.visible = false
	add_child(_stars)
	var beam := BoxMesh.new()
	beam.size = Vector3(0.16, 0.05, 1)
	_gaze.mesh = beam
	_gaze.material_override = Arena.paint(Color(VIOLET, 0.7))
	_gaze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gaze.visible = false
	_gaze.top_level = true
	add_child(_gaze)


static func _draw_slate(slate: Slate) -> void:
	var wood := Color("8a5f3d")
	var mason := Mason.new()
	for x: float in [-1.35, 1.35]:
		mason.box(Vector3(x, 0, -0.25), Vector3(0.14, 2.3, 0.14), wood.darkened(0.15))
		mason.box(Vector3(x, 0, 0), Vector3(0.16, 0.14, 1.1), wood.darkened(0.25))
	# The board leans back, so the camera can read it.
	var low := Vector3(0, 0.6, 0.42)
	var high := Vector3(0, 2.35, -0.5)
	var wide := Vector3(1.6, 0, 0)
	mason.quad(low - wide * 1.07 + Vector3(0, -0.12, 0.02), high - wide * 1.07 + Vector3(0, 0.08, -0.08), high + wide * 1.07 + Vector3(0, 0.08, -0.08), low + wide * 1.07 + Vector3(0, -0.12, 0.02), wood)
	var up := Vector3(0, 0.03, 0.03)
	mason.quad(low - wide + up, high - wide + up, high + wide + up, low + wide + up, Color("274a3c"))
	mason.box(low + Vector3(0, -0.1, 0.06), Vector3(3.0, 0.07, 0.16), wood.lightened(0.1))
	slate.whole.add_child(mason.finish())
	var label := Label3D.new()
	label.text = LESSONS[slate.index]
	label.font = Look.LOUD
	label.font_size = 72
	label.pixel_size = 0.0088
	label.outline_size = 0
	label.modulate = Color("e6efe2")
	label.position = (low + high) * 0.5 + Vector3(0, 0.05, 0.06)
	label.rotation.x = -atan2(0.92, 1.75)
	slate.whole.add_child(label)
	var rim := Mason.new()
	rim.quad(low - wide * 1.12 + Vector3(0, -0.2, 0), low - wide * 1.12 + Vector3(0, -0.13, 0.06), low + wide * 1.12 + Vector3(0, -0.13, 0.06), low + wide * 1.12 + Vector3(0, -0.2, 0), VIOLET)
	slate.whole.add_child(rim.finish(true, 1.8))
	var bits := Mason.new()
	for i in 7:
		bits.box(Vector3(sin(i * 2.1) * 1.2, 0.02 + i * 0.02, cos(i * 3.3) * 0.5), Vector3(0.7, 0.06, 0.35), Color("274a3c") if i % 2 else wood, i * 1.3)
	slate.broken.add_child(bits.finish())
