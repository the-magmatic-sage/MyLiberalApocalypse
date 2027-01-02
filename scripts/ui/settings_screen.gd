class_name SettingsScreen
extends GameScreen
## What this computer has to work for, sound, and how the game plays. Opens over the title or the break.

const NAMES: Dictionary[String, String] = {"Master": "Overall", "Music": "Music", "Ambience": "Background", "Sfx": "Effects", "Voice": "Voices"}
const ABOUT: Dictionary[String, String] = {
	"SLOW PC": "Small crowds, soft picture", "NORMAL": "150 zombies, all effects", "FAST PC": "250 zombies, smooth edges"}
const ROW := 62.0
const COLUMN := 540.0
const COLUMNS: Array[float] = [-870.0, -270.0, 330.0]
const TOP := -150.0

var _left := 0.0
var _top := 0.0
var _presets: Dictionary[String, Button] = {}
## Puts the controls back in line with the settings after a preset was chosen.
var _refreshers: Array[Callable] = []
var _filling := false


func _build() -> void:
	layer = 3
	root.add_child(Look.shade(Color(Look.INK, 0.96)))
	heading("SETTINGS", Vector2(0.5, 0.5), Vector2(-870, -480), 92)
	_build_presets()
	_column(0, "THIS COMPUTER")
	_slider("Zombies at once", func() -> float: return Settings.crowd, func(value: float) -> void: Settings.crowd = int(value), CrowdSize.LEAST, CrowdSize.MOST, 10)
	_slider("Sharpness", func() -> float: return Settings.sharpness * 100.0, func(value: float) -> void: Settings.sharpness = value / 100.0, Settings.LEAST_SHARP * 100, 100, 5)
	_switch("Glow, mist, mirror", func() -> bool: return Settings.effects, func(on: bool) -> void: Settings.effects = on)
	_switch("Smooth edges", func() -> bool: return Settings.smooth, func(on: bool) -> void: Settings.smooth = on)
	_switch("Ease off when slow", func() -> bool: return Settings.ease_off, func(on: bool) -> void: Settings.ease_off = on)
	_switch("Show speed (fps)", func() -> bool: return Settings.show_speed, func(on: bool) -> void: Settings.show_speed = on)
	_switch("Full screen", func() -> bool: return DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN, func(on: bool) -> void:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED))
	var note := Look.label(26, Look.MUTED)
	note.text = "In a smaller crowd every zombie hits harder and pays more, so the job stays about as hard."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Look.place(root, note, Vector2(0.5, 0.5), Rect2(_left, _top + 8, COLUMN - 20, 70))
	_column(1, "SOUND")
	for bus in Settings.BUSES:
		if AudioServer.get_bus_index(bus) >= 0:
			_slider(NAMES[bus], func() -> float: return Settings.volume[bus] * 100.0, func(value: float) -> void: Settings.set_volume(bus, value / 100.0), 0, 100, 5)
	_column(2, "THE FIGHT")
	_slider("Screen shake", func() -> float: return Settings.shake * 100.0, func(value: float) -> void: Settings.shake = value / 100.0, 0, 100, 5)
	_switch("Flashes", func() -> bool: return Settings.flashes, func(on: bool) -> void: Settings.flashes = on)
	_choice("Gore", ["BLOOD", "SLIME", "OFF"], Settings.gore, func(which: int) -> void: Settings.gore = which as Settings.Blood)
	_switch("Hit numbers", func() -> bool: return Settings.hit_numbers, func(on: bool) -> void: Settings.hit_numbers = on)
	_switch("Zombie map", func() -> bool: return Settings.radar, func(on: bool) -> void: Settings.radar = on)
	var done := menu_button("DONE", leave)
	Look.place(root, done, Vector2(0.5, 0.5), Rect2(570, 400, 290, 78))
	first = done
	_refresh()


func open() -> void:
	_refresh()
	super()


func _build_presets() -> void:
	var i := 0
	for id in Settings.PRESETS:
		var button := menu_button(id, func() -> void:
			Settings.use_preset(id)
			_changed(), 50)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		for look: String in ["normal", "hover", "pressed"]:
			(button.get_theme_stylebox(look) as StyleBoxFlat).content_margin_bottom = 38
		var about := Look.label(27, Color.WHITE, Look.PLAIN, HORIZONTAL_ALIGNMENT_CENTER)
		about.text = ABOUT[id]
		button.add_child(about)
		about.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		about.offset_top = -44
		about.offset_bottom = -6
		button.draw.connect(func() -> void:
			var lit := button.is_hovered() or button.has_focus() or button.button_pressed
			about.modulate = Look.INK if lit else Look.PAPER)
		Look.place(root, button, Vector2(0.5, 0.5), Rect2(COLUMNS[i], -330, COLUMN - 20, 112))
		_presets[id] = button
		i += 1


