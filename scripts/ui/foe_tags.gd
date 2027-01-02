class_name FoeTags
extends Control
## Names, bars and what to do, written at the thing itself so that the eyes stay on the fight.
## It draws mascots, boss seats and the objective circle. Anything in `swarm.foes` with a title gets a tag.

const WIDE := 190.0
const FAR := 26.0  # Metres from the hero. Beyond it the objective pointer does the job.

var _game: Main


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func refresh(game: Main) -> void:
	_game = game
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if _game == null or camera == null or _game.state != Main.State.PLAY:
		return
	for foe in _game.swarm.foes:
		if foe.title() != "" and foe.at.distance_to(_game.player.flat()) < FAR:
			var tall := 2.5 if _is_small(foe) else 5.2
			_tag(foe, camera.unproject_position(foe.global_position + Vector3(0, tall, 0)))
	_objective(camera)


## Parts of a boss get a bar and no name.
static func _is_small(foe: Foe) -> bool:
	return foe is Board.Seat or foe is Tenure.Slate


func _tag(foe: Foe, at: Vector2) -> void:
	var seat := _is_small(foe)
	var wide := 84.0 if seat else WIDE
	var left := at.x - wide * 0.5
	var open := foe.open
	if seat:
		if open:
			_bar(Rect2(left, at.y, wide, 12), foe.share(), Look.RED)
		else:
			Look.write(self, foe.hint(), Vector2(left - 20, at.y - 8), 24, Look.MUTED, Look.SLANT, wide + 40, HORIZONTAL_ALIGNMENT_CENTER, 7)
		return
	Look.write(self, foe.title(), Vector2(left - 60, at.y - 66), 30, Look.PAPER, Look.SLANT, wide + 120, HORIZONTAL_ALIGNMENT_CENTER, 9)
	var stages := foe.stages()
	var step := wide / maxi(1, stages.y)
	# One block per layer. The one being worked on shows how far along it is.
	for i in stages.y:
		var box := Rect2(left + i * step, at.y - 28, step - 6, 18)
		var full := 1.0 if i < stages.x - 1 else (foe.share() if i == stages.x - 1 else 0.0)
		_bar(box, full, (Look.RED if open else ObjectivePointer.SHIELD) if i == stages.x - 1 else Look.PAPER)
	var hint := foe.hint()
	var long := Look.LOUD.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 36
	draw_style_box(Look.slab(Look.TAPE if open else Look.INK, 0.14, Look.INK, 3), Rect2(at.x - long * 0.5, at.y - 2, long, 42))
	Look.write(self, hint, Vector2(at.x - long * 0.5, at.y + 1), 30, Look.INK if open else ObjectivePointer.SHIELD, Look.LOUD, long, HORIZONTAL_ALIGNMENT_CENTER)


func _bar(box: Rect2, share: float, colour: Color) -> void:
	draw_style_box(Look.slab(Look.INK, 0.2), box.grow(3))
	if share > 0.0:
		draw_style_box(Look.slab(colour, 0.2), Rect2(box.position, Vector2(maxf(3.0, box.size.x * share), box.size.y)))


## Holding a place: the seconds left, on the circle.
func _objective(camera: Camera3D) -> void:
	var mission := _game.mission
	var row := mission.objective()
	if row["kind"] != "hold" or mission.done or _game.stress > 0:
		return
	var inside := _game.player.flat().distance_to(mission.target()) <= float(row["radius"])
	if _game.player.flat().distance_to(mission.target()) > FAR:
		return
	# On the far rim of the circle, clear of the hero and the thick of the crowd.
	var at := camera.unproject_position(Vector3(mission.target().x, 0.1, mission.target().y - float(row["radius"]) * 0.75))
	at.y = maxf(at.y, 330.0)
	var share := clampf(mission.progress / mission.goal(), 0.0, 1.0)
	draw_circle(at, 50, Color(Look.INK, 0.8), true, -1, true)
	draw_arc(at, 42, -PI * 0.5, -PI * 0.5 + TAU * maxf(share, 0.001), 48, Look.TAPE if inside else Look.MUTED, 11, true)
	Look.write(self, str(ceili(mission.goal() - mission.progress)), at - Vector2(50, 30), 46, Look.PAPER, Look.SLANT, 100, HORIZONTAL_ALIGNMENT_CENTER)
	if not inside:
		Look.write(self, "GET BACK INSIDE", at + Vector2(-150, 52), 32, Look.TAPE, Look.LOUD, 300, HORIZONTAL_ALIGNMENT_CENTER, 9)
