extends Node3D
## Posing room for any rigged figure. Open pose_room.tscn and press F6.
## Drag a ball to move a hand or foot. Drag the grey space to turn the figure.
## Tab: next figure. Space: play its next clip. R: rest pose. S: save the pose to user://poses/.

const FIGURES: Array[String] = ["res://assets/models/chad.glb", "res://tools/rigs/zombie_rig.glb",
	"res://tools/rigs/citizen_man.glb", "res://tools/rigs/citizen_woman.glb"]
const GRAB := 40.0

var _which := 0
var _clip := -1
var _figure: Node3D
var _ik: FullBodyIK
var _held: Node3D
var _balls: Array[Node3D] = []
@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	_show()


func _show() -> void:
	if _figure:
		_figure.queue_free()
	_balls.clear()
	_held = null
	_clip = -1
	_figure = load(FIGURES[_which]).instantiate()
	add_child(_figure)
	_ik = FullBodyIK.attach(_figure.find_children("*", "Skeleton3D", true, false)[0])
	for end in _ik.targets:
		var ball := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = 0.035
		shape.height = 0.07
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.3, 1, 1)
		paint.no_depth_test = true
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shape.material = paint
		ball.mesh = shape
		_ik.targets[end].add_child(ball)
		_balls.append(_ik.targets[end])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = _nearest(event.position) if event.pressed else null
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if _held:
			var depth := _camera.global_position.distance_to(_held.global_position)
			_held.global_position = _camera.project_position(event.position, depth)
		else:
			_figure.rotate_y(event.relative.x * 0.01)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB:
				_which = (_which + 1) % FIGURES.size()
				_show()
			KEY_R:
				_show()
			KEY_SPACE:
				_play_next()
			KEY_S:
				_save()


func _nearest(at: Vector2) -> Node3D:
	var best: Node3D = null
	var limit := GRAB
	for ball in _balls:
		var gap := _camera.unproject_position(ball.global_position).distance_to(at)
		if gap < limit:
			limit = gap
			best = ball
	return best


## Clips and IK would fight over the limbs, so the IK rests while a clip plays.
func _play_next() -> void:
	var players := _figure.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var player: AnimationPlayer = players[0]
	_clip = (_clip + 1) % player.get_animation_list().size()
	for step in _ik.skeleton.find_children("*", "SkeletonModifier3D", true, false):
		step.active = false
	player.play(player.get_animation_list()[_clip])


func _save() -> void:
	var pose := {}
	for end in _ik.targets:
		var place := _ik.targets[end].position
		pose[end] = [place.x, place.y, place.z]
	DirAccess.make_dir_recursive_absolute("user://poses")
	var path := "user://poses/%s_%d.json" % [FIGURES[_which].get_file().get_basename(), Time.get_ticks_msec()]
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(pose, "\t"))
	print("Saved ", ProjectSettings.globalize_path(path))
