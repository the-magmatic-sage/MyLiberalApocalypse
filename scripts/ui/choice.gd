class_name Choice
extends GameScreen
## The level-up screen: a slot machine that rolls three cards, and then lets one be picked
## by mouse, 1 2 3, arrows or controller. The offers are decided before. Nothing is staked, and skipping changes nothing.

signal picked(offer: Levels.Offer)
signal reroll_asked

const BEST := "goated"
const GOLD := Color("e0a030")
const GAP := 48.0
## The upper edge of the cards, from the middle of the screen.
const TOP := -228.0
## A click or key meant for the fight does not pick.
const WAIT := 0.45
## When the cards stop on an ordinary level-up: too quick to wait for.
const QUICK: Array[float] = [0.22, 0.3, 0.38]
## With one of the best cards, it is a show: the lever, the others, and then the best ones, which take longer.
const START := 0.35
const FIRST_STOP := 0.9
const NEXT_STOP := 0.45
const BEST_STOP := 1.5
const SKIP_WAIT := 0.6
const SKIP_HINT: Array[String] = ["CLICK OR", "[SPACE]", "TO SKIP"]

var _offers: Array[Levels.Offer] = []
var _cards: Array[GainCard] = []
var _show := false
## When the last card stopped, or -1.
var _stopped := -1.0
var _passed := 0
var _above := ""
var _machine := Cabinet.new()
var _tray := Look.sheet()
var _reroll: Button


static func is_best(what: Levels.Offer) -> bool:
	return what.id != "" and what.rarity == BEST


func _build() -> void:
	var shade := Look.shade(Color(Look.INK, 0.72))
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	Look.place(root, _machine, Vector2(0.5, 0.5), Rect2())
	root.add_child(_tray)
	_reroll = menu_button("", _ask_reroll, 27)
	_reroll.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Look.place(root, _reroll, Vector2(0.5, 0.5), Rect2(774, 196, 172, 84))
	Look.place(root, _machine.dust(), Vector2(0.5, 0.5), Rect2())


func offer(levels: Levels, offers: Array[Levels.Offer]) -> void:
	_offers = offers
	_show = offers.any(is_best)
	_stopped = -1.0
	_passed = 0
	open()
	for old in _cards:
		old.queue_free()
	_cards.clear()
	var stops := _stops()
	var wide := GainCard.SIZE.x
	var left := -(wide * offers.size() + GAP * (offers.size() - 1)) * 0.5
	for i in offers.size():
		var card := GainCard.new(i, offers[i], stops[i])
		Look.place(_tray, card, Vector2(0.5, 0.5), Rect2(Vector2(left + i * (wide + GAP), TOP), GainCard.SIZE))
		card.pressed.connect(pick.bind(i))
		_cards.append(card)
	_reroll.text = "R  REROLL\n%d LEFT" % levels.rerolls
	_reroll.visible = levels.rerolls > 0 and offers[0].id != ""
	_reroll.modulate.a = 0.0 if _show else 1.0
	_above = "PICK YOUR GAINS" if levels.level == 1 else "LEVEL %d: PICK YOUR GAINS" % (levels.level - levels.waiting + 1)
	_machine.deal(_above, SKIP_HINT if _show else _how_to_pick())


func is_spinning() -> bool:
	return visible and _stopped < 0.0


func can_pick() -> bool:
	return visible and _stopped >= 0.0 and age >= (_stopped if _show else 0.0) + WAIT


func pick(index: int) -> void:
	if can_pick() and index < _offers.size():
		picked.emit(_offers[index])


## Stops the cards where they would have stopped anyway.
func skip() -> void:
	if is_spinning():
		for card in _cards:
			card.land()
		_stop()


func _process(delta: float) -> void:
	super(delta)
	if is_spinning():
		_turn()


## Left to right, but the best ones wait until the others are done.
func _stops() -> Array[float]:
	var stops: Array[float] = []
	if not _show:
		return QUICK
	stops.resize(_offers.size())
	var at := FIRST_STOP - NEXT_STOP
	for best: bool in [false, true]:
		for i in _offers.size():
			if is_best(_offers[i]) == best:
				at += BEST_STOP if best else NEXT_STOP
				stops[i] = at
	return stops


func _turn() -> void:
	var since := age - (START if _show else 0.0)
	if since < 0.0:
		return
	var passed := 0
	var turning := 0
	for card in _cards:
		var was := card.landed
		card.roll(since)
		passed += card.passed
		turning += int(not card.landed)
		# On an ordinary level-up one sound for all of them is enough.
		if card.landed and not was and (_show or turning == 0 and card == _cards[-1]):
			Sfx.play("reel_stop")
	if passed != _passed:
		_passed = passed
		if _show:
			Sfx.play("reel_tick")
	if turning == 0:
		_stop()


func _stop() -> void:
	_stopped = age
	_reroll.modulate.a = 1.0
	for card in _cards:
		card.allow(true)
	if not _show:
		return
	_machine.tell("JACKPOT!", _above, _how_to_pick())
	Sfx.play("jackpot")
	var places: Array[Vector2] = []
	for card in _cards:
		if is_best(card.offer):
			_tray.move_child(card, -1)
			places.append(Vector2(card.offset_left, card.offset_top) + GainCard.SIZE * 0.5)
	_machine.cheer(places)


func _how_to_pick() -> Array[String]:
	var words: Array[String] = ["CLICK A CARD OR"]
	for i in _offers.size():
		words.append("[%d]" % (i + 1))
	return words


## No card starts focused, so mashing dodge (Space or A) cannot pick one.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if is_spinning():
		if _show and age >= SKIP_WAIT and _wants_skip(event):
			root.get_viewport().set_input_as_handled()
			skip()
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


static func _wants_skip(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo():
		return false
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
	return event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A


func _ask_reroll() -> void:
	if _reroll.visible and can_pick():
		reroll_asked.emit()
