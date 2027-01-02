class_name BenchScreen
extends GameScreen
## The weapon bench: choose up to four guns, bolt things on, paint them, and try them on the spot.
## The hero on screen is the real one, holding the real gun.

const ROW := 66.0
const SLOTS_FROM := -46.0
const SLOT_NAMES := {"muzzle": "Muzzle", "sight": "Sight", "under": "Under", "magazine": "Magazine"}
## Dragging the picture turns the hero, this much per pixel.
const DRAG := 0.008
## The groups of the list, by the `class` in data/gun_looks.json. The last one is not a gun.
const TABS := {"pistol": "PISTOLS", "smg": "SMGS", "assault": "RIFLES", "battle": "BATTLE", "sniper": "SNIPERS", "shotgun": "SHOTGUNS",
	"heavy": "HEAVY", "melee": "MELEE"}
const LOCKED := "Try it here. To take it along, find it in a crate."

## The gun on the bench.
var gun := ""
## How far the hero is turned from showing the gun side on.
var turned := 0.0
## The group in the list now.
var tab := ""

var _player: Player
var _cards: Array[GunCard] = []
var _tabs: Dictionary[String, Button] = {}
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _file := GunFile.new()
var _slots: Dictionary[String, Button] = {}
var _paints: Array[PaintRow] = []
var _hint := Look.label(27, Look.PAPER, Look.SLANT)
var _carry: Array[Button] = []
var _try: Button
var _plain := Look.label(30, Look.PAPER, Look.SLANT)
var _factory: Button
var _wrap: Button
var _melee: Button
var _swing_in := 0.0


func _build() -> void:
	heading("GEAR UP", Vector2(0, 0), Vector2(70, 40), 84)
	for id: String in TABS:
		var button := menu_button(TABS[id], open_tab.bind(id), 19)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var box := button.get_theme_stylebox(state)
			box.content_margin_left = 2
			box.content_margin_right = 2
		Look.place(root, button, Vector2(0, 0.5), Rect2(60 + _tabs.size() % 4 * 106, -384 + _tabs.size() / 4 * 42, 102, 38))
		_tabs[id] = button
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	Look.place(root, _scroll, Vector2(0, 0.5), Rect2(60, -294, 436, 742))
	_list.add_theme_constant_override("separation", 7)
	_scroll.add_child(_list)
	Look.place(root, _file, Vector2(1, 0.5), Rect2(-700, -500, 640, 428))
	for slot: String in SLOT_NAMES:
		var button := menu_button("", turn.bind(slot), 29)
		button.mouse_entered.connect(_explain.bind(slot))
		button.focus_entered.connect(_explain.bind(slot))
		Look.place(root, button, Vector2(1, 0.5), Rect2(-700, SLOTS_FROM, 640, 46))
		_slots[slot] = button
	Look.place(root, _hint, Vector2(1, 0.5), Rect2(-690, 164, 630, 34))
	Look.place(root, _plain, Vector2(1, 0.5), Rect2(-690, -36, 620, 100))
	for title: String in ["Main", "Second"]:
		var row := PaintRow.new(title)
		row.painted.connect(_paint.bind(_paints.size()))
		Look.place(root, row, Vector2(1, 0.5), Rect2(-690, 212 + _paints.size() * 88, 640, 80))
		_paints.append(row)
	_factory = menu_button("FACTORY PAINT", func() -> void:
		Armoury.factory_paint(gun)
		_refresh(false), 28)
	Look.place(root, _factory, Vector2(1, 0.5), Rect2(-690, 392, 250, 46))
	_wrap = menu_button("", turn_wrap, 28)
	Look.place(root, _wrap, Vector2(1, 0.5), Rect2(-430, 392, 370, 46))
	Look.place(root, Look.panel(Color(Look.INK, 0.6)), Vector2(0.5, 1), Rect2(-474, -256, 560, 236))
	for slot in Armoury.CARRIED:
		var button := menu_button("KEY %d" % (slot + 1), _carry_as.bind(slot), 32)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.mouse_entered.connect(func() -> void: _hint.text = "Take this gun along on key %d." % (slot + 1))
		Look.place(root, button, Vector2(0.5, 1), Rect2(-450 + slot * 130, -168, 122, 56))
		_carry.append(button)
	_melee = menu_button("", open_tab.bind("melee"), 32)
	Look.place(root, _melee, Vector2(0.5, 1), Rect2(-450, -236, 512, 56))
	_try = menu_button("HOLD TO FIRE", func() -> void: pass, 36)
	Look.place(root, _try, Vector2(0.5, 1), Rect2(-450, -100, 272, 56))
	var load_up := menu_button("RELOAD", func() -> void: _player.weapon().reload(), 36)
	Look.place(root, load_up, Vector2(0.5, 1), Rect2(-166, -100, 228, 56))
	first = menu_button("DONE", leave, 44, true)
	Look.place(root, first, Vector2(0, 0), Rect2(500, 62, 180, 62))


func tell(player: Player) -> void:
	_player = player
	turned = 0.0
	_player.practising = true
	show_gun(Armoury.carried[0])
	open()


func leave() -> void:
	Armoury.drop_locked()
	Armoury.save()
	_player.take_guns()
	_player.figure.arm(Melee.new(Armoury.melee(_player.hero)))
	closed.emit()


func close() -> void:
	super()
	if _player:
		_player.practising = false


