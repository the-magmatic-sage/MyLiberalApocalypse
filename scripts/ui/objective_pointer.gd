class_name ObjectivePointer
extends Control
## The way to the job: a yellow price sticker over the objective. It slides along the screen edge while the
## objective is out of view, and steps aside once the hero is there.

const SHIELD := Color("59f2ff")
const EDGE := 90.0
## Room for the panels in the corners.
const TOP := 330.0
const BOTTOM := 250.0
const THERE := 15.0  # From here on the tag over the objective takes over

var _goal := Vector2.INF
var _hero := Vector2.ZERO
var _age := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


## Pass Vector2.INF as the goal to hide it.
func refresh(goal: Vector2, hero: Vector2) -> void:
	_age += get_process_delta_time()
	_goal = goal if goal.distance_to(hero) > THERE else Vector2.INF
	_hero = hero
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if _goal == Vector2.INF or camera == null:
		return
	var head := Vector3(_goal.x, 4.6, _goal.y)
	var at := camera.unproject_position(head)
	if camera.is_position_behind(head):
		at = Vector2(size.x - at.x, size.y)
	var inside := Rect2(EDGE, TOP, size.x - EDGE * 2, size.y - BOTTOM - TOP)
	var point := Vector2.DOWN
	if not Rect2(Vector2.ZERO, size).grow(-40).has_point(at):
		# The ground direction stays right however far away the goal is.
		point = (_goal - _hero).normalized()
		at = at.clamp(inside.position, inside.end)
	at += point * 5.0 * sin(_age * 5.0)
	for part: Array in [[6.0, Look.INK], [0.0, Look.TAPE]]:
		_drop(at, point, 40.0 + float(part[0]), 68.0 + float(part[0]) * 1.7, part[1])
	Look.write(self, "%d m" % roundi(_goal.distance_to(_hero)), at - Vector2(40, 22), 33, Look.INK, Look.SLANT, 80, HORIZONTAL_ALIGNMENT_CENTER)


## A round sticker that runs out into a tip, like a drop.
func _drop(at: Vector2, point: Vector2, radius: float, reach: float, colour: Color) -> void:
	var points := PackedVector2Array([at + point * reach])
	var open := acos(radius / reach)
	for i in 33:
		points.append(at + point.rotated(lerpf(open, TAU - open, i / 32.0)) * radius)
	Look.shape(self, points, colour)
