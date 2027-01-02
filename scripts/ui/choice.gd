class_name Choice
extends GameScreen
## The level-up screen: pick one of three price tags by mouse, 1 2 3, arrows or controller.

signal picked(offer: Levels.Offer)
signal reroll_asked

const GAP := 56.0
const WAIT := 0.45

var _offers: Array[Levels.Offer] = []
var _cards: Array[Button] = []
var _title := Look.label(96, Color.WHITE, Look.LOUD, HORIZONTAL_ALIGNMENT_CENTER)
var _level := Look.label(40, Look.TAPE, Look.SLANT, HORIZONTAL_ALIGNMENT_CENTER)
var _reroll: Button


func _build() -> void:
	root.add_child(Look.shade(Color(Look.INK, 0.8)))
	var band := StyleBoxFlat.new()
	band.bg_color = Look.RED
	band.skew = Vector2(0.14, 0)
	_title.add_theme_stylebox_override("normal", band)
	_title.text = "PICK YOUR GAINS"
	_title.rotation_degrees = -1.5
	Look.place(root, _level, Vector2(0.5, 0.5), Rect2(-500, -462, 1000, 50))
	Look.place(root, _title, Vector2(0.5, 0.5), Rect2(-410, -404, 820, 104))
	_reroll = menu_button("", _ask_reroll, 40)
	_reroll.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Look.place(root, _reroll, Vector2(0.5, 0.5), Rect2(-230, 376, 460, 64))


func offer(levels: Levels, offers: Array[Levels.Offer]) -> void:
	_offers = offers
	open()
	_level.text = "BEFORE YOUR SHIFT" if levels.level == 1 else "LEVEL %d" % (levels.level - levels.waiting + 1)
	_reroll.text = "R   REROLL  (%d LEFT)" % levels.rerolls
	_reroll.visible = levels.rerolls > 0 and offers[0].id != ""
	for old in _cards:
		old.queue_free()
	_cards.clear()
	var wide := GainTag.SIZE.x
	var left := -(wide * offers.size() + GAP * (offers.size() - 1)) * 0.5
	for i in offers.size():
		var tag := GainTag.new(i, offers[i])
		Look.place(root, tag, Vector2(0.5, 0.5), Rect2(Vector2(left + i * (wide + GAP), -250), GainTag.SIZE))
		tag.pressed.connect(pick.bind(i))
		_cards.append(tag)


func pick(index: int) -> void:
	if visible and age >= WAIT and index < _offers.size():
		picked.emit(_offers[index])


## No card starts focused, so mashing dodge (Space or A) cannot pick one.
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
	focus_on_arrow(event, _cards[0])


func _ask_reroll() -> void:
	if _reroll.visible and age >= WAIT:
		reroll_asked.emit()
