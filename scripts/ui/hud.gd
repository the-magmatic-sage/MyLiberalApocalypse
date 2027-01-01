class_name Hud
extends CanvasLayer
## Health, heat, objective, Current Thing banner, cards and the speed readout.

var _health := _bar(Color(0.3, 0.85, 0.4))
var _cells := _bar(Color(1.0, 0.45, 0.72))
var _level := _label(28)
var _gains := _label(24)
var _heat := _bar(Color(1.0, 0.55, 0.15))
var _weapon := _label(26)
var _skill := _label(26)
var _objective := _label(30)
var _countdown := _label(28)
var _banner := _label(72)
var _opening := _label(30)
var _speed := _label(24)
var _saved := _label(26)
var _markers := CitizenMarkers.new()
var _card := _label(40)
var _shade := ColorRect.new()
var _banner_left := 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.add_child(_markers)
	_place(root, _health, Vector2(0, 0), Rect2(40, 40, 380, 30))
	_place(root, _level, Vector2(0, 0), Rect2(40, 78, 380, 36))
	_place(root, _gains, Vector2(0, 0), Rect2(40, 122, 380, 150))
	_place(root, _cells, Vector2(0, 0), Rect2(0, 0, 0, 16))
	_cells.anchor_right = 1.0
	_place(root, _skill, Vector2(1, 1), Rect2(-760, -164, 720, 36))
	_place(root, _weapon, Vector2(1, 1), Rect2(-420, -120, 380, 36))
	_place(root, _heat, Vector2(1, 1), Rect2(-420, -74, 380, 30))
	_place(root, _objective, Vector2(1, 0), Rect2(-760, 36, 720, 44))
	_place(root, _saved, Vector2(1, 0), Rect2(-760, 82, 720, 40))
	_place(root, _countdown, Vector2(0.5, 0), Rect2(-400, 30, 800, 40))
	_place(root, _banner, Vector2(0.5, 0), Rect2(-800, 76, 1600, 90))
	_place(root, _opening, Vector2(0.5, 0), Rect2(-800, 172, 1600, 44))
	_place(root, _speed, Vector2(0, 1), Rect2(40, -130, 900, 90))
	_shade.color = Color(0.06, 0.05, 0.12, 0.82)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_shade)
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_card)
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_gains.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_skill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_banner.add_theme_color_override("font_color", Color(1.0, 0.86, 0.25))


func show_card(text: String) -> void:
	_card.text = text
	_card.visible = true
	_shade.visible = true


func hide_card() -> void:
	_card.visible = false
	_shade.visible = false


func show_banner(cause: Dictionary) -> void:
	_banner.text = cause["banner"]
	_opening.text = cause["opening"]
	_banner_left = 6.0


func clear_banner() -> void:
	_banner_left = 0.0


func refresh(player: Player, mission: Mission, levels: Levels, next_cause: float, delta: float) -> void:
	_health.max_value = player.max_health()
	_health.value = player.health
	_refresh_levels(levels)
	var weapon := player.weapon()
	_heat.value = weapon.heat / weapon.heat_capacity() * 100.0
	_weapon.text = "%s%s" % [weapon.stats["name"], "  JAMMED" if weapon.locked_for > 0.0 else ""]
	var skill := player.skill
	_skill.text = "R   %s   %s" % [skill.row["name"], "READY" if skill.wait <= 0.0 else str(ceili(skill.wait))]
	_skill.modulate = Color(0.6, 1.0, 0.65) if skill.wait <= 0.0 else Color(0.7, 0.7, 0.8)
	_objective.text = "%s  %d / %d" % [mission.objective()["text"], int(mission.progress), int(mission.goal())]
	_countdown.text = "New Current Thing in %d" % ceili(next_cause)
	_banner_left = maxf(0.0, _banner_left - delta)
	_banner.visible = _banner_left > 0.0
	_opening.visible = _banner_left > 0.0


func show_citizens(citizens: Citizens, hero: Vector2, playing: bool) -> void:
	_markers.visible = playing
	_markers.refresh(citizens, hero)
	_saved.text = "Citizens saved  %d" % citizens.saved_count


func _refresh_levels(levels: Levels) -> void:
	_cells.max_value = levels.needed()
	_cells.value = levels.cells
	_level.text = "LEVEL %d" % levels.level
	var lines := PackedStringArray()
	for id in levels.owned:
		lines.append("%s %d" % [Db.row("boosts", "boosts")[id]["name"], levels.owned[id]])
	_gains.text = "\n".join(lines)


func show_speed(text: String) -> void:
	_speed.text = text


static func _place(root: Control, item: Control, anchor: Vector2, rect: Rect2) -> void:
	root.add_child(item)
	item.anchor_left = anchor.x
	item.anchor_right = anchor.x
	item.anchor_top = anchor.y
	item.anchor_bottom = anchor.y
	item.offset_left = rect.position.x
	item.offset_top = rect.position.y
	item.offset_right = rect.end.x
	item.offset_bottom = rect.end.y


static func _label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.1))
	label.add_theme_constant_override("outline_size", 10)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _bar(colour: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	var fill := StyleBoxFlat.new()
	fill.bg_color = colour
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.04, 0.1, 0.75)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar
