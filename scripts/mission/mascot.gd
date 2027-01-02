class_name Mascot
extends Foe
## An inflatable lawn mascot that broadcasts the Current Thing. It has three layers of air. Before
## each one a shield comes up, which only runs down while the hero stands close. So it cannot be rushed.

signal layer_popped(left: int)
signal popped

enum Phase { ASLEEP, SHIELD, SOFT, FLAT }

const PINK := Color("f27fb0")
const PALE := Color("ffd3e2")
const DARK := Color("4a3550")
const CYAN := Color(0.35, 0.95, 1.0)

var phase := Phase.ASLEEP
var layers := 3
var shield_left := 0.0
var health := 0.0

var _name := ""
var _rules: Dictionary
var _balloon: MeshInstance3D
var _dome := MeshInstance3D.new()
var _body := Foe.solid(Vector3(2, 2, 2))
var _ring := MeshInstance3D.new()
var _age := 0.0
var _jolt := 0.0


func _init(kind: String, rules: Dictionary) -> void:
	_rules = rules
	_name = kind
	radius = 1.5
	open = false
	layers = int(rules["layers"])
	var mason := Mason.new()
	match kind:
		"armadillo":
			_armadillo(mason)
		"cactus":
			_cactus(mason)
		_:
			_longhorn(mason)
	_balloon = mason.finish()
	add_child(_balloon)
	add_child(_body)
	var bubble := SphereMesh.new()
	bubble.radius = 2.7
	bubble.height = 5.4
	bubble.radial_segments = 20
	bubble.rings = 10
	_dome.mesh = bubble
	_dome.material_override = Arena.paint(Color(CYAN, 0.22))
	_dome.position.y = 1.6
	add_child(_dome)
	var circle := TorusMesh.new()
	circle.inner_radius = float(rules["signal_radius"]) - 0.25
	circle.outer_radius = float(rules["signal_radius"])
	circle.rings = 64
	circle.ring_segments = 4
	_ring.mesh = circle
	_ring.scale.y = 0.1
	_ring.position.y = 0.06
	_ring.material_override = Arena.paint(Color(CYAN, 0.6))
	add_child(_ring)
	for view: MeshInstance3D in [_dome, _ring]:
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func step(delta: float, hero: Vector2) -> void:
	_age += delta
	_jolt = maxf(0.0, _jolt - delta * 4.0)
	var near := hero.distance_to(at) <= float(_rules["signal_radius"])
	if phase == Phase.ASLEEP and near:
		_raise_shield()
	elif phase == Phase.SHIELD and near:
		shield_left -= delta
		if shield_left <= 0.0:
			phase = Phase.SOFT
			open = true
			health = float(_rules["layer_health"])
	_dome.visible = phase in [Phase.ASLEEP, Phase.SHIELD]
	_ring.visible = phase != Phase.FLAT
	_body.collision_layer = 0 if phase == Phase.FLAT else 1
	(_dome.material_override as StandardMaterial3D).albedo_color.a = 0.16 + 0.1 * sin(_age * 6.0) * (1.0 if near else 0.3)
	# Full of air it stands 4 m tall. Each lost layer shrinks it.
	var air := 0.55 + 0.15 * layers if phase != Phase.FLAT else 0.0
	var wobble := 0.03 * sin(_age * 3.0) + 0.14 * _jolt * sin(_age * 40.0)
	var goal := Vector3(air * (1.0 - wobble), air * (1.0 + wobble), air * (1.0 - wobble)) if air > 0.0 else Vector3(1.35, 0.07, 1.35)
	_balloon.scale = _balloon.scale.lerp(goal, minf(1.0, delta * 9.0))


func take_hit(amount: float) -> void:
	if phase != Phase.SOFT:
		return
	super(amount)
	_jolt = 1.0
	health -= amount
	if health > 0.0:
		return
	layers -= 1
	open = false
	layer_popped.emit(layers)
	if layers > 0:
		_raise_shield()
	else:
		phase = Phase.FLAT
		popped.emit()


## Already beaten before this checkpoint.
func flatten() -> void:
	phase = Phase.FLAT
	layers = 0
	open = false


func title() -> String:
	return "" if phase == Phase.FLAT else "THE " + _name.to_upper()


func hint() -> String:
	match phase:
		Phase.ASLEEP:
			return "GET CLOSE"
		Phase.SHIELD:
			return "STAY CLOSE  %d" % ceili(shield_left)
	return "POP IT!"


func share() -> float:
	match phase:
		Phase.SHIELD:
			return shield_left / float(_rules["shield_seconds"])
		Phase.SOFT:
			return health / float(_rules["layer_health"])
	return 1.0


func stages() -> Vector2i:
	return Vector2i(layers, int(_rules["layers"]))


func status() -> String:
	match phase:
		Phase.SHIELD:
			return "Stay close! Shield drops in %ds" % ceili(shield_left)
		Phase.SOFT:
			return "Shield down. Pop it!"
	return ""


