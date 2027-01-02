class_name Melee
extends Node3D
## What the hero swings on a heavy swing. How hard, how wide and how fast is in data/melee.json.
## It keeps its own time, tells the figure where the right hand goes, and draws the trail of the blow.
## Axes: along the weapon is z, its cutting side is y.

const MODELS := preload("res://assets/weapons/melee.glb")
## What each hero brings along, until the player chooses at the bench.
const OWN := {"chad": "hammer", "dot": "baton", "mark": "axe", "roxy": "bat", "aleika": "cleaver", "red": "machete"}
## The blow is shown for this much of the time before the next swing, and never for longer than this or shorter.
const SHOWN := 0.92
const LONGEST := 0.55
const SHORTEST := 0.22
## The share of that time in which the blow goes round.
const BLOW := 0.42
## A fist round the handle, in the weapon's space: the knuckles (-z) lead at half a right angle.
const FIST := Basis(Vector3(1, 0, 0), Vector3(0, -0.70711, 0.70711), Vector3(0, -0.70711, -0.70711))
const WRIST := Vector3(0.03, -0.064, -0.064)
const TRAIL := 14
## Pieces drawn between two frames of the trail.
const SMOOTH := 4

var id: String
var stats: Dictionary
## 0 with both hands on the gun, 1 with this in the right hand.
var busy := 0.0

var _model: MeshInstance3D
var _raise_time := 1.0
var _raised := -1.0
var _blow := -1.0
var _time := 0.46
var _length := 1.0
var _reach := 3.0
var _ribbon := ImmediateMesh.new()
var _trail := MeshInstance3D.new()
var _edges: Array[PackedVector3Array] = []


func _init(which: String) -> void:
	id = which
	stats = row(which)
	_reach = float(stats["range"])
	_time = clampf(recovery() * SHOWN, SHORTEST, LONGEST)
	var all := MODELS.instantiate()
	_model = all.find_child(which, true, false)
	_model.get_parent().remove_child(_model)
	all.free()
	_model.owner = null
	_model.transform = Transform3D.IDENTITY
	var paint := ShaderMaterial.new()
	paint.shader = GunModel.PAINT
	_model.material_override = paint
	_model.visible = false
	add_child(_model)
	_length = _model.get_aabb().end.z
	_trail.mesh = _ribbon
	_trail.top_level = true
	_trail.material_override = Smoke.glowing()
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 40, 400))
	add_child(_trail)


static func ids() -> Array:
	return Db.table("melee").keys()


static func row(which: String) -> Dictionary:
	return Db.row("melee", which)


static func title(which: String) -> String:
	return row(which)["name"]


## Seconds from the key to the blow, and from the blow to the next swing.
func windup() -> float:
	return float(stats["windup"])


func recovery() -> float:
	return float(stats["recovery"])


## "swing" goes round, "stab" goes straight ahead, and "spin" takes the whole hero along.
func moves() -> String:
	return stats["move"]


## Whether it has an edge that takes heads and arms off.
func cuts() -> bool:
	return stats["sound"] == "chop"


func sound() -> String:
	return "melee_" + str(stats["sound"])


func wind_up(seconds: float) -> void:
	_raise_time = maxf(seconds, 0.01)
	_raised = 0.0
	_blow = -1.0
	_edges.clear()


func swing() -> void:
	_raised = -1.0
	_blow = 0.0


## Called by the figure before it asks for hand().
func step(delta: float) -> void:
	var wanted := 0.0
	if _raised >= 0.0:
		_raised += delta / _raise_time
		wanted = 1.0
		if _raised > 2.0:
			_raised = -1.0  # Knocked out of the swing
	elif _blow >= 0.0:
		_blow += delta / _time
		wanted = 1.0 if _blow < 0.72 else 0.0
		if _blow >= 1.0:
			_blow = -1.0
	busy = move_toward(busy, wanted, delta * 8.0 * maxf(1.0, 0.25 / windup()))
	_model.visible = busy > 0.3
	_model.scale = Vector3.ONE * clampf(busy * 1.6, 0.4, 1.0)
	_draw_trail()


