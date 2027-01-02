class_name GameSounds
extends Node
## Listens to the game and plays the matching sounds, so the fight code never mentions audio.

const LOW_HEALTH := 0.3
const STREAK_TIME := 0.7
## What each kind of skill sounds like.
const SKILLS := {"blast": "skill_blast", "freeze": "skill_freeze", "buff": "skill_buff", "summon": "skill_summon",
	"rush": "skill_kick", "shot": "shot_sniper", "throw": "swing_miss", "pull": "skill_freeze", "burn": "swing_miss"}

var _game: Main
var _player: Player
var _causes: CauseDirector
var _mission: Mission
var _skills: Array[Skill] = []
var _state := Main.State.TITLE
var _objective := 0
var _weapon := 0
var _jammed := false
var _skills_waiting := 0
var _groan_in := 1.0
var _help_in := 2.0
var _beat_in := 0.0
var _streak := 0
var _streak_left := 0.0


func _init(game: Main) -> void:
	_game = game


func _ready() -> void:
	_player = _game.player
	_player.shot.connect(_on_shot)
	_player.winding_up.connect(Sfx.play.bind("swing_windup"))
	_player.swung.connect(_on_swung)
	_player.dodged.connect(Sfx.play.bind("dodge"))
	_player.hurt.connect(Sfx.play.bind("hurt"))
	_player.crit.connect(func(at: Vector2, _amount: float) -> void: Sfx.play("crit", at))
	_player.companion_fired.connect(func(from: Vector2, _to: Vector2) -> void: Sfx.play("robot_shot", from))
	_player.skill_shown.connect(_on_skill)
	_player.healed.connect(Sfx.play.bind("heal"))
	_game.swarm.killed.connect(func(at: Vector2) -> void: Sfx.play("pop", at))
	_game.cells.collected.connect(_on_cells)
	_game.coins.collected.connect(func(_amount: int) -> void: Sfx.play("coin_pickup"))
	_game.citizens.saved.connect(func(at: Vector2) -> void: Sfx.play("citizen_saved", at))
	_game.citizens.bitten.connect(func(at: Vector2) -> void: Sfx.play("citizen_turned", at))


func _process(delta: float) -> void:
	Sfx.ear = _player.flat()
	_watch_run()
	_watch_state()
	if _state != Main.State.PLAY:
		return
	_watch_mission()
	_watch_hero()
	_tick_hero(delta)
	_tick_crowd(delta)


## A new run replaces these objects, so their old values mean nothing.
func _watch_run() -> void:
	if _causes != _game.causes:
		_causes = _game.causes
		_causes.announced.connect(func(_cause: Dictionary) -> void: Sfx.play("cause_siren"))
		_causes.started.connect(func(_cause: Dictionary) -> void: Sfx.play("cause_start"))
	if _mission != _game.mission:
		_mission = _game.mission
		_objective = _mission.index  # A checkpoint starts further in
	if _skills != _player.skills:
		_skills = _player.skills.duplicate()
		_weapon = _player.weapon_index
		_jammed = false
		_skills_waiting = 0
		_streak = 0


func _watch_state() -> void:
	var now := _game.state
	if now == _state:
		return
	match now:
		Main.State.ROSTER:
			Sfx.play("ui_click")
		Main.State.CHOICE:
			Sfx.play("card_deal")
		Main.State.DEAD:
			Sfx.play("player_down")
		Main.State.PLAY:
			if _state == Main.State.CHOICE:
				Sfx.play("card_pick")
			elif _state in [Main.State.TITLE, Main.State.ROSTER, Main.State.DEAD, Main.State.ENDED]:
				Sfx.play("hero_pick")  # A new run, not a return from a pause
	_state = now


func _watch_mission() -> void:
	if _mission.index > _objective:
		Sfx.play("objective_done")
	_objective = _mission.index


func _watch_hero() -> void:
	var jammed := _player.weapon().locked_for > 0.0
	if _weapon != _player.weapon_index:
		_weapon = _player.weapon_index
		Sfx.play("weapon_swap")
	elif jammed != _jammed:
		Sfx.play("weapon_jam" if jammed else "weapon_ready")
	_jammed = jammed
	var waiting := _skills.filter(func(one: Skill) -> bool: return one.wait > 0.0).size()
	if waiting < _skills_waiting:
		Sfx.play("skill_ready")
	_skills_waiting = waiting


func _tick_hero(delta: float) -> void:
	_streak_left -= delta
	_beat_in -= delta
	if _beat_in <= 0.0 and _player.health < _player.max_health() * LOW_HEALTH:
		_beat_in = 0.9
		Sfx.play("heartbeat")


## A few voices stand in for the crowd: more zombies nearby, more groans.
func _tick_crowd(delta: float) -> void:
	_groan_in -= delta
	if _groan_in <= 0.0:
		var near := _game.swarm.query_circle(_player.flat(), 16.0)
		_groan_in = randf_range(0.6, 1.4) * clampf(20.0 / maxf(near.size(), 1.0), 0.4, 2.5)
		if not near.is_empty():
			Sfx.play("groan", _game.swarm.position_of(near[randi() % near.size()]))
	_help_in -= delta
	if _help_in <= 0.0:
		_help_in = randf_range(1.5, 3.0)
		var scared := _game.citizens.slots.filter(func(one: Citizens.Citizen) -> bool:
			return one != null and one.mood == Citizens.Mood.FREE)
		if not scared.is_empty():
			Sfx.play("citizen_help", (scared.pick_random() as Citizens.Citizen).at)


func _on_swung(hits: int) -> void:
	Sfx.play("swing_miss" if hits == 0 else "swing_hit")
	if hits > 0:
		Sfx.play(_player.figure.melee.sound())


func _on_shot(ends: PackedVector2Array) -> void:
	if _game.swarm.last_hits > 0 and not ends.is_empty():
		Sfx.play("hit", ends[-1])


func _on_cells(_amount: int) -> void:
	_streak = _streak + 1 if _streak_left > 0.0 else 0
	_streak_left = STREAK_TIME
	Sfx.play("cell_pickup", Vector2.INF, Sfx.streak_pitch(_streak))


func _on_skill(skill: Skill, at: Vector2, _radius: float) -> void:
	var sound: String = SKILLS[skill.row["kind"]]
	if sound == "skill_blast" and int(skill.row["pulses"]) > 1:
		sound = "skill_kick"
	Sfx.play(sound, at)