## Shows this group, what was found first. Melee weapons are tried by clicking them.
func open_tab(which: String) -> void:
	tab = which
	for card in _cards:
		card.queue_free()
	_cards.clear()
	var hero := _player.hero if tab == "melee" else ""
	var group := Melee.ids() if tab == "melee" else Armoury.ids().filter(func(id: String) -> bool: return Armoury.look(id)["class"] == tab)
	for found: bool in [true, false]:
		for id: String in group:
			if Finds.owns("melee" if hero != "" else "gun", id, hero) == found:
				var card := GunCard.new(id, hero)
				card.custom_minimum_size = Vector2(420, ROW)
				card.pressed.connect((show_swing if hero != "" else show_gun).bind(id))
				card.focus_entered.connect(card.queue_redraw)
				_list.add_child(card)
				_cards.append(card)
	_scroll.scroll_vertical = 0
	for id in _tabs:
		_tabs[id].modulate = Look.TAPE if id == tab else Color.WHITE
	_refresh(false)


func show_gun(id: String) -> void:
	gun = id
	if tab != Armoury.look(id)["class"]:
		open_tab(Armoury.look(id)["class"])
	_hint.text = "" if Finds.owns("gun", id) else LOCKED
	_refresh(true)


## The next thing that fits this slot, then nothing, then around again.
func turn(slot: String) -> void:
	var options := [""] + Armoury.options(slot)
	var now: String = Armoury.fitted.get(gun, {}).get(slot, "")
	Armoury.fit(gun, slot, options[(options.find(now) + 1) % options.size()])
	Sfx.play("equip")
	_refresh(true)
	_explain(slot)


## Takes this for the heavy swing. The hero swings it at once, to show it.
func show_swing(id: String) -> void:
	var hero := _player.hero
	if tab != "melee":
		open_tab("melee")
	Armoury.swung[hero] = id
	_player.figure.arm(Melee.new(id))
	_refresh(false)
	_hint.text = "" if Finds.owns("melee", id, hero) else LOCKED
	swing()


## The next pattern for the paint, drawn in the second colour.
func turn_wrap() -> void:
	Armoury.wrapped[gun] = (Armoury.wrap(gun) + 1) % Armoury.WRAPS.size()
	Sfx.play("equip")
	_refresh(false)


func swing() -> void:
	_swing_in = _player.figure.melee.windup()
	_player.winding_up.emit()
	_player.figure.wind_up(_swing_in)


func _process(delta: float) -> void:
	super(delta)
	if _swing_in > 0.0:
		_swing_in -= delta
		if _swing_in <= 0.0:
			_player.figure.swing()
			_player.swung.emit(0)
	if visible and _player:
		_player.practise(delta, is_ready() and _try.button_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if not is_ready():
		return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		turned += (event as InputEventMouseMotion).relative.x * DRAG
	elif event.is_action_pressed("reload"):
		_player.weapon().reload()
	elif event.is_action_pressed("swing") and _swing_in <= 0.0:
		swing()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
	focus_on_arrow(event, _cards[0])


func _carry_as(slot: int) -> void:
	if not Finds.owns("gun", gun):
		_hint.text = LOCKED
		Sfx.play("dry_click")
		return
	Armoury.carry(slot, gun)
	Sfx.play("weapon_swap")
	_refresh(false)


func _paint(colour: Color, which: int) -> void:
	Armoury.set_paint(gun, which, colour)
	_player.rig().repaint(Armoury.paint(gun), Armoury.wrap(gun))


func _explain(slot: String) -> void:
	var part: String = Armoury.fitted.get(gun, {}).get(slot, "")
	_hint.text = "Empty. Press to try what fits."
	if part != "":
		_hint.text = Db.row("attachments", part)["text"] if Finds.owns("attachment", part) else LOCKED


## `rebuild` puts a new gun in the hero's hands, with a full magazine.
func _refresh(rebuild: bool) -> void:
	if rebuild:
		_player.take_guns(0, [gun] as Array[String])
	var swinging := tab == "melee"
	var shown := _player.figure.melee.id if swinging else gun
	for card in _cards:
		card.on = card.id == shown
	_file.id = shown
	var fits := Armoury.slots(gun) if not swinging else []
	for slot in _slots:
		_slots[slot].visible = slot in fits
		_slots[slot].offset_top = SLOTS_FROM + maxi(0, fits.find(slot)) * 52
		_slots[slot].offset_bottom = _slots[slot].offset_top + 46
		var part: String = Armoury.fitted.get(gun, {}).get(slot, "")
		var row: Dictionary = Db.row("attachments", part) if part != "" else {}
		_slots[slot].text = "%s:  %s" % [SLOT_NAMES[slot], "%s (%s)" % [row["name"], row["kind"]] if part != "" else "Empty"]
	_melee.text = "SWING:  %s" % Melee.title(_player.figure.melee.id).to_upper()
	_plain.visible = fits.is_empty()
	_plain.text = "For the heavy swing, whatever gun is in the other hand." if swinging else "Nothing fits this one, and nothing needs to."
	var paint := Armoury.paint(gun) if not swinging else []
	for i in _paints.size():
		_paints[i].visible = i < paint.size()
		if _paints[i].visible:
			_paints[i].colour = paint[i]
	_factory.visible = not paint.is_empty()
	_wrap.visible = _factory.visible
	_wrap.text = "WRAP:  %s" % Armoury.WRAPS[Armoury.wrap(gun)]
	if not rebuild and _factory.visible:
		_player.rig().repaint(paint, Armoury.wrap(gun))
	for slot in _carry.size():
		_carry[slot].visible = not swinging
		_carry[slot].modulate = Look.TAPE if Armoury.carried.find(gun) == slot else Color(1, 1, 1, 1.0 if Finds.owns("gun", gun) else 0.45)
