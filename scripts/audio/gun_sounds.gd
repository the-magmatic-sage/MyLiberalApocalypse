class_name GunSounds
extends Node
## Everything the guns sound like. The shots come from the player, the rest from the gun in hand.

## Silence after the last shot before the houses answer.
const TAIL_AFTER := 0.13
const LIGHT: Array[String] = ["pistol", "smg"]  # Kinds of gun

var _player: Player
var _tail_in := -1.0
var _tail := ""
var _rig: GunRig


func _init(player: Player, effects: GunFx) -> void:
	_player = player
	_player.shot.connect(_on_shot)
	_player.gun_sounded.connect(func(what: String) -> void: Sfx.play(what))
	_player.dry_fired.connect(Sfx.play.bind("dry_click"))
	effects.sounded.connect(func(what: String, at: Vector2) -> void: Sfx.play(what, at))


func _process(delta: float) -> void:
	if _tail_in > 0.0:
		_tail_in -= delta
		if _tail_in <= 0.0:
			Sfx.play(_tail)
	var rig := _player.rig()
	var fighting := _player.can_process() or _player.practising
	if rig != _rig:
		_rig = rig
		if rig.has_laser and fighting:
			Sfx.play("laser_on")
	Sfx.loop("laser_loop", rig.has_laser and rig.is_ready() and fighting)


static func shot_sound(rig: GunRig) -> String:
	if rig.silenced:
		return "shot_quiet" if rig.look["class"] in LIGHT else "shot_quiet_heavy"
	return rig.look["sound"]


func _on_shot(_ends: PackedVector2Array) -> void:
	var rig := _player.rig()
	Sfx.play(shot_sound(rig), Vector2.INF, float(rig.look.get("pitch", 1.0)))
	if not rig.silenced and rig.look.has("tail"):
		_tail = rig.look["tail"]
		_tail_in = TAIL_AFTER
