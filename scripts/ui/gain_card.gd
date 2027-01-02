class_name GainCard
extends Button
## One offer in the slot machine. It rolls past other Gains, lands on its own, and is then a card to pick.
## The offer was decided before. Frames come from tools/ui/slot_art.js.

const SIZE := Vector2(420, 568)
const PICTURE := Vector2(210, 214)
const STEP := 250.0
## Pictures a second as it starts to turn.
const SPEED := 22.0
const FRAMES: Dictionary[String, Texture2D] = {
	"mid": preload("res://assets/ui/slots/card_mid.webp"),
	"solid": preload("res://assets/ui/slots/card_solid.webp"),
	"goated": preload("res://assets/ui/slots/card_goated.webp"),
}

var offer: Levels.Offer
## Seconds of rolling before it stops.
var time := 1.0
var landed := false
## Goes up by one with every picture that passes.
var passed := 0

var _index := 0
var _last := 0
var _best := false
## The best one slows down for longer.
var _power := 2.0
var _since := 0.0
var _rules: Dictionary = Db.table("boosts")["rules"]
var _drum := Control.new()
var _cells: Array[Control] = []
var _glow := Control.new()
var _face := Control.new()
var _picture := Control.new()


func _init(index: int, what: Levels.Offer, seconds: float) -> void:
	_index = index
	offer = what
	time = seconds
	_best = Choice.is_best(what)
	_power = 3.2 if _best else 2.0
	_last = maxi(2, ceili(SPEED * seconds / _power))
	size = SIZE
	pivot_offset = SIZE * 0.5
	for look: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())
	_drum.clip_contents = true
	for part: Control in [_glow, _drum, _face]:
		part.size = SIZE
		part.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(part)
	_picture.position = PICTURE
	_picture.mouse_filter = MOUSE_FILTER_IGNORE
	_face.add_child(_picture)
	_face.visible = false
	_glow.modulate.a = 0.0
	_glow.draw.connect(_draw_glow)
	_drum.draw.connect(_draw_drum)
	_face.draw.connect(_draw_face)
	_picture.draw.connect(func() -> void: GainSymbol.draw(_picture, offer.id, Vector2.ZERO, 236.0))
	_fill_drum()
	allow(false)
	roll(0.0)


## Only a card that stands still can be picked.
func allow(yes: bool) -> void:
	mouse_filter = MOUSE_FILTER_STOP if yes else MOUSE_FILTER_IGNORE
	focus_mode = FOCUS_ALL if yes else FOCUS_NONE


## Shows the card as it is after this many seconds of rolling.
func roll(seconds: float) -> void:
	if landed:
		return
	var share := clampf(seconds / time, 0.0, 1.0)
	var at := _last * (1.0 - pow(1.0 - share, _power))
	passed = floori(at)
	for i in _cells.size():
		var y := PICTURE.y - STEP * 0.5 + (at - i) * STEP
		_cells[i].position.y = y
		_cells[i].visible = y > -STEP and y < SIZE.y
	if share >= 1.0:
		land()


func land() -> void:
	if landed:
		return
	landed = true
	passed = _last
	_since = 0.0
	_drum.visible = false
	_face.visible = true


func _process(delta: float) -> void:
	if not landed:
		return
	_since += delta
	var lit := is_hovered() or has_focus()
	_glow.modulate.a = move_toward(_glow.modulate.a, 1.0 if lit or _best else 0.0, delta * 8.0)
	_glow.self_modulate = Color.WHITE if lit else Color(1, 1, 1, 0.75)
	# It drops a little too far and springs back. The best one jumps.
	_face.position.y = 14.0 * exp(-_since * 9.0) * cos(_since * 26.0)
	_glow.position.y = _face.position.y
	var jump := (0.12 if _best else 0.04) * exp(-_since * 6.0) * cos(_since * 20.0)
	scale = scale.lerp(Vector2.ONE * ((1.05 if lit else 1.0) + jump), minf(1.0, delta * 18.0))
	_picture.scale = Vector2.ONE * (1.0 + 0.35 * exp(-_since * 9.0) + (0.03 * sin(_since * 4.0) if lit or _best else 0.0))
	_picture.rotation = sin(_since * 3.0) * 0.04 if lit or _best else 0.0


