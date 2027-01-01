class_name Music
extends Node
## Plays the soundtrack: crossfades tracks, fades the fight layer in, dips under big sounds.
## Anyone can dip it with get_tree().call_group("music", "duck", seconds).

const FOLDER := "res://assets/audio/"
## About -25 LUFS in a full fight, a little under the sound effects.
const LEVEL := 0.45
const STING_LEVEL := 0.6
const DIPPED := 0.35
const CROSSFADE := 1.5
## Each track is one or more files that play together. The second is the fight layer.
const TRACKS := {
	"title": ["title"],
	"texas": ["texas_calm", "texas_fight"],
	"boss": ["boss"],
	"last_stand": ["last_stand"],
	"ending": ["ending"],
}
const AMBIENCE := {"texas": "texas_dusk", "last_stand": "texas_dusk"}

## 0 plays only the calm layer, 1 the full fight.
var heat := 0.0
## True while a menu covers the game.
var hushed := false
var track := ""

var _decks: Dictionary[String, Deck] = {}
var _sting := AudioStreamPlayer.new()
var _heat_now := 0.0
var _dip := 1.0
var _duck_left := 0.0


## The players of one track or ambience, faded as one.
class Deck:
	var players: Array[AudioStreamPlayer] = []
	var wanted := 0.0
	var fade := 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("music")
	_sting.bus = &"Music"
	_sting.volume_linear = STING_LEVEL
	add_child(_sting)


## Crossfades to a track. "" fades to silence. Asking for the current track does nothing.
func play(id: String) -> void:
	if id == track:
		return
	track = id
	for deck: Deck in _decks.values():
		deck.wanted = 0.0
	if id == "":
		return
	var files: Array[String] = []
	for file: String in TRACKS[id]:
		files.append("music/" + file)
	_start(files, &"Music")
	if AMBIENCE.has(id):
		_start(["ambience/" + (AMBIENCE[id] as String)], &"Ambience")


## A short musical hit over the top: level_up, boss_arrives, victory or defeat.
func sting(id: String) -> void:
	_sting.stream = load(FOLDER + "stings/%s.ogg" % id)
	_sting.play()
	if id != "level_up":
		duck(_sting.stream.get_length() * 0.7)


func duck(seconds: float) -> void:
	_duck_left = maxf(_duck_left, seconds)


func _process(delta: float) -> void:
	# Fights flare up quickly and cool down slowly, so the music does not flicker.
	_heat_now = move_toward(_heat_now, clampf(heat, 0.0, 1.0), delta / (1.5 if heat > _heat_now else 6.0))
	_duck_left = maxf(0.0, _duck_left - delta)
	_dip = move_toward(_dip, DIPPED if hushed or _duck_left > 0.0 else 1.0, delta * 2.5)
	for id: String in _decks.keys():
		var deck := _decks[id]
		deck.fade = move_toward(deck.fade, deck.wanted, delta / CROSSFADE)
		if deck.fade == 0.0 and deck.wanted == 0.0:
			for player in deck.players:
				player.queue_free()
			_decks.erase(id)
			continue
		for i in deck.players.size():
			var player := deck.players[i]
			var level := sin(deck.fade * PI / 2.0)
			if player.bus == &"Music":
				level *= LEVEL * _dip * (_heat_now if i > 0 else 1.0)
			player.volume_linear = level


func _start(files: Array[String], bus: StringName) -> void:
	var id := files[0]
	if not _decks.has(id):
		var deck := Deck.new()
		for file in files:
			var player := AudioStreamPlayer.new()
			var stream: AudioStreamOggVorbis = load(FOLDER + file + ".ogg")
			stream.loop = true
			player.stream = stream
			player.bus = bus
			# Browsers would otherwise unpack the whole file first: a long freeze, 30 MB each,
			# and no clean loop. Streaming needs the longer buffer set in project.godot.
			player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
			player.volume_linear = 0.0
			add_child(player)
			deck.players.append(player)
		# Started together so the layers stay in step.
		for player in deck.players:
			player.play()
		_decks[id] = deck
	_decks[id].wanted = 1.0
