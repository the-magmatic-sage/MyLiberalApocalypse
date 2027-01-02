class_name Jackpot
extends GameScreen
## The slot machine: plays before the level-up cards when one of them is of the best rarity.
## It only shows offers that are already decided. Nothing is staked, and skipping changes nothing.

## The show is over, or was skipped. The cards come next.
signal done

const BEST := "goated"
const GAP := Choice.GAP
## Seconds until the lever is down and the reels start.
const START := 0.35
const FIRST_STOP := 0.9
const NEXT_STOP := 0.45
## The best offers stop last, and take longer.
const BEST_STOP := 1.5
const CHEER := 1.9
## A click meant for the fight does not skip.
const WAIT := 0.6
const FADE := 0.15
const SCRAPS := 70
const BULB_TIME := 0.4

var _offers: Array[Levels.Offer] = []
var _reels: Array[Reel] = []
## When the last reel stopped, or -1.
var _won := -1.0
var _leaving := -1.0
var _passed := 0
var _bulb_step := -1
var _half := 700.0
var _rays := Control.new()
var _machine := Control.new()
var _body := Control.new()
var _bulbs := Control.new()
var _lever := Control.new()
var _paper := Control.new()
var _sign := Look.label(84, Color.WHITE, Look.LOUD, HORIZONTAL_ALIGNMENT_CENTER)
var _hint := Look.label(34, Look.PAPER, Look.SLANT, HORIZONTAL_ALIGNMENT_CENTER)
## Falling scraps of paper: place, speed, turn and colour.
var _scraps: Array[Array] = []


static func is_best(offer: Levels.Offer) -> bool:
	return offer.id != "" and offer.rarity == BEST


func _build() -> void:
	var shade := Look.shade(Color(Look.INK, 0.8))
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	Look.place(root, _rays, Vector2(0.5, 0.5), Rect2())
	Look.place(root, _machine, Vector2(0.5, 0.5), Rect2())
	for part: Control in [_body, _bulbs, _lever]:
		_machine.add_child(part)
	var band := StyleBoxFlat.new()
	band.bg_color = Look.RED
	band.set_corner_radius_all(44)
	band.border_color = Look.INK
	band.set_border_width_all(8)
	_sign.add_theme_stylebox_override("normal", band)
	_sign.position = Vector2(-430, -414)
	_sign.size = Vector2(860, 104)
	_sign.pivot_offset = _sign.size * 0.5
	_machine.add_child(_sign)
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_paper)
	Look.place(root, _hint, Vector2(0.5, 0.5), Rect2(-500, 388, 1000, 50))
	for part: Control in [_rays, _machine, _body, _bulbs, _lever, _paper]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.draw.connect(_draw_rays)
	_body.draw.connect(_draw_body)
	_bulbs.draw.connect(_draw_bulbs)
	_lever.draw.connect(_draw_lever)
	_paper.draw.connect(_draw_paper)


func spin(offers: Array[Levels.Offer]) -> void:
	_offers = offers
	_won = -1.0
	_leaving = -1.0
	_passed = 0
	_bulb_step = -1
	for old in _reels:
		old.queue_free()
	_reels.clear()
	_scraps.clear()
	_paper.queue_redraw()
	_rays.visible = false
	_sign.text = "THE INVISIBLE HAND"
	_hint.text = "CLICK OR SPACE   SKIP"
	_half = (Reel.SIZE.x * offers.size() + GAP * (offers.size() - 1)) * 0.5
	var ids: Array = Db.table("boosts")["boosts"].keys()
	var stops := _stops()
	for i in offers.size():
		var reel := Reel.new(offers[i], stops[i], ids)
		reel.position = Vector2(-_half + i * (Reel.SIZE.x + GAP), -250)
		_machine.add_child(reel)
		_reels.append(reel)
	_machine.move_child(_sign, -1)
	_body.queue_redraw()
	_lever.position = Vector2(_half + 44, 40)
	open()


## Left to right, but the best ones wait until the others are done.
func _stops() -> Array[float]:
	var stops: Array[float] = []
	stops.resize(_offers.size())
	var at := FIRST_STOP - NEXT_STOP
	for best: bool in [false, true]:
		for i in _offers.size():
			if is_best(_offers[i]) == best:
				at += BEST_STOP if best else NEXT_STOP
				stops[i] = at
	return stops


func is_spinning() -> bool:
	return visible and _won < 0.0


## The first press stops the reels, the next one goes on to the cards.
func skip() -> void:
	if not visible or _leaving >= 0.0:
		return
	if is_spinning():
		for reel in _reels:
			reel.land()
		_win()
	else:
		_leaving = 0.0
		done.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _leaving >= 0.0 or not event.is_pressed() or event.is_echo():
		return
	var wanted := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	wanted = wanted or event is InputEventKey and (event as InputEventKey).physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
	wanted = wanted or event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A
	if wanted:
		root.get_viewport().set_input_as_handled()
		if age >= WAIT and (_won < 0.0 or age - _won >= INPUT_DELAY):
			skip()


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	if _leaving >= 0.0:
		_leaving += delta
		root.modulate.a = 1.0 - _leaving / FADE
		if _leaving >= FADE:
			close()
		return
	_machine.scale = Vector2.ONE * lerpf(1.2, 1.0, ease(minf(1.0, age / 0.2), 0.3))
	_pull(age)
	_light_bulbs()
	if is_spinning():
		_turn()
	else:
		_cheer(delta)