func _fill_drum() -> void:
	var ids: Array = Db.table("boosts")["boosts"].keys()
	var before := ""
	for i in _last + 3:
		var id := offer.id
		if i != _last:
			# Never the same picture twice in a row, or it would seem to stand still.
			id = ids.filter(func(one: String) -> bool: return one != before and (one != offer.id or i < _last - 1)).pick_random()
		before = id
		var cell := Control.new()
		cell.size = Vector2(SIZE.x, STEP)
		cell.mouse_filter = MOUSE_FILTER_IGNORE
		cell.draw.connect(func() -> void: GainSymbol.draw(cell, id, cell.size * 0.5, 210.0))
		_drum.add_child(cell)
		_cells.append(cell)
	# The drum is round: darker at the top and the bottom, over the pictures.
	var bend := Control.new()
	bend.size = SIZE
	bend.mouse_filter = MOUSE_FILTER_IGNORE
	bend.draw.connect(func() -> void:
		_fade(bend, 0.0, 170.0, Color("1a0507"), Color("1a050700"))
		_fade(bend, SIZE.y - 190.0, SIZE.y, Color("1a050700"), Color("1a0507")))
	_drum.add_child(bend)


func _draw_drum() -> void:
	_drum.draw_rect(Rect2(Vector2.ZERO, SIZE), Look.PAPER)
	for x: float in [0.0, SIZE.x - 8.0]:
		_drum.draw_rect(Rect2(x, 0, 8, SIZE.y), Choice.GOLD)


static func _fade(on: CanvasItem, from: float, to: float, above: Color, below: Color) -> void:
	on.draw_polygon(PackedVector2Array([Vector2(0, from), Vector2(SIZE.x, from), Vector2(SIZE.x, to), Vector2(0, to)]),
		PackedColorArray([above, above, below, below]))


func _draw_glow() -> void:
	var halo := StyleBoxFlat.new()
	halo.bg_color = Color("fff0b8")
	halo.set_corner_radius_all(22)
	halo.shadow_color = Color(1.0, 0.8, 0.3, 0.55)
	halo.shadow_size = 34
	_glow.draw_style_box(halo, Rect2(Vector2.ZERO, SIZE).grow(5))


func _draw_face() -> void:
	_face.draw_texture(FRAMES[offer.rarity], Vector2(-10, -10))
	var rarity: Dictionary = _rules["rarities"][offer.rarity]
	var colour := Color(rarity["colour"] as String)
	var title := "Deep Breath"
	var effect := "Heal %d" % int(_rules["fallback_heal"])
	var joke := "Nothing left to learn."
	var badge := "FREE"
	if offer.id != "":
		var row: Dictionary = Db.table("boosts")["boosts"][offer.id]
		title = row["name"]
		effect = (row["effect"] as String) % roundi(offer.amount * 100.0)
		joke = row["joke"]
		badge = "NEW" if offer.next_level == 1 else ("LEVEL %d" % offer.next_level if offer.next_level < int(_rules["max_level"]) else "TOP LEVEL")
	_line(rarity["name"], 27, 30, 190, Look.PAPER, Look.SLANT)
	_line(badge, 382, 26, 150, Look.PAPER, Look.SLANT)
	_line(title, 434, 42, 360, Color("fff3d6"), Look.SERIF, 6)
	_line(effect.to_upper(), 474, 34, 360, colour, Look.PLAIN, 5)
	_line(joke, 510, 23, 350, Color(Look.PAPER, 0.75), Look.PLAIN)
	Look.key_cap(_face, str(_index + 1), Vector2(SIZE.x * 0.5, SIZE.y - 4), 46)


## One centred line with its middle at `y`, smaller if it would not fit.
func _line(text: String, y: float, most: int, wide: float, colour: Color, font: Font, outline := 0) -> void:
	var tall := Look.fit(text, font, most, wide)
	Look.write(_face, text, Vector2((SIZE.x - wide) * 0.5, y - font.get_height(tall) * 0.5), tall, colour, font, wide, HORIZONTAL_ALIGNMENT_CENTER, outline)
