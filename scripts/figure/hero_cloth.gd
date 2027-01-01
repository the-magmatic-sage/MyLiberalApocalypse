class_name HeroCloth
extends MeshInstance3D
## The loose hem of Chad's vest: a back panel and two front flaps that swing, drag and slide off his body.
## Points with springs between them, pushed out of capsules that follow the bones. Simple enough for one thread.

const ROWS := 4
## Each panel: first angle, last angle, columns. 0 is his front, 90 his left. The gaps leave room for hat and hammer.
const PANELS: Array[Vector3] = [Vector3(17, 50, 3), Vector3(310, 343, 3), Vector3(128, 232, 6)]
const TOP := 1.09
const LENGTH := 0.27
## Half width and half depth of the vest at the top of the hem, and how much wider the hem is.
const WAIST := Vector2(0.222, 0.174)
const FLARE := 0.045
const STEP := 1.0 / 60.0
const PASSES := 2
const GRAVITY := 9.8
const DRAG := 0.97
## Share of his own speed that the cloth is carried along with. The rest feels like wind.
const CARRIED := 0.75
const THICKNESS := 0.014
## Further than this in one step is a jump, not a move, so the cloth starts again.
const JUMP := 1.5
## Bone at one end, its offset, bone at the other end, its offset, radius.
const BODY: Array[Array] = [
	["Hips", Vector3(0.085, 0.02, 0.0), "Hips", Vector3(-0.085, 0.02, 0.0), 0.157],
	["LeftUpperLeg", Vector3.ZERO, "LeftLowerLeg", Vector3.ZERO, 0.108],
	["RightUpperLeg", Vector3.ZERO, "RightLowerLeg", Vector3.ZERO, 0.108],
]

var rig: Skeleton3D
var _now := PackedVector3Array()
var _before := PackedVector3Array()
var _rest := PackedVector3Array()
var _links := PackedInt32Array()
var _lengths := PackedFloat32Array()
var _faces := PackedInt32Array()
var _uvs := PackedVector2Array()
var _pinned := PackedInt32Array()
var _above := PackedInt32Array()
var _ends := PackedVector3Array()
var _radii := PackedFloat32Array()
var _bones := PackedInt32Array()
var _spine := 0
var _hold_before := Vector3.ZERO
var _left_over := 0.0
var _sheet := ArrayMesh.new()


func _init(on: Skeleton3D) -> void:
	rig = on
	top_level = true
	mesh = _sheet
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/hero_cloth.gdshader")
	paint.set_shader_parameter("colour", Color("ff7410"))
	paint.set_shader_parameter("band", Color("f2f7b8"))
	material_override = paint
	for panel in PANELS:
		_add_panel(deg_to_rad(panel.x), deg_to_rad(panel.y), int(panel.z))
	_now.resize(_rest.size())
	_spine = rig.find_bone("Spine")
	for part in BODY:
		_bones.append_array([rig.find_bone(part[0]), rig.find_bone(part[2])])
		_radii.append(float(part[4]) + THICKNESS)
	_ends.resize(BODY.size() * 2)


func _ready() -> void:
	rig.skeleton_updated.connect(_follow)


## Deepest that any point is inside the body, in metres. For tests.
func deepest() -> float:
	var worst := 0.0
	for i in _now.size():
		if i in _pinned:
			continue
		for k in _radii.size():
			var near := Geometry3D.get_closest_point_to_segment(_now[i], _ends[k * 2], _ends[k * 2 + 1])
			worst = maxf(worst, _radii[k] - THICKNESS - _now[i].distance_to(near))
	return worst


## Longest any thread is stretched, where 1 is its own length. For tests.
func stretch() -> float:
	var worst := 1.0
	for k in _lengths.size():
		worst = maxf(worst, _now[_links[k * 2]].distance_to(_now[_links[k * 2 + 1]]) / _lengths[k])
	return worst


func _add_panel(from: float, to: float, columns: int) -> void:
	var first := _rest.size()
	for row in ROWS:
		var down := row / float(ROWS - 1)
		for column in columns:
			var angle := lerpf(from, to, column / float(columns - 1))
			var wide := WAIST + Vector2.ONE * FLARE * down
			_rest.append(Vector3(sin(angle) * wide.x, TOP - LENGTH * down, cos(angle) * wide.y))
			_uvs.append(Vector2(angle * 0.2, down))
			var i := first + row * columns + column
			_above.append(i - columns if row > 0 else -1)
			if row == 0:
				_pinned.append(i)
			if column > 0:
				_link(i, i - 1)
			if row > 0:
				_link(i, i - columns)
			if row > 0 and column > 0:
				_link(i, i - columns - 1)
				_link(i - 1, i - columns)
				_faces.append_array([i - columns - 1, i - columns, i, i - columns - 1, i, i - 1])


