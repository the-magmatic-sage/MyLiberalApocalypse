class_name ObjectivePointer
extends Control
## A gold marker over the objective. It slides along the screen edge while the objective is out of view.

const GOLD := Color(1.0, 0.82, 0.25)
const EDGE := 90.0
## Room for the panels in the corners.
const TOP := 320.0
const BOTTOM := 260.0

var _goal := Vector2.INF
var _hero := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


## Pass Vector2.INF as the goal to hide it.
func refresh(goal: Vector2, hero: Vector2) -> void:
	_goal = goal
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
	var side := point.orthogonal()
	var shape := PackedVector2Array([at + point * 30, at + side * 24 - point * 14, at - point * 4, at - side * 24 - point * 14])
	draw_colored_polygon(shape, GOLD)
	shape.append(shape[0])
	draw_polyline(shape, Color(0.1, 0.07, 0.16), 4.0, true)
	Look.write(self, "%d m" % roundi(_goal.distance_to(_hero)), at + Vector2(-60, -62 if point.y > -0.3 else 30), 30, GOLD, Look.LOUD, 120, HORIZONTAL_ALIGNMENT_CENTER, 8)
