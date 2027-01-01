class_name Ground
## The height and slope of the ground. Flat until a map fills it with set_heights().
## Feet also feel for steps and ramps that have a collider, with probe().

const FEEL_UP := 0.6
const FEEL_DOWN := 1.2

static var flat := true
static var _half := 0.0
static var _cell := 1.0
static var _side := 0
static var _heights := PackedFloat32Array()


## Heights in metres on a square grid over -half..half, row by row along z.
static func set_heights(half: float, cell: float, heights: PackedFloat32Array) -> void:
	_side = roundi(half * 2.0 / cell) + 1
	assert(heights.size() == _side * _side)
	_half = half
	_cell = cell
	_heights = heights
	flat = false


static func clear() -> void:
	flat = true


static func height(at: Vector2) -> float:
	if flat:
		return 0.0
	var x := clampf((at.x + _half) / _cell, 0.0, _side - 1.001)
	var z := clampf((at.y + _half) / _cell, 0.0, _side - 1.001)
	var i := int(z) * _side + int(x)
	var along := x - int(x)
	return lerpf(lerpf(_heights[i], _heights[i + 1], along),
		lerpf(_heights[i + _side], _heights[i + _side + 1], along), z - int(z))


static func normal(at: Vector2) -> Vector3:
	if flat:
		return Vector3.UP
	var gap := _cell * 0.5
	return Vector3(height(at - Vector2(gap, 0)) - height(at + Vector2(gap, 0)), gap * 2.0,
		height(at - Vector2(0, gap)) - height(at + Vector2(0, gap))).normalized()


## The point under a foot, and which way the surface there faces. `skip` is the walker's own body.
static func probe(space: PhysicsDirectSpaceState3D, at: Vector3, skip: Array[RID]) -> Array[Vector3]:
	var spot := Vector2(at.x, at.z)
	var found: Array[Vector3] = [Vector3(at.x, height(spot), at.z), normal(spot)]
	if space == null:
		return found
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * FEEL_UP, at + Vector3.DOWN * FEEL_DOWN)
	ray.exclude = skip
	var hit := space.intersect_ray(ray)
	# A wall's top or side is not a place to stand.
	if not hit.is_empty() and hit["normal"].y > 0.6 and hit["position"].y > found[0].y:
		found[0] = hit["position"]
		found[1] = hit["normal"]
	return found


## The smallest turn that stands a thing upright on a slope.
static func tilt(up: Vector3) -> Basis:
	return Basis.IDENTITY if up.y > 0.9999 else Basis(Quaternion(Vector3.UP, up))
