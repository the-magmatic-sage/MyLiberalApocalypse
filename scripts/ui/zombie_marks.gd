class_name ZombieMarks
extends Control
## Everything the display says about ordinary zombies: who is being aimed at, how hurt they are,
## a number for every hit, and a tick on the cursor. Drawn on the screen in one go, so 300 zombies cost nothing extra.

const MOST_NUMBERS := 28
const NUMBER_TIME := 0.55
## Hits this close together in place and time add up to one number.
const MERGE_SPACE := 0.9
const MERGE_TIME := 0.1
const TICK_TIME := 0.14
## How near the cursor a zombie must be to be the one aimed at, in metres, and how long it is remembered.
const AIM_SPACE := 1.0
const REMEMBER := 0.5
const SETTLE := 0.12

## Nobody is only a follower. Jobs and hobbies, never who somebody is.
const NAMES: Array[String] = ["Skyler", "Brayden", "Moss", "Juniper", "Kyle", "Tatum", "Sage", "Dakota", "Bryce", "Willow", "Tanner", "Indigo",
	"Parker", "Clover", "Chase", "Ember", "Blake", "Meadow", "Hunter", "Sloane"]
const JOBS: Array[String] = ["podcast guest", "unpaid intern", "slam poet", "hall monitor", "thread reader", "vibes consultant", "kombucha brewer",
	"comment section", "sticker collector", "petition holder", "assistant to the assistant", "ukulele owner", "bike lane expert",
	"webinar host", "font critic", "group project leader", "houseplant parent", "email signature"]

## The ones to know about say what they do instead of a name.
const TIPS := {"lantern_bearer": "shields the others", "fact_checker": "halves one gun's damage", "student": "smash a board to free some"}


class Number:
	var at := Vector2.ZERO
	var amount := 0.0
	var age := 0.0
	var critical := false
	var last := false


var _numbers: Array[Number] = []
var _game: Main
var _tick := 0.0
var _tick_kills := false
var _aimed := -1.0
var _aimed_row := -1
var _aimed_for := 0.0
var _unseen_for := 0.0
var _drawn := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func struck(at: Vector2, amount: float, left: float) -> void:
	_tick = TICK_TIME
	_tick_kills = left <= 0.0 or (_tick_kills and _tick > 0.0)
	if not Settings.hit_numbers:
		return
	for i in range(_numbers.size() - 1, -1, -1):
		var old := _numbers[i]
		if old.age < MERGE_TIME and old.at.distance_to(at) < MERGE_SPACE:
			old.amount += amount
			old.last = old.last or left <= 0.0
			return
	if _numbers.size() == MOST_NUMBERS:
		_numbers.pop_front()
	var number := Number.new()
	number.at = at
	number.amount = amount
	number.last = left <= 0.0
	_numbers.append(number)


## A critical hit makes the number that was just written a big one.
func critical(at: Vector2) -> void:
	for i in range(_numbers.size() - 1, -1, -1):
		if _numbers[i].age < MERGE_TIME and _numbers[i].at.distance_to(at) < 2.5:
			_numbers[i].critical = true
			return


func clear() -> void:
	_numbers.clear()
	_aimed = -1.0
	_tick = 0.0


func refresh(game: Main, delta: float) -> void:
	_game = game
	_tick = maxf(0.0, _tick - delta)
	if _tick == 0.0:
		_tick_kills = false
	for number in _numbers:
		number.age += delta
	_numbers = _numbers.filter(func(one: Number) -> bool: return one.age < NUMBER_TIME)
	_look_for_target(delta)
	var busy := _aimed >= 0.0 or not _numbers.is_empty() or _tick > 0.0 or game.player.weapon().is_reloading()
	if busy or _drawn:
		_drawn = busy
		queue_redraw()


func _look_for_target(delta: float) -> void:
	var swarm := _game.swarm
	var spot := _game.player.figure.looking
	_aimed_row = swarm.nearest(Vector2(spot.x, spot.z), AIM_SPACE)
	if _aimed_row >= 0:
		var seed_now := swarm.seed_of(_aimed_row)
		_aimed_for = _aimed_for + delta if seed_now == _aimed else 0.0
		_aimed = seed_now
		_unseen_for = 0.0
		return
	_unseen_for += delta
	if _unseen_for > REMEMBER:
		_aimed = -1.0
	elif _aimed >= 0.0:
		# The cursor slipped off. Keep to the same zombie while it is near.
		for i in swarm.query_circle(Vector2(spot.x, spot.z), AIM_SPACE * 3.0):
			if swarm.seed_of(i) == _aimed:
				_aimed_row = i


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if _game == null or camera == null:
		return
	if _aimed_row >= 0 and _aimed_row < _game.swarm.count:
		_draw_aimed(camera)
	for number in _numbers:
		_draw_number(camera, number)
	if not _game.player.by_stick:
		_draw_cursor(get_local_mouse_position())


