class_name Reel
extends Control
## One reel of the jackpot. It rolls past other Gains and stops on its offer, which was decided before.

const SIZE := Vector2(430, 560)
const WINDOW := 404.0
const STEP := 250.0
## Pictures a second as it starts to turn.
const SPEED := 22.0

var offer: Levels.Offer
## Seconds of rolling before it stops.
var time := 1.0
var landed := false
## Goes up by one with every picture that passes.
var passed := 0

var _best := false
var _last := 0
var _power := 2.0
var _since := 0.0
## Seconds since the whole machine stopped, or -1.
var _shown := -1.0
var _window := Control.new()
var _cells: Array[Control] = []
var _plate := Control.new()
var _rarity: Dictionary


func _init(what: Levels.Offer, seconds: float, others: Array) -> void:
	offer = what
	time = seconds
	_best = Jackpot.is_best(what)
	_rarity = Db.table("boosts")["rules"]["rarities"][what.rarity]
	# The best one slows down for longer.
	_power = 3.2 if _best else 2.0
	_last = ceili(SPEED * seconds / _power)
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_filter = MOUSE_FILTER_IGNORE
	_window.size = Vector2(SIZE.x, WINDOW)
	_window.clip_contents = true
	_plate.position = Vector2(0, WINDOW)
	_plate.size = Vector2(SIZE.x, SIZE.y - WINDOW)
	_plate.draw.connect(_draw_plate)
	for child: Control in [_window, _plate]:
		child.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(child)
	var before := ""
	for i in _last + 2:
		var id := what.id
		if i != _last:
			# Never the same picture twice in a row, or it would seem to stand still.
			id = others.filter(func(one: String) -> bool: return one != before and (one != what.id or i < _last - 1)).pick_random()
		before = id
		var cell := Control.new()
		cell.size = Vector2(SIZE.x, STEP)
		cell.pivot_offset = cell.size * 0.5
		cell.mouse_filter = MOUSE_FILTER_IGNORE
		cell.draw.connect(_draw_cell.bind(cell, id))
		_window.add_child(cell)
		_cells.append(cell)
	roll(0.0)


## Shows the reel as it is after this many seconds of rolling.
func roll(seconds: float) -> void:
	if landed:
		return
	var share := clampf(seconds / time, 0.0, 1.0)
	var at := _last * (1.0 - pow(1.0 - share, _power))
	passed = floori(at)
	_place(at)
	if share >= 1.0:
		land()


func land() -> void:
	if landed:
		return
	landed = true
	passed = _last
	_since = 0.0
	_place(_last)
	queue_redraw()
	_plate.queue_redraw()
	for cell in _cells:
		cell.modulate.a = 1.0 if cell == _cells[_last] else 0.0


## All reels have stopped: the best ones step forward, the others step back.
func show_off(best: bool) -> void:
	_shown = 0.0 if best else -1.0
	if not best:
		modulate = Color(0.55, 0.55, 0.55)
	queue_redraw()


func _process(delta: float) -> void:
	if not landed:
		return
	if _shown >= 0.0:
		_shown += delta
		scale = Vector2.ONE * (1.1 + 0.1 * exp(-_shown * 6.0) * sin(_shown * 20.0))
	_since += delta
	# It drops a little too far and springs back.
	_window.position.y = 16.0 * exp(-_since * 9.0) * cos(_since * 26.0)
	_cells[_last].scale = Vector2.ONE * (1.0 + (0.28 if _best else 0.12) * (1.0 - exp(-_since * 10.0)))
	if _best:
		_cells[_last].rotation = sin(_since * 4.0) * 0.05


func _place(at: float) -> void:
	for i in _cells.size():
		var y := (WINDOW - STEP) * 0.5 + (at - i) * STEP
		_cells[i].position.y = y
		_cells[i].visible = y > -STEP and y < WINDOW


func _draw() -> void:
	if _shown >= 0.0:
		draw_rect(Rect2(Vector2.ZERO, SIZE).grow(22), Look.INK)
		draw_rect(Rect2(Vector2.ZERO, SIZE).grow(14), Look.PAPER)
	draw_rect(Rect2(Vector2.ZERO, SIZE), Look.INK)
	var wall := Rect2(8, 8, SIZE.x - 16, WINDOW - 16)
	draw_rect(wall, Color(_rarity["colour"] as String) if landed else Look.PAPER)
	for i in 6:
		var dark := Color(Look.INK, 0.16 - i * 0.025)
		draw_rect(Rect2(8, 8 + i * 9, wall.size.x, 9), dark)
		draw_rect(Rect2(8, WINDOW - 17 - i * 9, wall.size.x, 9), dark)


func _draw_cell(cell: Control, id: String) -> void:
	GainSymbol.draw(cell, id, cell.size * 0.5)


func _draw_plate() -> void:
	_plate.draw_rect(Rect2(8, 4, SIZE.x - 16, _plate.size.y - 12), Look.PAPER if landed else Color("2b241c"))
	if not landed:
		return
	var row: Dictionary = Db.table("boosts")["boosts"][offer.id]
	var wide := SIZE.x - 48
	var title: String = row["name"]
	var effect := ((row["effect"] as String) % roundi(offer.amount * 100.0)).to_upper()
	if _best:
		_plate.draw_style_box(Look.slab(Look.RED, 0.15), Rect2(SIZE.x * 0.5 - 110, -26, 220, 60))
		Look.write(_plate, _rarity["name"], Vector2(24, -24), 50, Color.WHITE, Look.LOUD, wide, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		Look.write(_plate, _rarity["name"], Vector2(24, 8), 28, Color("5b4f3b"), Look.SLANT, wide, HORIZONTAL_ALIGNMENT_CENTER)
	Look.write(_plate, title, Vector2(24, 36), Look.fit(title, Look.LOUD, 48, wide), Look.INK, Look.LOUD, wide, HORIZONTAL_ALIGNMENT_CENTER)
	Look.write(_plate, effect, Vector2(24, 92), Look.fit(effect, Look.SLANT, 38, wide), Look.INK, Look.SLANT, wide, HORIZONTAL_ALIGNMENT_CENTER)
