class_name Spent
extends Node3D
## What a gun throws away: cases that bounce, and empty magazines. They lie there until the pool needs them.

## Something hit the ground for the first time: "case_brass", "case_shell" or "mag_drop".
signal landed(what: String, at: Vector2)

const CASES := 72
const MAGS := 4
const GRAVITY := 14.0
const PAINT := {"brass": Color("e0a83c"), "shell": Color("c8321e")}
## Larger than life, or nobody would see them from up there.
const SIZE := {"brass": Vector3(1, 1, 1), "shell": Vector3(1.7, 1.25, 1.7)}


class Thing:
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var turn := Basis.IDENTITY
	var axis := Vector3.RIGHT
	var spin := 0.0
	var size := Vector3.ONE
	var bounces := 9
	var sound := ""


var _view: MultiMeshInstance3D
var _cases: Array[Thing] = []
var _mags: Array[Thing] = []
var _mag_views: Array[MeshInstance3D] = []
var _next_case := 0
var _next_mag := 0


func _ready() -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = 0.019
	tube.bottom_radius = 0.022
	tube.height = 0.1
	tube.radial_segments = 7
	tube.rings = 1
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.metallic = 0.5
	material.roughness = 0.35
	_view = Smoke.pool(tube, CASES, material)
	add_child(_view)
	for i in CASES:
		_cases.append(Thing.new())
	for i in MAGS:
		_mags.append(Thing.new())
		_mag_views.append(MeshInstance3D.new())
		_mag_views[i].visible = false
		add_child(_mag_views[i])


func throw_case(at: Vector3, speed: Vector3, kind: String) -> void:
	var thing := _cases[_next_case]
	_start(thing, at, speed, SIZE[kind], "case_" + kind)
	_view.multimesh.set_instance_color(_next_case, PAINT[kind])
	_next_case = (_next_case + 1) % CASES


## Drops a copy of the gun's magazine, in the same paint.
func drop_mag(part: MeshInstance3D) -> void:
	var view := _mag_views[_next_mag]
	view.mesh = part.mesh
	view.material_override = part.material_override
	view.visible = true
	_start(_mags[_next_mag], part.global_position, Vector3(randf_range(-0.4, 0.4), -0.6, randf_range(-0.4, 0.4)), Vector3.ONE, "mag_drop")
	_mags[_next_mag].turn = part.global_basis.orthonormalized()
	_mags[_next_mag].spin = randf_range(3.0, 6.0)
	_next_mag = (_next_mag + 1) % MAGS


func clear() -> void:
	for i in CASES:
		_cases[i].bounces = 9
		_view.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	for i in MAGS:
		_mags[i].bounces = 9
		_mag_views[i].visible = false


func _start(thing: Thing, at: Vector3, speed: Vector3, size: Vector3, sound: String) -> void:
	thing.at = at
	thing.speed = speed
	thing.size = size
	thing.sound = sound
	thing.axis = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
	thing.spin = randf_range(12.0, 24.0)
	thing.bounces = 0


func _process(delta: float) -> void:
	for i in CASES:
		if _cases[i].bounces < 4:
			_view.multimesh.set_instance_transform(i, _fall(_cases[i], delta))
	for i in MAGS:
		if _mags[i].bounces < 4:
			_mag_views[i].global_transform = _fall(_mags[i], delta)


func _fall(thing: Thing, delta: float) -> Transform3D:
	thing.speed.y -= GRAVITY * delta
	thing.at += thing.speed * delta
	thing.turn = Basis(thing.axis, thing.spin * delta) * thing.turn
	var floor_at := Ground.height(Vector2(thing.at.x, thing.at.z)) + 0.03
	if thing.at.y <= floor_at and thing.speed.y < 0.0:
		thing.at.y = floor_at
		if thing.bounces == 0:
			landed.emit(thing.sound, Vector2(thing.at.x, thing.at.z))
		thing.bounces += 1
		thing.speed = Vector3(thing.speed.x * 0.55, -thing.speed.y * 0.38, thing.speed.z * 0.55)
		thing.spin *= 0.5
		if thing.bounces == 4:
			# It ends up lying on its side.
			thing.turn = Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.BACK, PI * 0.5)
	return Transform3D(thing.turn.orthonormalized().scaled_local(thing.size), thing.at)