func _pull(now: float) -> void:
	var down := ease(clampf((now - START * 0.4) / (START * 0.6), 0.0, 1.0), 2.0) * (1.0 - ease(clampf((now - START) / 0.5, 0.0, 1.0), 0.4))
	_lever.scale.y = 1.0 - 1.9 * down


func _turn() -> void:
	if age < START:
		return
	var passed := 0
	var turning := 0
	for reel in _reels:
		var was := reel.landed
		reel.roll(age - START)
		passed += reel.passed
		turning += int(not reel.landed)
		if reel.landed and not was:
			Sfx.play("reel_stop")
	if passed != _passed:
		_passed = passed
		Sfx.play("reel_tick")
	if turning == 0:
		_win()


func _win() -> void:
	_won = age
	_sign.text = "JACKPOT!"
	_hint.text = "CLICK OR SPACE   PICK ONE"
	_rays.visible = true
	Sfx.play("jackpot")
	var colours := [Look.TAPE, Look.RED, Look.PAPER, GainSymbol.BLUE]
	var best := _offers.filter(is_best).size()
	for reel in _reels:
		reel.show_off(is_best(reel.offer))
		if not is_best(reel.offer):
			continue
		_machine.move_child(reel, -1)
		_rays.offset_left = reel.position.x + Reel.SIZE.x * 0.5
		for i in SCRAPS / best:
			_scraps.append([Vector2(_rays.offset_left, -60), Vector2(randf_range(-760, 760), randf_range(-1150, -250)), randf() * TAU, colours[i % colours.size()]])


func _cheer(delta: float) -> void:
	var since := age - _won
	_rays.rotation = since * 0.25
	_rays.modulate.a = minf(1.0, since / 0.4)
	_sign.scale = Vector2.ONE * (1.0 + 0.16 * exp(-since * 5.0) * cos(since * 18.0))
	for scrap in _scraps:
		var speed: Vector2 = scrap[1]
		speed.y += 1500.0 * delta
		# Paper falls slowly.
		scrap[1] = Vector2(speed.x * (1.0 - delta), minf(speed.y, 420.0))
		scrap[0] += scrap[1] * delta
		scrap[2] += delta * 5.0
	_paper.queue_redraw()
	if since >= CHEER:
		skip()


## Every third bulb is on, and they move on slowly. Without flashes they all stay on.
func _light_bulbs() -> void:
	var step := floori(age / BULB_TIME) % 3 if Settings.flashes else 3
	if step != _bulb_step:
		_bulb_step = step
		_bulbs.queue_redraw()


func _draw_rays() -> void:
	for i in 12:
		var turn := TAU * i / 12.0
		_rays.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(turn) * 1900, Vector2.from_angle(turn + TAU / 24.0) * 1900]), Color(Look.TAPE, 0.3))


func _draw_body() -> void:
	var box := Rect2(-_half - 44, -322, _half * 2 + 88, 676)
	_body.draw_style_box(Look.slab(Look.RED, 52, Look.INK, 10), box.grow(10))
	_body.draw_style_box(Look.slab(Look.INK, 26), Rect2(-_half - 10, -260, _half * 2 + 20, 580))


func _draw_bulbs() -> void:
	var count := 0
	var across := ceili((_half * 2 + 44) / 58.0)
	for y: float in [-291, 337]:
		for i in across + 1:
			_draw_bulb(Vector2(lerpf(-_half - 22, _half + 22, float(i) / across), y), count)
			count += 1
	for x: float in [-_half - 27, _half + 27]:
		for i in range(1, 11):
			_draw_bulb(Vector2(x, lerpf(-291, 337, i / 11.0)), count)
			count += 1


func _draw_bulb(at: Vector2, number: int) -> void:
	var lit := _bulb_step == 3 or number % 3 == _bulb_step
	_bulbs.draw_circle(at, 11, Look.INK)
	_bulbs.draw_circle(at, 8, Look.PAPER if lit else Color("a8761a"))


## Pulled by nobody.
func _draw_lever() -> void:
	_lever.draw_rect(Rect2(10, -46, 34, 92), Look.INK)
	_lever.draw_line(Vector2(28, 0), Vector2(62, -190), Look.INK, 26, true)
	_lever.draw_line(Vector2(28, 0), Vector2(62, -190), GainSymbol.STEEL, 14, true)
	_lever.draw_circle(Vector2(62, -196), 37, Look.INK, true, -1, true)
	_lever.draw_circle(Vector2(62, -196), 30, Look.TAPE, true, -1, true)


func _draw_paper() -> void:
	for scrap in _scraps:
		_paper.draw_set_transform(_paper.size * 0.5 + (scrap[0] as Vector2), scrap[2], Vector2(1, 0.35 + 0.65 * absf(sin(scrap[2] * 1.7))))
		_paper.draw_rect(Rect2(-13, -8, 26, 16), scrap[3])
