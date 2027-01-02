class_name Roster
extends GameScreen
## Hero select. The real hero stands on the left, the employee file is on the right.
## Mouse, 1 to 6, arrows or controller choose; the button or Enter starts.

signal picked(id: String)
signal shown(id: String)
## The player wants to change guns first.
signal bench
signal shop

const TAB := Vector2(286, 118)

var chosen := 0
var _rows: Dictionary = Db.table("characters")
var _tabs: Array[Button] = []
var _file := HeroFile.new()
var _go: Button


func _build() -> void:
	heading("WHO IS WORKING TODAY?", Vector2(0, 0), Vector2(70, 50), 84)
	Look.place(root, _file, Vector2(1, 0.5), Rect2(-800, -450, 720, 690))
	_go = menu_button("CLOCK IN", func() -> void: pick(chosen), 64, true)
	_go.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Look.place(root, _go, Vector2(1, 0.5), Rect2(-510, 252, 430, 98))
	var back := menu_button("BACK", closed.emit, 36)
	Look.place(root, back, Vector2(0, 0), Rect2(74, 178, 150, 54))
	var guns := menu_button("WEAPONS", bench.emit, 48)
	guns.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Look.place(root, guns, Vector2(1, 0.5), Rect2(-800, 264, 274, 76))
	var clothes := menu_button("LOCKER & MALL", shop.emit, 36)
	Look.place(root, clothes, Vector2(0, 0), Rect2(244, 178, 300, 54))
	var left := -(TAB.x + 14) * _rows.size() * 0.5
	for id: String in _rows:
		var i := _tabs.size()
		var tab := HeroTab.new()
		tab.number = i + 1
		tab.id = id
		tab.row = _rows[id]
		Look.place(root, tab, Vector2(0.5, 1), Rect2(left + i * (TAB.x + 14), -TAB.y - 36, TAB.x, TAB.y))
		tab.focus_entered.connect(show_hero.bind(i))
		tab.pressed.connect(func() -> void:
			if is_ready():
				show_hero(i))
		_tabs.append(tab)


func open() -> void:
	super()
	show_hero(chosen)


func show_hero(index: int) -> void:
	if not visible or index >= _rows.size():
		return
	chosen = index
	for i in _tabs.size():
		(_tabs[i] as HeroTab).on = i == index
	_file.row = _rows.values()[index]
	shown.emit(_rows.keys()[index])


func pick(index: int) -> void:
	if is_ready() and index < _rows.size():
		chosen = index
		picked.emit(_rows.keys()[index])


func _input(event: InputEvent) -> void:
	if not is_ready():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key >= KEY_1 and key < KEY_1 + _tabs.size():
			_tabs[key - KEY_1].grab_focus()
	# Enter on a tab starts at once. On the other buttons it does their own job.
	if event.is_action_pressed("ui_accept") and root.get_viewport().gui_get_focus_owner() in _tabs:
		root.get_viewport().set_input_as_handled()
		pick(chosen)
	elif event.is_action_pressed("ui_cancel"):
		root.get_viewport().set_input_as_handled()
		closed.emit()
	else:
		focus_on_arrow(event, _tabs[chosen])