func _draw_aimed(camera: Camera3D) -> void:
	var at := _game.swarm.position_of(_aimed_row)
	var feet := camera.unproject_position(Vector3(at.x, 0.0, at.y))
	var head := camera.unproject_position(Vector3(at.x, 1.95, at.y))
	var half := maxf(26.0, (feet.y - head.y) * 0.42)
	var share := _game.swarm.health_share(_aimed_row)
	# Four corners around the body.
	for x: float in [-1.0, 1.0]:
		for end: Array in [[head.y - 6, 1.0], [feet.y + 8, -1.0]]:
			var corner := Vector2((head.x + feet.x) * 0.5 + half * x, end[0])
			# A quarter of a circle, so the four of them hug the body.
			var points := PackedVector2Array()
			for step in 7:
				var turn := PI * 0.5 * step / 6.0
				points.append(corner + Vector2(-x * 17.0 * (1.0 - sin(turn)), 17.0 * float(end[1]) * (1.0 - cos(turn))))
			draw_polyline(points, Look.INK, 8.0, true)
			draw_polyline(points, Look.RED, 4.0, true)
	var bar := Rect2(head.x - 38, head.y - 26, 76, 9)
	draw_style_box(Look.slab(Look.INK), bar.grow(3))
	draw_style_box(Look.slab(Look.RED), Rect2(bar.position, Vector2(maxf(3.0, bar.size.x * share), bar.size.y)))
	if _aimed_for > SETTLE:
		var id := _game.swarm.id_of(_aimed_row)
		var who := name_of(_aimed) if id == "follower" else "%s, %s" % [Db.row("enemies", id)["name"], TIPS[id]]
		var wide := maxf(112.0, Look.PLAIN.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 20)
		var tag := Rect2(head.x - wide * 0.5, head.y - 84, wide, 48)
		draw_style_box(Look.slab(Look.PAPER, 13, Look.INK, 3), tag.grow(3))
		Look.cap(self, Rect2(tag.position, Vector2(wide, 18)), Look.RED, 10)
		Look.write(self, "HELLO MY NAME IS", tag.position + Vector2(0, 0), 14, Color.WHITE, Look.PLAIN, wide, HORIZONTAL_ALIGNMENT_CENTER)
		Look.write(self, who, tag.position + Vector2(0, 17), 24, Look.INK, Look.PLAIN, wide, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_number(camera: Camera3D, number: Number) -> void:
	var share := number.age / NUMBER_TIME
	var at := camera.unproject_position(Vector3(number.at.x, 2.0, number.at.y)) + Vector2(34, 8.0 - 46.0 * sqrt(share))
	var grown := lerpf(1.5, 1.0, minf(1.0, number.age / 0.08))
	var size_now := int((46 if number.critical else (32 if number.last else 26)) * grown)
	var colour := Look.TAPE if number.critical else (Look.PAPER if number.last else Color(Look.PAPER, 0.85))
	colour.a *= 1.0 - smoothstep(0.6, 1.0, share)
	var text := "%d%s" % [roundi(number.amount), "!" if number.critical else ""]
	draw_string_outline(Look.SLANT, at - Vector2(60, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 120, size_now, 8, Color(Look.INK, colour.a))
	draw_string(Look.SLANT, at - Vector2(60, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 120, size_now, colour)


func _draw_cursor(at: Vector2) -> void:
	if _tick > 0.0:
		var out := 12.0 + 8.0 * (1.0 - _tick / TICK_TIME)
		for i in 4:
			var way := Vector2.from_angle(PI * 0.25 + i * PI * 0.5)
			draw_line(at + way * out, at + way * (out + 13), Look.INK, 8.0, true)
			draw_line(at + way * out, at + way * (out + 13), Look.RED if _tick_kills else Color.WHITE, 4.0, true)
	var weapon := _game.player.weapon()
	if weapon.is_reloading():
		draw_arc(at, 31, 0, TAU, 40, Color(Look.INK, 0.75), 10.0, true)
		draw_arc(at, 31, -PI * 0.5, -PI * 0.5 + TAU * maxf(0.01, weapon.reload_share()), 40, Look.TAPE, 5.0, true)


static func name_of(seed_now: float) -> String:
	var n := int(seed_now * 99991.0)
	return "%s, %s" % [NAMES[n % NAMES.size()], JOBS[(n / NAMES.size()) % JOBS.size()]]