func _link(a: int, b: int) -> void:
	_links.append_array([a, b])
	_lengths.append(_rest[a].distance_to(_rest[b]))


func _follow() -> void:
	if not is_visible_in_tree():
		return
	var place := rig.global_transform
	var hold := place * rig.get_bone_global_pose(_spine) * rig.get_bone_global_rest(_spine).affine_inverse()
	var size := place.basis.get_scale().x
	for k in BODY.size():
		_ends[k * 2] = place * (rig.get_bone_global_pose(_bones[k * 2]) * (BODY[k][1] as Vector3))
		_ends[k * 2 + 1] = place * (rig.get_bone_global_pose(_bones[k * 2 + 1]) * (BODY[k][3] as Vector3))
	if _before.is_empty() or _now[0].distance_to(hold * _rest[0]) > JUMP:
		for i in _rest.size():
			_now[i] = hold * _rest[i]
		_before = _now.duplicate()
		_hold_before = hold.origin
	_left_over = minf(_left_over + get_process_delta_time(), STEP * 2.0)
	while _left_over >= STEP:
		_left_over -= STEP
		_fall((hold.origin - _hold_before) * CARRIED * (STEP / maxf(get_process_delta_time(), STEP * 0.1)))
		for i in _pinned:
			_now[i] = hold * _rest[i]
			_before[i] = _now[i]
		for n in PASSES:
			_pull(size)
			_hang(size, -hold.basis.y.normalized())
			_push_out(size)
	_hold_before = hold.origin
	_draw(hold.origin)


## Verlet: each point keeps going as it went, slowed towards the air that he drags along.
func _fall(air: Vector3) -> void:
	var down := Vector3(0, -GRAVITY * STEP * STEP, 0) + air * (1.0 - DRAG)
	for i in _now.size():
		var at := _now[i]
		_now[i] = at + (at - _before[i]) * DRAG + down
		_before[i] = at


func _pull(size: float) -> void:
	for k in _lengths.size():
		var a := _links[k * 2]
		var b := _links[k * 2 + 1]
		var gap := _now[b] - _now[a]
		var long := gap.length()
		var fix := gap * (0.5 * (long - _lengths[k] * size) / maxf(long, 0.0001))
		_now[a] += fix
		_now[b] -= fix
	for i in _pinned:
		_now[i] = _before[i]


## Each point stays below its neighbour above, so the cloth never folds up over the belt, and within a thread's length.
func _hang(size: float, down: Vector3) -> void:
	for k in _above.size():
		var up := _above[k]
		if up >= 0:
			var gap := _now[k] - _now[up]
			var most := _rest[k].distance_to(_rest[up]) * size * 1.08
			gap += down * maxf(0.0, most * 0.3 - gap.dot(down))
			_now[k] = _now[up] + gap.limit_length(most)


func _push_out(size: float) -> void:
	for k in _radii.size():
		var a := _ends[k * 2]
		var line := _ends[k * 2 + 1] - a
		var squared := maxf(line.length_squared(), 0.0001)
		var radius := _radii[k] * size
		for i in _now.size():
			var at := _now[i]
			var out := at - a - line * clampf((at - a).dot(line) / squared, 0.0, 1.0)
			var far := out.length_squared()
			if far < radius * radius and far > 0.000001:
				var moved := at + out * (radius / sqrt(far) - 1.0)
				_now[i] = moved
				_before[i] = _before[i].lerp(moved, 0.25)  # Rubbing on him slows it down.
	for i in _pinned:
		_now[i] = _before[i]


func _draw(middle: Vector3) -> void:
	var normals := PackedVector3Array()
	normals.resize(_now.size())
	for k in range(0, _faces.size(), 3):
		var a := _now[_faces[k]]
		var face := (_now[_faces[k + 2]] - a).cross(_now[_faces[k + 1]] - a)
		for corner in 3:
			normals[_faces[k + corner]] += face
	var points := PackedVector3Array()
	points.resize(_now.size())
	for i in _now.size():
		points[i] = _now[i] - middle
		normals[i] = normals[i].normalized()
	global_transform = Transform3D(Basis.IDENTITY, middle)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _faces
	_sheet.clear_surfaces()
	_sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
