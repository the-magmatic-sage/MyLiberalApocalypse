class_name Conductor
extends Node
## Listens to the game and picks the music. It acts only when something changes, so a boss door
## can call music.play("boss") and keep that track until the next change.

const MENUS: Array[Main.State] = [Main.State.TITLE, Main.State.ROSTER]
const VICTORY_SECONDS := 4.5
const NEAR := 9.0
const CROWDED := 12.0

var _game: Main
var _state := -1
var _in_mission := false
var _objective := 0
var _ending_in := 0.0
var _look_again := 0.0


func _init(game: Main) -> void:
	_game = game
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if _game.state != _state:
		_state = _game.state
		_state_changed()
	if _ending_in > 0.0:
		_ending_in -= delta
		if _ending_in <= 0.0:
			_game.music.play("ending")
	if _state == Main.State.PLAY:
		_follow_mission(delta)


func _state_changed() -> void:
	var music := _game.music
	_ending_in = 0.0
	music.hushed = false
	if _state in MENUS:
		_in_mission = false
		music.play("title")
	elif _state == Main.State.DEAD:
		_in_mission = false
		music.play("")
		music.sting("defeat")
	elif _state == Main.State.ENDED:
		_in_mission = false
		music.play("")
		music.sting("victory")
		_ending_in = VICTORY_SECONDS
	elif _state == Main.State.PLAY:
		if not _in_mission:
			_in_mission = true
			_objective = 0
			music.play("texas")
	else:
		# Level-up cards, pause and any other menu over the game.
		music.hushed = true
		if _state == Main.State.CHOICE:
			music.sting("level_up")


func _follow_mission(delta: float) -> void:
	var mission := _game.mission
	if mission.index != _objective:
		_objective = mission.index
		if _objective == (mission.row["objectives"] as Array).size() - 1 and mission.objective()["kind"] == "hold":
			_game.music.play("last_stand")
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 0.25
		_game.music.heat = _game.swarm.query_circle(_game.player.flat(), NEAR).size() / CROWDED
