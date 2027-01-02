class_name Hud
extends CanvasLayer
## The display during a fight. Each corner is its own panel; this puts them together.
## What is always needed stays. Gains, coins and the people saved show up when they change, then go away.

## How long a panel stays after its number changed.
const LINGER := 5.0

var boss := BossBar.new()
var marks := ZombieMarks.new()

var _life := LifePanel.new()
var _thing := ThingPanel.new()
var _job := JobPanel.new()
var _kill := KillPanel.new()
var _gear := GearPanel.new()
var _coins := CoinPanel.new()
var _markers := CitizenMarkers.new()
var _tags := FoeTags.new()
var _pointer := ObjectivePointer.new()
var _radar := Radar.new()
var _notice := NoticeCard.new()
var _speed := Look.label(24)
var _pain := TextureRect.new()
var _hurt := 0.0
var _clock := 0.0
var _calm := false


func _ready() -> void:
	_coins.fades = true
	var root := Look.sheet()
	add_child(root)
	_pain.texture = _red_edges()
	_pain.stretch_mode = TextureRect.STRETCH_SCALE
	_pain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pain.set_anchors_preset(Control.PRESET_FULL_RECT)
	# What belongs to the world lies under the panels.
	for item: Control in [_pain, _markers, _tags, _pointer, marks]:
		root.add_child(item)
	Look.place(root, _life, Vector2(0, 0), Rect2(36, 30, 640, 420))
	Look.place(root, _job, Vector2(1, 0), Rect2(-466, 30, 440, 220))
	Look.place(root, _radar, Vector2(1, 0), Rect2(-466, 260, 440, 230))
	Look.place(root, _gear, Vector2(1, 1), Rect2(-1000, -210, 974, 190))
	Look.place(root, _kill, Vector2(0, 1), Rect2(40, -270, 700, 250))
	Look.place(root, _coins, Vector2(0, 1), Rect2(44, -196, 260, 52))
	root.add_child(boss)
	root.add_child(_thing)
	_thing.anchor_right = 1.0
	_thing.offset_top = 28
	_thing.offset_bottom = 128
	Look.place(root, _notice, Vector2(0.5, 1), Rect2(-380, -330, 760, 90))
	_speed.add_theme_constant_override("outline_size", 8)
	_speed.add_theme_color_override("font_outline_color", Look.INK)
	Look.place(root, _speed, Vector2(0, 0.5), Rect2(40, 60, 900, 90))
	for item: Control in root.get_children():
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_banner(cause: Dictionary) -> void:
	_thing.announce(cause)


func clear_banner() -> void:
	_thing.clear()
	_notice.clear()
	marks.clear()
	_hurt = 0.0


## Behind the level-up cards only the quiet panels stay.
func calm(quiet: bool) -> void:
	_calm = quiet
	for item: Control in [_thing, _tags, _pointer, marks, _markers, _gear, _notice]:
		item.visible = not quiet
	if quiet:
		_hurt = 0.0


func show_hurt() -> void:
	_hurt = 1.0


func refresh(player: Player, _mission: Mission, levels: Levels, causes: CauseDirector, kills: int, delta: float) -> void:
	_clock += delta
	_life.refresh(player, levels, delta, _calm)
	_thing.refresh(causes, delta, BossBar.BOTTOM + ThingPanel.TAG if boss.visible else 124.0)
	_kill.refresh(kills, delta)
	_gear.refresh(player, delta)
	_hurt = maxf(0.0, _hurt - delta * 2.5)
	var low := player.health <= player.max_health() * 0.3
	var glow := 0.55 + (0.2 * sin(_clock * 6.0) if Settings.flashes else 0.0) if low else 0.0
	_pain.modulate.a = maxf(glow, _hurt * (0.9 if Settings.flashes else 0.35))
	_pain.visible = _pain.modulate.a > 0.01


## Everything that is tied to a place on the map.
func show_world(game: Main, delta: float) -> void:
	var mission := game.mission
	var hero := game.player.flat()
	_markers.refresh(game.citizens, hero, BossBar.BOTTOM if boss.visible else CitizenMarkers.HUD_EDGE)
	_job.refresh(mission, game.citizens.saved_count, game.citizens.alive() > 0, delta)
	_radar.refresh(game, delta)
	boss.refresh(game.stage.boss, delta)
	if _calm:
		return
	_tags.refresh(game)
	marks.refresh(game, delta)
	var leads := game.stress == 0 and mission.row.has("map") and not mission.fighting and not mission.done
	_pointer.refresh(game.stage.pointed_at() if leads else Vector2.INF, hero)


func show_coins(amount: int, delta: float) -> void:
	_coins.refresh(amount, delta)


## A short word from the game itself, such as what it switched off to stay fast.
func notice(title: String, why: String) -> void:
	_notice.tell(title, why)


func show_speed(text: String, testing: bool) -> void:
	_speed.visible = testing or Settings.show_speed
	_speed.text = text


## 1 while something changed a short time ago, then fading to 0.
static func lingering(age: float) -> float:
	return clampf((LINGER - age) / 0.5, 0.0, 1.0)


static func _red_edges() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	fade.colors = PackedColorArray([Color(Look.RED, 0.0), Color(Look.RED, 0.0), Color(Look.RED, 0.85)])
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.width = 128
	picture.height = 128
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 1.0)
	return picture
