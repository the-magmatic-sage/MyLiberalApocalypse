class_name SettingsScreen
extends GameScreen
## Sound, shake, flashes, the speed readout and full screen. Opens over the title or the pause screen.

const NAMES: Dictionary[String, String] = {"Master": "Overall", "Music": "Music", "Ambience": "Background", "Sfx": "Effects", "Voice": "Voices"}
const ROW := 66.0

var _top := 0.0


func _build() -> void:
	layer = 3
	root.add_child(Look.shade(Color(Look.INK, 0.96)))
	heading("SETTINGS", Vector2(0.5, 0.5), Vector2(-560, -450), 104)
	_top = -290.0
	for bus in Settings.BUSES:
		if AudioServer.get_bus_index(bus) >= 0:
			_slider(NAMES[bus] + " volume", Settings.volume[bus], func(share: float) -> void: Settings.set_volume(bus, share))
	_slider("Screen shake", Settings.shake, func(share: float) -> void: Settings.shake = share)
	_switch("Flashes", Settings.flashes, func(on: bool) -> void: Settings.flashes = on)
	_choice("Gore", ["BLOOD", "SLIME", "OFF"], Settings.gore, func(which: int) -> void: Settings.gore = which as Settings.Blood)
	_switch("Show speed (fps)", Settings.show_speed, func(on: bool) -> void: Settings.show_speed = on)
	_switch("Full screen", false, func(on: bool) -> void:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED))
	var done := menu_button("DONE", leave)
	Look.place(root, done, Vector2(0.5, 0.5), Rect2(-550, _top + 26, 300, 78))
	first = done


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
	var label := Look.label(40)
	label.text = text
	Look.place(root, label, Vector2(0.5, 0.5), Rect2(-550, _top + 6, 500, 54))


func _slider(text: String, share: float, change: Callable) -> void:
	_name(text)
	var bar := HSlider.new()
	bar.max_value = 1.0
	bar.step = 0.05
	bar.value = share
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.16)
	track.skew = Vector2(0.2, 0)
	track.content_margin_top = 12
	track.content_margin_bottom = 12
	bar.add_theme_stylebox_override("slider", track)
	for look: String in ["grabber_area", "grabber_area_highlight"]:
		var fill := track.duplicate() as StyleBoxFlat
		fill.bg_color = Look.PAPER if look == "grabber_area" else Look.TAPE
		bar.add_theme_stylebox_override(look, fill)
	var knob := _knob()
	for look: String in ["grabber", "grabber_highlight"]:
		bar.add_theme_icon_override(look, knob)
	Look.place(root, bar, Vector2(0.5, 0.5), Rect2(0, _top + 8, 420, 50))
	var number := Look.label(40, Look.TAPE, Look.LOUD, HORIZONTAL_ALIGNMENT_RIGHT)
	number.text = str(roundi(share * 100))
	Look.place(root, number, Vector2(0.5, 0.5), Rect2(440, _top + 6, 100, 54))
	bar.value_changed.connect(func(value: float) -> void:
		number.text = str(roundi(value * 100))
		change.call(value))
	_light(bar)
	_top += ROW


func _switch(text: String, on: bool, change: Callable) -> void:
	_name(text)
	var button := menu_button("", func() -> void: pass, 40)
	button.toggle_mode = true
	button.button_pressed = on
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.text = "ON" if on else "OFF"
	button.toggled.connect(func(now: bool) -> void:
		button.text = "ON" if now else "OFF"
		change.call(now))
	Look.place(root, button, Vector2(0.5, 0.5), Rect2(0, _top + 4, 180, 56))
	_top += ROW


## A button that goes round its options.
func _choice(text: String, options: Array[String], now: int, change: Callable) -> void:
	_name(text)
	var button := menu_button(options[now], func() -> void: pass, 40)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(func() -> void:
		var next := (options.find(button.text) + 1) % options.size()
		button.text = options[next]
		change.call(next))
	Look.place(root, button, Vector2(0.5, 0.5), Rect2(0, _top + 4, 180, 56))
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