## Where the weapon is, from the right shoulder, for an arm of this length. Forward is z, and the
## arm goes from the hero's right (behind him, when wound up) round to the left.
func hand(arm: float) -> Transform3D:
	var up := smoothstep(0.0, 0.75, _raised) if _raised >= 0.0 else 1.0
	var through := smoothstep(0.0, 1.0, clampf(_blow / BLOW, 0.0, 1.0)) if _blow >= 0.0 else (0.0 if _raised >= 0.0 else 1.0)
	var turned := lerpf(lerpf(-0.5, -1.45, up), 1.15, through)
	if moves() == "stab":
		return _thrust(arm, up, through)
	# The head trails the hand at first and overtakes it at the end: the whip of the wrist.
	var whip := lerpf(-1.0, 0.55, through)
	# High behind the shoulder, down through the middle, and a little up again.
	var height := lerpf(0.3 * up, -0.3, sin(minf(through, 0.6) / 0.6 * PI * 0.5)) + 0.1 * maxf(0.0, through - 0.6)
	var out := lerpf(0.72, 0.93, sin(through * PI))
	var place := Vector3(sin(turned), height, cos(turned)).normalized() * arm * out
	var steep := lerpf(0.85, -0.05, sin(minf(through, 0.5) * PI))
	var along := Vector3(sin(turned + whip) * cos(steep), sin(steep), cos(turned + whip) * cos(steep))
	var side := Vector3(cos(turned + whip), 0, -sin(turned + whip))
	return Transform3D(Basis(side.cross(along), side, along), place)


## Back beside the ribs, and straight out at the aim. Forward is z.
static func _thrust(arm: float, up: float, through: float) -> Transform3D:
	var place := Vector3(-0.3, -0.12, 0.15).lerp(Vector3(-0.42, -0.3, -0.28), up).lerp(Vector3(0.22, -0.02, 0.97), through)
	var along := Vector3(0.25, -0.1, 1).lerp(Vector3(0.05, -0.16, 1), through).normalized()
	var side := Vector3.UP.cross(along).normalized()
	return Transform3D(Basis(side, along.cross(side), along), place * arm)


## The wrist that holds it, in the same space as hand(). `rest` is how the model's hand points at rest.
static func wrist(held: Transform3D, rest := Basis.IDENTITY) -> Transform3D:
	return held * Transform3D(FIST * rest, WRIST)


## The left hand takes the gun along, low in front of the left hip. From the chest.
static func gun_aside(left_grip: Vector3) -> Transform3D:
	var low := Basis.from_euler(Vector3(0.75, 0.7, 0))
	return Transform3D(low, Vector3(0.24, -0.3, 0.3) - low * left_grip)


## A bright edge behind the head, and the wind of it out to where the blow really reaches.
func _draw_trail() -> void:
	_ribbon.clear_surfaces()
	if not is_inside_tree():
		return
	if _blow >= 0.0 and _blow < BLOW * 1.15 and busy > 0.5:
		var tip := _model.global_transform * Vector3(0, 0, _length)
		var root := _model.global_transform * Vector3(0, 0, _length * 0.45)
		var hero := (get_meta("hero") as Node3D).global_position if has_meta("hero") else root
		var away := Vector3(tip.x - hero.x, 0, tip.z - hero.z).normalized()
		var wind := Vector3(hero.x, tip.y * 0.5 + hero.y * 0.5, hero.z) + away * _reach
		_edges.append(PackedVector3Array([root, tip, wind]))
		if _edges.size() > TRAIL:
			_edges.pop_front()
	elif not _edges.is_empty():
		_edges.pop_front()
	if _edges.size() < 2:
		return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := (_edges.size() - 1) * SMOOTH
	var old := _edge(0.0)
	for step_now in steps:
		var new := _edge(float(step_now + 1) / SMOOTH)
		var was := float(step_now) / steps
		var now := float(step_now + 1) / steps
		_strip(old[0], old[1], new[0], new[1], [0.0, 0.75 * was, 0.0, 0.75 * now])
		_strip(old[1], old[2], new[1], new[2], [0.2 * was, 0.03 * was, 0.2 * now, 0.03 * now])
		old = new
	_ribbon.surface_end()


## The trail between two frames bends like the blow did, so it is round at any frame rate.
func _edge(at: float) -> PackedVector3Array:
	var last := _edges.size() - 1
	var i := mini(floori(at), last - 1)
	var found := PackedVector3Array()
	for side in 3:
		found.append(_edges[i][side].cubic_interpolate(_edges[i + 1][side], _edges[maxi(i - 1, 0)][side], _edges[mini(i + 2, last)][side], at - i))
	return found


func _strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, strength: Array) -> void:
	var corners := [a, b, c, d]
	for i: int in [0, 1, 2, 2, 1, 3]:
		_ribbon.surface_set_color(Color(1.0, 0.93, 0.78, strength[i]))
		_ribbon.surface_add_vertex(corners[i])
