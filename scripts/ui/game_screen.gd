class_name GameScreen
extends CanvasLayer
## Base of every full-screen menu: opening, closing, and moving through buttons by mouse, arrows or controller.

signal closed

## Stops a click or key meant for the fight from pressing a button.
const INPUT_DELAY := 0.3

var root := Look.sheet()
var age := 0.0
## Focused once the delay has passed, so Enter or A works at once. Leave it empty for none.
var first: Control


func _ready() -> void:
	layer = 2
	visible = false
	add_child(root)
	_build()


func _build() -> void:
	pass


func open() -> void:
	age = 0.0
	visible = true
	root.modulate.a = 0.0
	# Released now, or an old button would answer the next key press.
	var held := root.get_viewport().gui_get_focus_owner()
	if held:
		held.release_focus()


func close() -> void:
	visible = false


func is_ready() -> bool:
	return visible and age >= INPUT_DELAY


func _process(delta: float) -> void:
	if not visible:
		return
	var before := age
	age += delta
	root.modulate.a = minf(1.0, age / 0.12)
	if first and before < INPUT_DELAY and age >= INPUT_DELAY and root.get_viewport().gui_get_focus_owner() == null:
		first.grab_focus()


## Arrows on a screen where nothing is focused yet start at this button.
func focus_on_arrow(event: InputEvent, target: Control) -> void:
	if target.get_viewport().gui_get_focus_owner() == null:
		for arrow: String in ["ui_left", "ui_right", "ui_up", "ui_down"]:
			if event.is_action_pressed(arrow):
				target.grab_focus()
				target.get_viewport().set_input_as_handled()
				return


## A pill that turns yellow under the mouse or focus. Each screen has one `main` button, which is red.
func menu_button(text: String, action: Callable, size := 58, main := false) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var rest := Look.RED if main else Color(Look.INK, 0.82)
	button.set_meta("rest", rest)
	button.add_theme_font_override("font", Look.LOUD)
	button.add_theme_font_size_override("font_size", size)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Look.PAPER if state == "font_color" else Look.INK)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := Look.block(rest if state == "normal" else (Look.PAPER if state == "pressed" else Look.TAPE), 40)
		box.content_margin_left = size * 0.62
		box.content_margin_right = size * 0.62
		if main:
			box.border_color = Look.PAPER
			box.set_border_width_all(5)
		# The focus box is drawn over the words, so it is only an edge. See _keep_lit.
		if state == "focus":
			box.draw_center = false
			box.border_color = Look.PAPER
			box.set_border_width_all(4)
		button.add_theme_stylebox_override(state, box)
	button.focus_entered.connect(_keep_lit.bind(button, true))
	button.focus_exited.connect(_keep_lit.bind(button, false))
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(func() -> void:
		if is_ready():
			action.call())
	return button


func _keep_lit(button: Button, lit: bool) -> void:
	# Focus taken by the mouse is hidden, so Godot would use the normal colour on the lit box.
	button.add_theme_color_override("font_color", Look.INK if lit else Look.PAPER)
	(button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Look.TAPE if lit else (button.get_meta("rest") as Color)


## Makes this the one red button of the screen, or an ordinary one again.
func lead(button: Button, main: bool) -> void:
	button.set_meta("rest", Look.RED if main else Color(Look.INK, 0.82))
	for state: String in ["normal", "hover", "pressed"]:
		var box := button.get_theme_stylebox(state) as StyleBoxFlat
		box.border_color = Look.PAPER
		box.set_border_width_all(5 if main else 0)
	_keep_lit(button, button.has_focus())


## A column of menu lines. The first one is the main one, and is returned.
func menu(lines: Array, anchor: Vector2, at: Vector2, width := 430.0, size := 58) -> Button:
	var step := size * 1.45
	var top: Button
	for i in lines.size():
		var button := menu_button(lines[i][0], lines[i][1], size, i == 0)
		Look.place(root, button, anchor, Rect2(at.x, at.y + i * step, width, step - 12))
		if i == 0:
			top = button
	return top


## A big heading on a red sticker, a little crooked.
func heading(text: String, anchor: Vector2, at: Vector2, size := 96) -> Label:
	var label := Look.label(size, Color.WHITE, Look.LOUD)
	label.add_theme_stylebox_override("normal", Look.sticker(Look.RED))
	label.text = text
	label.rotation_degrees = -2.0
	Look.place(root, label, anchor, Rect2(at, Vector2(10, size * 1.15)))
	return label
