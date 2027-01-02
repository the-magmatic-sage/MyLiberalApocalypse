class_name Elites
extends Node3D
## The few zombies with a job: Lantern Bearers, Fact Checkers and Tenure's students. They are rows of the
## swarm like everyone else. This draws what they carry, and lets a Fact Checker dispute the gun in hand.

signal said(at: Vector2, text: String)

const MOST := 24
const VIOLET := Color(0.74, 0.4, 1.0)
const PALE := Color(1.0, 0.93, 0.66)
const RED := Color(1.0, 0.25, 0.2)
const CLAIMS: Array[String] = ["THAT GUN IS MISLEADING!", "MISSING CONTEXT!", "SOURCE?", "MOSTLY FALSE!"]

var _swarm: Swarm
var _player: Player
var _views: Dictionary[int, MultiMeshInstance3D] = {}
var _tether := MeshInstance3D.new()
var _age := 0.0
var _claims := 0
var _sight := float(Db.row("enemies", "fact_checker")["sight"])


func _init(swarm: Swarm, player: Player) -> void:
	_swarm = swarm
	_player = player
	player.disputed_power = float(Db.row("enemies", "fact_checker")["dispute"])


func _ready() -> void:
	_views[Swarm.Kind.LANTERN] = _view(_lantern())
	_views[Swarm.Kind.CHECKER] = _view(_clipboard())
	_views[Swarm.Kind.STUDENT] = _view(_spiral())
	var beam := BoxMesh.new()
	beam.size = Vector3(0.07, 0.03, 1)
	_tether.mesh = beam
	_tether.material_override = Arena.paint(Color(RED, 0.55))
	_tether.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tether.visible = false
	add_child(_tether)


## A Fact Checker who can see the hero disputes the gun in hand, and only that one.
func step(hero: Vector2) -> void:
	var checker := Vector2.INF
	for i in _swarm.rows_of(Swarm.Kind.CHECKER):
		var at := _swarm.position_of(i)
		if at.distance_to(hero) < minf(_sight, checker.distance_to(hero)) and _swarm.nav.shot_length(at, (hero - at).normalized(), at.distance_to(hero)) >= at.distance_to(hero):
			checker = at
	if checker == Vector2.INF:
		_player.disputed = -1
	elif _player.disputed < 0:
		_player.disputed = _player.weapon_index
		said.emit(checker, CLAIMS[_claims % CLAIMS.size()])
		_claims += 1
	_tether.visible = _player.disputed >= 0
	if _tether.visible:
		var gap := hero - checker
		_tether.position = Vector3(checker.x + gap.x * 0.5, 1.3, checker.y + gap.y * 0.5)
		_tether.rotation.y = atan2(gap.x, gap.y)
		_tether.scale.z = maxf(0.1, gap.length())


func _process(delta: float) -> void:
	_age += delta
	for kind: int in _views:
		var rows := _swarm.rows_of(kind)
		var many := _views[kind].multimesh
		many.visible_instance_count = mini(rows.size(), MOST)
		for n in many.visible_instance_count:
			var at := _swarm.position_of(rows[n])
			var face := _swarm.facing_of(rows[n])
			var turn := Basis(Vector3.UP, atan2(face.x, face.y))
			if kind == Swarm.Kind.STUDENT:
				turn = Basis(Vector3.UP, _age * 3.0 + n)
			many.set_instance_transform(n, Transform3D(turn, Vector3(at.x, 0.04 * sin(_age * 7.0 + n), at.y)))


func _view(mesh: Mesh) -> MultiMeshInstance3D:
	var view := MultiMeshInstance3D.new()
	view.multimesh = MultiMesh.new()
	view.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	view.multimesh.use_colors = true  # Without them the web renderer draws everything black.
	view.multimesh.mesh = mesh
	view.multimesh.instance_count = MOST
	view.multimesh.visible_instance_count = 0
	for i in MOST:
		view.multimesh.set_instance_color(i, Color.WHITE)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 5, 120))
	add_child(view)
	return view


## A lamp on a long pole, and the ring on the ground inside which everybody matters.
static func _lantern() -> Mesh:
	var mason := Mason.new()
	var hand := Vector3(-0.42, 0, 0.25)
	mason.column(hand, 0.035, 0.03, 3.0, Color("8a5f3d"), 6)
	mason.box(hand + Vector3(0, 2.95, 0.12), Vector3(0.06, 0.06, 0.5), Color("8a5f3d"))
	mason.box(hand + Vector3(0, 2.25, 0.34), Vector3(0.44, 0.07, 0.44), Color("4a4438"))
	mason.box(hand + Vector3(0, 2.32, 0.34), Vector3(0.34, 0.46, 0.34), PALE * 2.0)
	mason.column(hand + Vector3(0, 2.78, 0.34), 0.32, 0.05, 0.2, Color("4a4438"), 6)
	var reach := float(Db.row("enemies", "lantern_bearer")["guard_radius"])
	for i in 48:
		var one := Vector3(cos(TAU * i / 48.0), 0, sin(TAU * i / 48.0))
		var two := Vector3(cos(TAU * (i + 1) / 48.0), 0, sin(TAU * (i + 1) / 48.0))
		var up := Vector3(0, 0.09, 0)
		mason.quad(two * (reach - 0.14) + up, two * reach + up, one * reach + up, one * (reach - 0.14) + up, PALE)
	return mason.finish(true).mesh


## A clipboard, a red pen and a stamp that says no before anyone has asked.
static func _clipboard() -> Mesh:
	var mason := Mason.new()
	mason.box(Vector3(0.28, 1.05, 0.5), Vector3(0.5, 0.66, 0.05), Color("8a5f3d"), 0.2)
	mason.box(Vector3(0.28, 1.08, 0.535), Vector3(0.42, 0.56, 0.02), Color("f4efe0"), 0.2)
	for side: float in [-1.0, 1.0]:
		# The cross over his head, seen from above and from the front.
		var along := Vector3(0.34, 0, 0.34 * side)
		var wide := Vector3(0.1, 0, -0.1 * side)
		var up := Vector3(0, 2.55, 0)
		mason.quad(up - along - wide, up - along + wide, up + along + wide, up + along - wide, RED * 1.7)
		mason.quad(up + along - wide, up + along + wide, up - along + wide, up - along - wide, RED * 1.7)
	return mason.finish(true).mesh


## The spiral that turns over a student who is being lectured.
static func _spiral() -> Mesh:
	var mason := Mason.new()
	for i in 26:
		var a := i * 0.42
		var b := (i + 1) * 0.42
		var one := Vector3(cos(a), 0, sin(a)) * (0.06 + a * 0.042) + Vector3(0, 2.3, 0)
		var two := Vector3(cos(b), 0, sin(b)) * (0.06 + b * 0.042) + Vector3(0, 2.3, 0)
		var out := (one - Vector3(0, 2.3, 0)).normalized() * 0.06
		mason.quad(one - out, two - out, two + out, one + out, VIOLET * 1.6)
	return mason.finish(true).mesh
