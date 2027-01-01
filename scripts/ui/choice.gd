class_name Choice
extends CanvasLayer
## The level-up screen: pick one of three cards by mouse, 1 2 3, arrows or controller.

signal picked(offer: Levels.Offer)
signal reroll_asked

const CARD := Vector2(440, 480)
const GAP := 48.0
## Stops a click or key meant for the fight from picking a card.
const INPUT_DELAY := 0.45

var _offers: Array[Levels.Offer] = []
var _cards: Array[Button] = []
var _age := 0.0
var _rules: Dictionary = Db.table("boosts")["rules"]
var _rows: Dictionary = Db.table("boosts")["boosts"]
var _title := Hud._label(64)
var _reroll := Button.new()
var _root := Control.new()


func _ready() -> void:
	layer = 2
	visible = false
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.05, 0.12, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	Hud._place(_root, _title, Vector2(0.5, 0.5), Rect2(-800, -400, 1600, 90))
	Hud._place(_root, _reroll, Vector2(0.5, 0.5), Rect2(-230, 290, 460, 64))
	_reroll.add_theme_font_size_override("font_size", 28)
	_reroll.pressed.connect(_ask_reroll)


func open(levels: Levels, offers: Array[Levels.Offer]) -> void:
	_offers = offers
	_age = 0.0
	_title.text = "LEVEL %d: PICK YOUR GAINS" % (levels.level - levels.waiting + 1)
	_reroll.text = "R   Reroll (%d left)" % levels.rerolls
	_reroll.visible = levels.rerolls > 0 and offers[0].id != ""
	for card in _cards:
		card.queue_free()
	_cards.clear()
	var left := -(CARD.x * offers.size() + GAP * (offers.size() - 1)) * 0.5
	for i in offers.size():
		var card := _card(i, offers[i])
		Hud._place(_root, card, Vector2(0.5, 0.5), Rect2(Vector2(left + i * (CARD.x + GAP), -240), CARD))
		card.pressed.connect(pick.bind(i))
		_cards.append(card)
	visible = true


func close() -> void:
	visible = false


func pick(index: int) -> void:
	if visible and _age >= INPUT_DELAY and index < _offers.size():
		picked.emit(_offers[index])


func _process(delta: float) -> void:
	_age += delta


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key >= KEY_1 and key <= KEY_3:
			pick(key - KEY_1)
		elif key == KEY_R:
			_ask_reroll()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y:
		_ask_reroll()
	# No card starts focused, so mashing dodge (Space or A) cannot pick one.
	if get_viewport().gui_get_focus_owner() == null:
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			_cards[_cards.size() >> 1].grab_focus()


func _ask_reroll() -> void:
	if _reroll.visible and _age >= INPUT_DELAY:
		reroll_asked.emit()


func _card(index: int, offer: Levels.Offer) -> Button:
	var card := Button.new()
	var rarity: Dictionary = _rules["rarities"][offer.rarity]
	var colour := Color(rarity["colour"] as String)
	for look: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.13, 0.11, 0.22) if look == "normal" else Color(0.22, 0.19, 0.36)
		box.draw_center = look != "focus"
		box.border_color = colour if look == "normal" else Color.WHITE
		box.set_border_width_all(6)
		box.set_corner_radius_all(18)
		card.add_theme_stylebox_override(look, box)
	if offer.id == "":
		_line(card, 110, 46, "Deep Breath", Color.WHITE)
		_line(card, 200, 40, "Heal %d" % int(_rules["fallback_heal"]), colour)
		_line(card, 300, 26, "Nothing left to learn.", Color(0.8, 0.8, 0.9))
	else:
		var row: Dictionary = _rows[offer.id]
		_line(card, 24, 30, rarity["name"], colour)
		_line(card, 92, 42, row["name"], Color.WHITE)
		_line(card, 180, 38, (row["effect"] as String) % roundi(offer.amount * 100.0), colour)
		_line(card, 268, 26, row["joke"], Color(0.8, 0.8, 0.9))
		_line(card, 356, 28, "NEW" if offer.next_level == 1 else "Level %d of %d" % [
			offer.next_level, int(_rules["max_level"])], Color(0.6, 1.0, 0.65))
	_line(card, 412, 34, str(index + 1), Color.WHITE)
	return card


func _line(card: Button, top: float, size: int, text: String, colour: Color) -> void:
	var label := Hud._label(size)
	label.text = text
	label.add_theme_color_override("font_color", colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(20, top)
	label.size = Vector2(CARD.x - 40, 50)
	card.add_child(label)
