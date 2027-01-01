extends Node
## Plays sound effects from a fixed set of voices. Use it from anywhere:
##   Sfx.play("explosion", at)   Sfx.loop("van_loop", true)
## Limits in SoundTable keep 300 zombies from becoming noise.

const VOICES := 24
const FOLDER := "res://assets/audio/sfx/"
const BUS := &"Sfx"
## Full volume within NEAR metres of the ear, silent past FAR.
const NEAR := 7.0
const FAR := 30.0
const FADE_DB := 18.0
## Keeps the loudest pile-ups under the limit, with room for music.
const HEADROOM_DB := -3.0
## A pentatonic run, so a streak of pickups always sounds in tune.
const STREAK: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]

## Where the hero stands. Sounds with a place get quieter away from it.
var ear := Vector2.ZERO
## Counts every sound that got a voice, for the tests.
var started: Dictionary[String, int] = {}

var _clock := 0.0
var _rows: Dictionary[String, Dictionary] = {}
var _files: Dictionary[String, Array] = {}
var _last: Dictionary[String, float] = {}
var _last_file: Dictionary[String, int] = {}
var _voices: Array[AudioStreamPlayer] = []
var _ids: Array[String] = []
var _ends := PackedFloat32Array()
var _loops: Dictionary[String, AudioStreamPlayer] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		_voices.append(_voice())
		_ids.append("")
	_ends.resize(VOICES)
	for id: String in SoundTable.ROWS:
		_rows[id] = SoundTable.row(id)
		_files[id] = _load(id)
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	stop_all()


func _process(delta: float) -> void:
	# Hit-stop slows the game down, not the sound.
	_clock += delta / maxf(Engine.time_scale, 0.01)


## Plays a sound, or drops it if its limits say no. Leave `at` out for sounds without a place.
func play(id: String, at := Vector2.INF, pitch := 1.0) -> bool:
	if not _rows.has(id):
		push_error("No sound called " + id)
		return false
	var row := _rows[id]
	var away := 0.0 if at == Vector2.INF else at.distance_to(ear)
	if away > FAR or _clock - _last.get(id, -99.0) < float(row["gap"]):
		return false
	var voice := _free_voice(id, row)
	if voice < 0:
		return false
	var player := _voices[voice]
	var stream := _pick(id)
	player.stream = stream
	player.volume_db = HEADROOM_DB + float(row["db"]) - FADE_DB * clampf((away - NEAR) / (FAR - NEAR), 0.0, 1.0)
	player.pitch_scale = pitch * (1.0 + randf_range(-1.0, 1.0) * float(row["vary"]))
	player.play()
	_ids[voice] = id
	_ends[voice] = _clock + stream.get_length() / player.pitch_scale
	_last[id] = _clock
	started[id] = started.get(id, 0) + 1
	if float(row["duck"]) > 0.0:
		get_tree().call_group("music", "duck", float(row["duck"]))
	return true


## Starts or stops a sound that repeats, such as an engine.
func loop(id: String, on: bool) -> void:
	if on and not _loops.has(id):
		_loops[id] = _voice()
		_loops[id].stream = _files[id][0]
		_loops[id].volume_db = HEADROOM_DB + float(_rows[id]["db"])
	if _loops.has(id) and _loops[id].playing != on:
		_loops[id].playing = on


func stop_all() -> void:
	for i in VOICES:
		_voices[i].stop()
		_ends[i] = 0.0
	for player: AudioStreamPlayer in _loops.values():
		player.stop()


## How many voices are busy now, all of them or only one sound's.
func busy(id := "") -> int:
	var total := 0
	for i in VOICES:
		if _ends[i] > _clock and (id == "" or _ids[i] == id):
			total += 1
	return total


## Pitch for the next note in a streak of pickups.
static func streak_pitch(step: int) -> float:
	return pow(2.0, STREAK[clampi(step, 0, STREAK.size() - 1)] / 12.0)


## An idle voice, or the one of a lower rank that ends soonest. -1 if every voice matters more.
func _free_voice(id: String, row: Dictionary) -> int:
	if busy(id) >= int(row["most"]):
		return -1
	var found := -1
	for i in VOICES:
		if _ends[i] <= _clock:
			return i
		if int(_rows[_ids[i]]["rank"]) < int(row["rank"]) and (found < 0 or _ends[i] < _ends[found]):
			found = i
	return found


## A random version, never the same one twice in a row.
func _pick(id: String) -> AudioStream:
	var files := _files[id]
	var n := randi() % files.size()
	if files.size() > 1 and n == _last_file.get(id, -1):
		n = (n + 1) % files.size()
	_last_file[id] = n
	return files[n]


func _load(id: String) -> Array:
	var single := FOLDER + id + ".wav"
	if ResourceLoader.exists(single):
		return [load(single)]
	var files := []
	while ResourceLoader.exists("%s%s_%d.wav" % [FOLDER, id, files.size() + 1]):
		files.append(load("%s%s_%d.wav" % [FOLDER, id, files.size() + 1]))
	assert(not files.is_empty(), "No file for the sound " + id)
	return files


func _voice() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
	add_child(player)
	return player


## Every button in the game clicks, whoever builds the menu.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		button.mouse_entered.connect(play.bind("ui_hover"))
		button.focus_entered.connect(play.bind("ui_hover"))
		button.pressed.connect(play.bind("ui_click"))
