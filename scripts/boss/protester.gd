class_name Protester
extends Foe
## One of the twins: a slab of muscle with neon hair, a sign that never says the same thing twice, and a
## megaphone. It walks, slams, shouts, throws barricades and sits down. The Occupation decides when.

enum Move { WALK, SLAM, SHOUT, THROW, SIT, HELD, FIGHT, DOWN }

const SLOGANS: Array[String] = ["TEAR IT\nDOWN", "KEEP\nIT UP", "LISTEN\nTO US", "STOP\nTALKING", "NO MORE\nRULES", "WHERE IS\nTHE MANAGER"]
const SHIELD := Color(0.35, 0.85, 1.0)

var move := Move.WALK
var left := 0.0
## How much of the shared health it has lost.
var taken := 0.0
## The barricade it is stuck at.
var held_by: Dictionary = {}
var facing := Vector2(0, 1)
## Where the attack goes that is being wound up.
var mark := Vector2.ZERO
var moves_made := 0
var body: BossBody

var _slogan := 0
var _labels: Array[Label3D] = []
var _bow := MeshInstance3D.new()
var _solid := Foe.solid(Vector3(1.9, 2.6, 1.5))
var _stars := Node3D.new()
var _age := 0.0
## Seconds until the arms come back up after a blow.
var _settle := 0.0


func _init(hair: Color, glow: Color, first_slogan: int) -> void:
	radius = 1.35
	top_level = true
	_slogan = first_slogan
	body = BossBody.new("protester", hair, glow)
	add_child(body)
	add_child(_solid)
	body.give("RightHand", _sign())
	body.give("LeftHand", _megaphone())
	_build_marks()
	carry()


func carry() -> void:
	body.haste = 6.0
	body.lean = 0.12
	body.sitting = 0.0
	body.reach("RightHand", Vector3(-1.12, -0.2, 0.55), Vector3(0.12, 0, 0.1))
	body.reach("LeftHand", Vector3(0.98, -0.52, 0.45), Vector3(0.5, 0.2, 0))


func start(new_move: Move, seconds: float) -> void:
	move = new_move
	left = seconds
	match move:
		Move.WALK:
			carry()
		Move.SLAM:
			next_slogan()
			body.lean = -0.25
			body.reach("RightHand", Vector3(-0.62, 1.22, -0.05), Vector3(-0.7, 0, 0))
			body.reach("LeftHand", Vector3(0.9, 0.7, 0.3))
		Move.SHOUT:
			body.lean = 0.05
			body.reach("LeftHand", Vector3(0.34, 0.5, 1.0))
		Move.THROW:
			body.lean = -0.3
			body.reach("LeftHand", Vector3(0.75, 1.3, -0.2))
			body.reach("RightHand", Vector3(-0.85, 1.2, -0.2), Vector3(-0.5, 0, 0))
		Move.SIT:
			body.sitting = 1.0
			body.lean = 0.0
			body.reach("RightHand", Vector3(-1.0, 0.1, 0.45))
			body.reach("LeftHand", Vector3(0.6, -0.7, 0.7))
		Move.HELD:
			body.lean = 0.4
			body.reach("LeftHand", Vector3(0.7, -0.3, 0.9))
		Move.DOWN:
			open = false
			body.sitting = 1.0
			body.lean = 0.9
			body.haste = 3.0
			body.reach("RightHand", Vector3(-1.1, -0.5, 0.6), Vector3(1.5, 0.6, 0))
			body.reach("LeftHand", Vector3(0.9, -0.6, 0.6))
			_solid.collision_layer = 0


## The blow itself: everything comes down.
func strike() -> void:
	_settle = 0.45
	body.haste = 22.0
	body.lean = 0.55
	body.reach("RightHand", Vector3(-0.42, -0.35, 1.05), Vector3(1.5, 0, 0))
	body.reach("LeftHand", Vector3(0.7, -0.3, 0.8))


func next_slogan() -> void:
	_slogan = (_slogan + 1) % SLOGANS.size()
	for label in _labels:
		label.text = SLOGANS[_slogan]


func slogan() -> String:
	return SLOGANS[_slogan].replace("\n", " ") + "!"