func _raise_shield() -> void:
	phase = Phase.SHIELD
	shield_left = float(_rules["shield_seconds"])


static func _eyes(mason: Mason, where: Vector3, apart: float, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		mason.ball(where + Vector3(side * apart, 0, 0), Vector3.ONE * size, Color.WHITE, 8, 5)
		mason.ball(where + Vector3(side * apart, 0, size * 0.7), Vector3.ONE * size * 0.5, DARK, 6, 4)


static func _hat(mason: Mason, where: Vector3, size: float) -> void:
	var felt := Color("f6e6c8")
	mason.column(where, size, size * 1.05, 0.1, felt, 14)
	mason.column(where + Vector3(0, 0.1, 0), size * 0.55, size * 0.42, size * 0.6, felt, 12)
	mason.column(where + Vector3(0, 0.1, 0), size * 0.58, size * 0.57, size * 0.14, DARK, 12)


static func _armadillo(mason: Mason) -> void:
	for i in 5:
		mason.ball(Vector3(0, 1.3, 0.1 - 0.5 * (i - 1.5)), Vector3(1.25 - 0.1 * absf(i - 2), 1.25 - 0.12 * absf(i - 2), 0.42), PINK if i % 2 == 0 else PALE, 12, 7)
	mason.ball(Vector3(0, 1.9, 1.15), Vector3(0.62, 0.6, 0.72), PALE, 10, 6)
	mason.ball(Vector3(0, 1.72, 1.85), Vector3(0.3, 0.26, 0.45), PINK, 8, 5)
	_eyes(mason, Vector3(0, 2.12, 1.62), 0.26, 0.17)
	for side: float in [-1.0, 1.0]:
		mason.ball(Vector3(side * 0.5, 2.45, 0.85), Vector3(0.16, 0.42, 0.14), PINK, 7, 5)
		mason.ball(Vector3(side * 0.8, 0.35, 0.8), Vector3(0.36, 0.4, 0.46), PALE, 8, 5)
		mason.ball(Vector3(side * 0.8, 0.35, -0.8), Vector3(0.36, 0.4, 0.46), PALE, 8, 5)
	_hat(mason, Vector3(0, 2.45, 1.1), 0.75)


static func _cactus(mason: Mason) -> void:
	mason.ball(Vector3(0, 1.8, 0), Vector3(0.85, 1.8, 0.85), PINK, 12, 9)
	for side: float in [-1.0, 1.0]:
		mason.ball(Vector3(side * 1.1, 1.6 + side * 0.25, 0), Vector3(0.7, 0.36, 0.36), PINK, 9, 6)
		mason.ball(Vector3(side * 1.55, 2.25 + side * 0.25, 0), Vector3(0.36, 0.85, 0.36), PINK, 9, 6)
	for i in 9:
		mason.ball(Vector3(sin(i * 2.4) * 0.62, 0.7 + i * 0.27, 0.62), Vector3.ONE * 0.08, PALE, 5, 4)
	_eyes(mason, Vector3(0, 2.45, 0.72), 0.3, 0.22)
	mason.ball(Vector3(0, 2.05, 0.8), Vector3(0.3, 0.1, 0.1), DARK, 7, 4)
	_hat(mason, Vector3(0, 3.35, 0), 0.9)
	# The lasso.
	for i in 14:
		var spot := Vector2.from_angle(TAU * i / 14.0) * 0.7
		mason.ball(Vector3(1.55 + spot.x, 3.7 + spot.y * 0.35, spot.y), Vector3.ONE * 0.12, Color("f6e6c8"), 5, 4)


static func _longhorn(mason: Mason) -> void:
	mason.ball(Vector3(0, 1.5, -0.4), Vector3(1.1, 1.0, 1.5), PINK, 12, 7)
	for x: float in [-0.6, 0.6]:
		for z: float in [-1.2, 0.5]:
			mason.ball(Vector3(x, 0.5, z), Vector3(0.3, 0.65, 0.3), PALE, 8, 5)
	mason.ball(Vector3(0, 2.4, 1.0), Vector3(0.62, 0.72, 0.62), PALE, 10, 6)
	mason.ball(Vector3(0, 2.0, 1.5), Vector3(0.45, 0.34, 0.36), PINK, 9, 5)
	for side: float in [-1.0, 1.0]:
		mason.ball(Vector3(side * 1.1, 2.95, 0.9), Vector3(0.75, 0.17, 0.17), Color("f6e6c8"), 8, 5)
		mason.ball(Vector3(side * 1.95, 3.2, 0.9), Vector3(0.3, 0.3, 0.14), Color("f6e6c8"), 8, 5)
		mason.box(Vector3(side * 0.3, 2.42, 1.55), Vector3(0.5, 0.28, 0.12), DARK)  # Sunglasses
	mason.box(Vector3(0, 2.54, 1.57), Vector3(0.9, 0.08, 0.1), DARK)
