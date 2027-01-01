class_name Conductor
extends Node
## Listens to the game and picks the music: the boss track while a boss is fought, the last stand
## from a mission's final hold onwards, Texas otherwise. It acts only when that answer changes.

const MENUS: Array[Main.State] = [Main.State.TITLE, Main.State.ROSTER, Main.State.BENCH, Main.State.MALL]
const VICTORY_SECONDS := 4.5
const NEAR := 9.0
const CROWDED := 12.0

var _game: Main
var _state := -1
var _in_mission := false
var _scene := ""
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
			_scene = ""
	else:
		# Level-up cards, pause and any other menu over the game.
		music.hushed = true
		if _state == Main.State.CHOICE:
			music.sting("level_up")


func _follow_mission(delta: float) -> void:
	var scene := scene_for(_game.mission)
	if scene != _scene:
		_scene = scene
		_game.music.play(scene)
		if scene == "boss":
			_game.music.sting("boss_arrives")
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 0.25
		_game.music.heat = _game.swarm.query_circle(_game.player.flat(), NEAR).size() / CROWDED


static func scene_for(mission: Mission) -> String:
	# get() because missions without bosses have no such variable.
	if mission.get("fighting") == true:
		return "boss"
	var objectives: Array = mission.row["objectives"]
	var last_hold := objectives.rfind_custom(func(row: Dictionary) -> bool: return row["kind"] == "hold")
	return "last_stand" if last_hold > 0 and mission.index >= last_hold else "texas"
