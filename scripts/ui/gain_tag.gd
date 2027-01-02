class_name GainTag
extends Button
## One offer at a level-up, drawn as a price tag.

const SIZE := Vector2(430, 640)
const CUT := 62.0
const PICTURE := Vector2(215, 166)

var _index := 0
var _offer: Levels.Offer
var _age := 0.0
var _rules: Dictionary = Db.table("boosts")["rules"]


func _init(index: int, offer: Levels.Offer) -> void:
	_index = index
	_offer = offer
	flat = true
	pivot_offset = SIZE * 0.5
	for look: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())


func _process(delta: float) -> void:
	_age += delta
	# The tags drop in one after another, then swing a little under the mouse or focus.
	var drop := clampf((_age - _index * 0.07) / 0.18, 0.0, 1.0)
	var lit := is_hovered() or has_focus()
	var wanted := 1.06 if lit else 1.0
	scale = scale.lerp(Vector2.ONE * wanted, minf(1.0, delta * 14.0)) if drop >= 1.0 else Vector2.ONE * lerpf(1.35, 1.0, ease(drop, 0.4))
	modulate.a = drop
	rotation = lerpf(rotation, sin(_age * 5.0) * 0.012 if lit else (_index - 1) * 0.012, minf(1.0, delta * 10.0))


func _draw() -> void:
	var rarity: Dictionary = _rules["rarities"][_offer.rarity]
	var colour := Color(rarity["colour"] as String)
	var lit := is_hovered() or has_focus()
	if lit:
		Look.shape(self, _outline(12.0), Look.TAPE)
	Look.shape(self, _outline(0.0), Look.PAPER)
	var hole := Vector2(SIZE.x * 0.5, 32)
	draw_circle(hole, 15, Look.INK, true, -1, true)
	draw_arc(hole, 19, 0, TAU, 32, Look.PAPER_DARK, 7.0, true)
	var wide := SIZE.x - 56.0
	var title := "Deep Breath"
	var effect := "Heal %d" % int(_rules["fallback_heal"])
	var joke := "Nothing left to learn."
	# The picture, on a seal in the colour of its rarity.
	Look.burst(self, PICTURE, 104, Look.INK, 16)
	Look.burst(self, PICTURE, 97, colour, 16)
	draw_set_transform(PICTURE, 0.0, Vector2.ONE * 0.68)
	GainSymbol.draw(self, _offer.id, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	if _offer.id != "":
		var row: Dictionary = Db.table("boosts")["boosts"][_offer.id]
		title = row["name"]
		effect = (row["effect"] as String) % roundi(_offer.amount * 100.0)
		joke = row["joke"]
		var word: String = rarity["name"]
		var long := Look.SLANT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 44
		draw_style_box(Look.slab(Look.INK, 30), Rect2(SIZE.x * 0.5 - long * 0.5, 246, long, 38))
		Look.write(self, word, Vector2(SIZE.x * 0.5 - long * 0.5, 246), 30, colour, Look.SLANT, long, HORIZONTAL_ALIGNMENT_CENTER)
	Look.write(self, title, Vector2(28, 290), Look.fit(title, Look.LOUD, 48, wide), Look.INK, Look.LOUD, wide, HORIZONTAL_ALIGNMENT_CENTER)
	# The effect is the price: the biggest words on the tag.
	var cut := effect.find(" ")
	Look.write(self, effect.left(cut), Vector2(28, 334), 92, Look.RED, Look.LOUD, wide, HORIZONTAL_ALIGNMENT_CENTER)
	Look.write(self, effect.substr(cut + 1).to_upper(), Vector2(28, 424), 36, Look.INK, Look.SLANT, wide, HORIZONTAL_ALIGNMENT_CENTER)
	draw_multiline_string(Look.PLAIN, Vector2(28, 498), joke, HORIZONTAL_ALIGNMENT_CENTER, wide, 27, 2, Color("5b4f3b"))
	_draw_level()


func _draw_level() -> void:
	if _offer.id != "":
		var most := int(_rules["max_level"])
		for i in most:
			var at := Vector2(46 + i * 28, 590)
			draw_circle(at, 10, Look.RED if i == _offer.next_level - 1 else (Look.INK if i < _offer.next_level else Look.PAPER_DARK), true, -1, true)
		Look.write(self, "NEW" if _offer.next_level == 1 else "LEVEL %d" % _offer.next_level,
			Vector2(SIZE.x - 160, 572), 28, Look.RED, Look.SLANT, 128, HORIZONTAL_ALIGNMENT_RIGHT)
	Look.key_cap(self, str(_index + 1), Vector2(SIZE.x * 0.5, 588), 54)


## A tag with round shoulders.
func _outline(grow: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for corner: Array in [[Vector2(CUT, CUT), CUT, PI], [Vector2(SIZE.x - CUT, CUT), CUT, PI * 1.5],
			[SIZE - Vector2(34, 34), 34.0, 0.0], [Vector2(34, SIZE.y - 34), 34.0, PI * 0.5]]:
		for i in 11:
			points.append((corner[0] as Vector2) + Vector2.from_angle(float(corner[2]) + PI * 0.5 * i / 10.0) * (float(corner[1]) + grow))
	return points