func _column(index: int, title: String) -> void:
	_left = COLUMNS[index]
	_top = TOP
	var label := Look.label(34, Look.TAPE, Look.SLANT)
	label.text = title
	Look.place(root, label, Vector2(0.5, 0.5), Rect2(_left, _top - 40, COLUMN, 44))
	var line := Look.shade(Look.TAPE)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_preset(Control.PRESET_TOP_LEFT)
	Look.place(root, line, Vector2(0.5, 0.5), Rect2(_left, _top + 6, COLUMN - 20, 4))
	_top += 22


## After any control was used: the game picks it up at once, also during a break.
func _changed() -> void:
	if _filling:
		return
	get_tree().call_group("atmosphere", "use_settings")
	_refresh()


func _refresh() -> void:
	_filling = true
	for refresher in _refreshers:
		refresher.call()
	_filling = false
	for id in _presets:
		var on := Settings.preset() == id
		var box := _presets[id].get_theme_stylebox("normal") as StyleBoxFlat
		box.border_color = Look.TAPE
		box.set_border_width_all(6 if on else 0)


func leave() -> void:
	Settings.save()
	close()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_ready():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		leave()
	focus_on_arrow(event, first)


func _name(text: String) -> void:
	var label := Look.label(33)
	label.text = text
	Look.place(root, label, Vector2(0.5, 0.5), Rect2(_left, _top + 4, 250, 50))


func _slider(text: String, now: Callable, change: Callable, least: float, most: float, step: float) -> void:
	_name(text)
	var bar := HSlider.new()
	bar.min_value = least
	bar.max_value = most
	bar.step = step
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.16)
	track.skew = Vector2(0.2, 0)
	track.content_margin_top = 11
	track.content_margin_bottom = 11
	bar.add_theme_stylebox_override("slider", track)
	for look: String in ["grabber_area", "grabber_area_highlight"]:
		var fill := track.duplicate() as StyleBoxFlat
		fill.bg_color = Look.PAPER if look == "grabber_area" else Look.TAPE
		bar.add_theme_stylebox_override(look, fill)
	var knob := _knob()
	for look: String in ["grabber", "grabber_highlight"]:
		bar.add_theme_icon_override(look, knob)
	Look.place(root, bar, Vector2(0.5, 0.5), Rect2(_left + 250, _top + 6, 190, 46))
	var number := Look.label(38, Look.TAPE, Look.SLANT, HORIZONTAL_ALIGNMENT_RIGHT)
	Look.place(root, number, Vector2(0.5, 0.5), Rect2(_left + 440, _top + 3, 80, 50))
	_refreshers.append(func() -> void:
		bar.value = now.call()
		number.text = str(roundi(bar.value)))
	bar.value_changed.connect(func(value: float) -> void:
		number.text = str(roundi(value))
		if not _filling:
			change.call(value)
			_changed())
	_light(bar)
	_top += ROW


func _switch(text: String, now: Callable, change: Callable) -> void:
	_name(text)
	var button := menu_button("", func() -> void: pass, 36)
	button.toggle_mode = true
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_refreshers.append(func() -> void:
		button.set_pressed_no_signal(now.call())
		button.text = "ON" if button.button_pressed else "OFF")
	button.toggled.connect(func(on: bool) -> void:
		button.text = "ON" if on else "OFF"
		change.call(on)
		_changed())
	Look.place(root, button, Vector2(0.5, 0.5), Rect2(_left + 350, _top + 3, 170, 50))
	_top += ROW


## A button that goes round its options.
func _choice(text: String, options: Array[String], now: int, change: Callable) -> void:
	_name(text)
	var button := menu_button(options[now], func() -> void: pass, 36)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(func() -> void:
		var next := (options.find(button.text) + 1) % options.size()
		button.text = options[next]
		change.call(next))
	Look.place(root, button, Vector2(0.5, 0.5), Rect2(_left + 350, _top + 3, 170, 50))
	_top += ROW


## Lights the row that the arrows are on.
func _light(item: Control) -> void:
	item.focus_entered.connect(func() -> void: item.modulate = Look.TAPE)
	item.focus_exited.connect(func() -> void: item.modulate = Color.WHITE)


static func _knob() -> ImageTexture:
	var image := Image.create_empty(20, 44, false, Image.FORMAT_RGBA8)
	image.fill(Look.INK)
	image.fill_rect(Rect2i(4, 4, 12, 36), Color.WHITE)
	return ImageTexture.create_from_image(image)
