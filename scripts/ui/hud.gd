class_name Hud
extends CanvasLayer
## The display during a fight. Each corner is its own panel; this puts them together.

var _life := LifePanel.new()
var _thing := ThingPanel.new()
var _job := JobPanel.new()
var _kill := KillPanel.new()
var _gear := GearPanel.new()
var _coins := CoinPanel.new()
var _markers := CitizenMarkers.new()
var _speed := Look.label(24)
var _pain := TextureRect.new()
var _hurt := 0.0
var _clock := 0.0


func _ready() -> void:
	var root := Look.sheet()
	add_child(root)
	_pain.texture = _red_edges()
	_pain.stretch_mode = TextureRect.STRETCH_SCALE
	_pain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pain.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_pain)
	root.add_child(_markers)
	Look.place(root, _life, Vector2(0, 0), Rect2(36, 30, 600, 300))
	Look.place(root, _job, Vector2(1, 0), Rect2(-466, 30, 440, 210))
	Look.place(root, _gear, Vector2(1, 1), Rect2(-760, -230, 730, 210))
	Look.place(root, _kill, Vector2(0, 1), Rect2(40, -270, 700, 250))
	Look.place(root, _coins, Vector2(0, 1), Rect2(40, -330, 260, 56))
	root.add_child(_thing)
	_thing.anchor_right = 1.0
	_thing.offset_top = 28
	_thing.offset_bottom = 128
	_speed.add_theme_constant_override("outline_size", 8)
	_speed.add_theme_color_override("font_outline_color", Look.INK)
	Look.place(root, _speed, Vector2(0, 0.5), Rect2(40, 60, 900, 90))
	for item: Control in root.get_children():
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_banner(cause: Dictionary) -> void:
	_thing.announce(cause)


func clear_banner() -> void:
	_thing.clear()
	_hurt = 0.0


## Behind the level-up cards only the quiet panels stay.
func calm(quiet: bool) -> void:
	_thing.visible = not quiet
	if quiet:
		_hurt = 0.0


func show_hurt() -> void:
	_hurt = 1.0


func refresh(player: Player, mission: Mission, levels: Levels, causes: CauseDirector, kills: int, delta: float) -> void:
	_clock += delta
	_life.refresh(player, levels, delta)
	_thing.refresh(causes, delta)
	_kill.refresh(kills, delta)
	_gear.refresh(player, delta)
	_hurt = maxf(0.0, _hurt - delta * 2.5)
	var low := player.health <= player.max_health() * 0.3
	var glow := 0.55 + (0.2 * sin(_clock * 6.0) if Settings.flashes else 0.0) if low else 0.0
	_pain.modulate.a = maxf(glow, _hurt * (0.9 if Settings.flashes else 0.35))
	_pain.visible = _pain.modulate.a > 0.01


func show_citizens(citizens: Citizens, mission: Mission, hero: Vector2, playing: bool) -> void:
	_markers.visible = playing
	_markers.refresh(citizens, hero)
	_job.refresh(mission, citizens.saved_count)


func show_coins(amount: int, delta: float) -> void:
	_coins.refresh(amount, delta)


func show_speed(text: String, testing: bool) -> void:
	_speed.visible = testing or Settings.show_speed
	_speed.text = text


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


# Plain pieces other screens may use until they have their own look.

static func _place(root: Control, item: Control, anchor: Vector2, rect: Rect2) -> void:
	Look.place(root, item, anchor, rect)


static func _label(size: int) -> Label:
	var label := Look.label(size, Look.PAPER, Look.PLAIN, HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_color_override("font_outline_color", Look.INK)
	label.add_theme_constant_override("outline_size", 10)
	return label


static func _bar(colour: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.add_theme_stylebox_override("fill", Look.slab(colour, 0.25))
	bar.add_theme_stylebox_override("background", Look.slab(Look.INK, 0.25))
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar
