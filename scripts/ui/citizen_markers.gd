class_name CitizenMarkers
extends Control
## A badge over every citizen, drawn on the screen so no crowd can cover it. It slides along the
## screen edge when the citizen is out of view. Green fills as they are saved, violet as they turn.

const SIZE := 24.0
const EDGE := 70.0
## Badges on the screen edge stay clear of the bars and text in the corners.
const HUD_EDGE := 170.0
const WHITE := Color(1.0, 1.0, 1.0)
const DARK := Color(0.08, 0.07, 0.16, 0.9)
const GREEN := Color(0.4, 1.0, 0.5)
const VIOLET := Color(0.72, 0.35, 1.0)

var _citizens: Citizens
var _hero := Vector2.ZERO
## Lower while a boss has its bar up there.
var _top := HUD_EDGE
var _save_radius := float(Db.table("citizens")["save_radius"])
var _trust_radius := float(Db.table("citizens")["trust_radius"])


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func refresh(citizens: Citizens, hero: Vector2, top := HUD_EDGE) -> void:
	_top = top
	_citizens = citizens
	_hero = hero
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if _citizens == null or camera == null:
		return
	for citizen in _citizens.slots:
		if citizen == null or citizen.mood != Citizens.Mood.FREE:
			continue
		if citizen.at.distance_to(_hero) < _trust_radius:
			_draw_ring(camera, citizen)
		_draw_badge(camera, citizen)


func _draw_ring(camera: Camera3D, citizen: Citizens.Citizen) -> void:
	var points := PackedVector2Array()
	for i in 33:
		var at := citizen.at + Vector2.from_angle(TAU * i / 32.0) * _save_radius
		points.append(camera.unproject_position(Vector3(at.x, 0.05, at.y)))
	draw_polyline(points, GREEN if citizen.saving > 0.0 else Color(WHITE, 0.7), 4.0, true)


func _draw_badge(camera: Camera3D, citizen: Citizens.Citizen) -> void:
	var head := Vector3(citizen.at.x, 2.5, citizen.at.y)
	var at := camera.unproject_position(head)
	if camera.is_position_behind(head):
		at = size - at
	var inside := Rect2(Vector2.ZERO, size).grow(-EDGE)
	var point := Vector2.DOWN
	if not inside.has_point(at):
		point = (at - size * 0.5).normalized()
		at = at.clamp(Vector2(EDGE, _top + 40.0 if _top > HUD_EDGE else HUD_EDGE), size - Vector2(EDGE, HUD_EDGE))
	var side := point.orthogonal() * SIZE * 0.55
	draw_colored_polygon(PackedVector2Array([at + point * SIZE * 1.9, at + side + point * SIZE * 0.9, at - side + point * SIZE * 0.9]), WHITE)
	draw_circle(at, SIZE + 3.0, WHITE)
	draw_circle(at, SIZE, DARK)
	# A tiny person, so the badge reads without words.
	var body := VIOLET if citizen.infection > 0.0 else WHITE
	draw_circle(at + Vector2(0, -7), 6.0, body)
	draw_circle(at + Vector2(0, 9), 9.0, body)
	if citizen.saving > 0.0:
		draw_arc(at, SIZE + 1.0, -PI / 2, -PI / 2 + TAU * citizen.saving, 32, GREEN, 8.0, true)
	elif citizen.infection > 0.0:
		draw_arc(at, SIZE + 1.0, -PI / 2, -PI / 2 + TAU * citizen.infection, 32, VIOLET, 8.0, true)