func look_at_spot(spot: Vector2, share: float) -> void:
	var way := spot - at
	if way.length() > 0.3:
		facing = Vector2.from_angle(lerp_angle(facing.angle(), way.angle(), minf(1.0, share)))
	rotation.y = atan2(facing.x, facing.y)


func show_marks(delta: float, buffed: bool) -> void:
	_age += delta
	if _settle > 0.0:
		_settle -= delta
		if _settle <= 0.0 and move == Move.WALK:
			carry()
	_bow.visible = move == Move.SIT
	_stars.visible = move in [Move.FIGHT, Move.HELD]
	_stars.rotation.y += delta * 4.0
	body.arguing = 1.0 if move == Move.FIGHT else 0.0
	if move == Move.FIGHT:
		# Waving the sign at each other, out of step.
		var wave := sin(_age * 11.0)
		body.haste = 12.0
		body.lean = 0.2 + 0.2 * wave
		body.reach("RightHand", Vector3(-0.6, 0.75 - 0.5 * wave, 0.75), Vector3(0.4 + 0.5 * wave, 0, 0))
		body.reach("LeftHand", Vector3(0.6, 0.1 + 0.4 * wave, 0.95))
	body.shine(0.9 if move == Move.SIT else (0.7 if buffed else 0.0), SHIELD if move == Move.SIT else Color(1.0, 0.55, 0.9))


func _sign() -> Node3D:
	var holder := Node3D.new()
	var mason := Mason.new()
	mason.box(Vector3(0, -0.5, 0), Vector3(0.1, 1.8, 0.1), Color("8a5f3d"))
	mason.box(Vector3(0, 1.3, 0), Vector3(1.9, 1.15, 0.09), Color("f1ecdc"))
	mason.box(Vector3(0, 1.26, 0), Vector3(1.98, 1.23, 0.06), Color("3a3944"))
	holder.add_child(mason.finish())
	for side: float in [0.0, PI]:
		var label := Label3D.new()
		label.text = SLOGANS[_slogan]
		label.font = Look.LOUD
		label.font_size = 80
		label.pixel_size = 0.0058
		label.outline_size = 0
		label.modulate = Color("25202c")
		label.double_sided = false
		label.rotation.y = side
		label.position = Vector3(0, 1.87, 0.055 if side == 0.0 else -0.055)
		holder.add_child(label)
		_labels.append(label)
	return holder


func _megaphone() -> Node3D:
	var holder := Node3D.new()
	var mason := Mason.new()
	mason.column(Vector3.ZERO, 0.11, 0.13, 0.28, Color("c4472f"), 10)
	mason.column(Vector3(0, 0.28, 0), 0.13, 0.42, 0.55, Color("f1ecdc"), 14, false)
	mason.column(Vector3(0, 0.8, 0), 0.43, 0.45, 0.06, Color("c4472f"), 14, false)
	var view := mason.finish()
	view.rotation.x = PI / 2
	view.position = Vector3(0, 0.12, -0.1)
	holder.add_child(view)
	return holder


func _build_marks() -> void:
	# The sit-in's front: nothing gets through here.
	var bow := Mason.new()
	for i in 14:
		var a := lerpf(-1.35, 1.35, i / 14.0)
		var b := lerpf(-1.35, 1.35, (i + 1) / 14.0)
		var one := Vector3(sin(a), 0, cos(a)) * 2.0
		var two := Vector3(sin(b), 0, cos(b)) * 2.0
		for y: float in [0.1, 0.75, 1.4]:
			bow.quad(one + Vector3(0, y, 0), one + Vector3(0, y + 0.14, 0), two + Vector3(0, y + 0.14, 0), two + Vector3(0, y, 0), SHIELD)
	_bow = bow.finish(true, 1.5)
	_bow.visible = false
	add_child(_bow)
	var stars := Mason.new()
	for i in 6:
		var spot := Vector2.from_angle(TAU * i / 6.0) * 1.1
		stars.ball(Vector3(spot.x, 3.5, spot.y), Vector3.ONE * 0.18, Color("ffe27a"), 6, 4)
	_stars.add_child(stars.finish(true, 1.3))
	_stars.visible = false
	add_child(_stars)
