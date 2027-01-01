class_name GainTag
extends Button
## One offer at a level-up, drawn as a price tag.

const SIZE := Vector2(430, 560)
const CUT := 62.0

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
	var hole := Vector2(SIZE.x * 0.5, 36)
	draw_circle(hole, 15, Look.INK, true, -1, true)
	draw_arc(hole, 19, 0, TAU, 32, Look.PAPER_DARK, 7.0, true)
	var wide := SIZE.x - 56.0
	var title := "Deep Breath"
	var effect := "Heal %d" % int(_rules["fallback_heal"])
	var joke := "Nothing left to learn."
	if _offer.id != "":
		var row: Dictionary = Db.table("boosts")["boosts"][_offer.id]
		title = row["name"]
		effect = (row["effect"] as String) % roundi(_offer.amount * 100.0)
		joke = row["joke"]
		Look.write(self, rarity["name"], Vector2(28, 66), 32, Look.INK, Look.SLANT, wide, HORIZONTAL_ALIGNMENT_CENTER)
	Look.write(self, title, Vector2(28, 104), Look.fit(title, Look.LOUD, 52, wide), Look.INK, Look.LOUD, wide, HORIZONTAL_ALIGNMENT_CENTER)
	# The effect is the price: the biggest thing on the tag.
	draw_rect(Rect2(0, 178, SIZE.x, 138), Look.INK)
	draw_rect(Rect2(0, 186, SIZE.x, 122), colour)
	var cut := effect.find(" ")
	Look.write(self, effect.left(cut), Vector2(28, 178), 84, Look.INK, Look.LOUD, wide, HORIZONTAL_ALIGNMENT_CENTER)
	Look.write(self, effect.substr(cut + 1).to_upper(), Vector2(28, 260), 36, Look.INK, Look.SLANT, wide, HORIZONTAL_ALIGNMENT_CENTER)
	draw_multiline_string(Look.PLAIN, Vector2(28, 362), joke, HORIZONTAL_ALIGNMENT_CENTER, wide, 30, 2, Color("5b4f3b"))
	_draw_level(wide)


func _draw_level(wide: float) -> void:
	if _offer.id != "":
		var most := int(_rules["max_level"])
		for i in most:
			var on := i < _offer.next_level
			draw_style_box(Look.slab(Look.RED if i == _offer.next_level - 1 else (Look.INK if on else Look.PAPER_DARK), 0.2),
				Rect2(SIZE.x * 0.5 - most * 23 + i * 46, 424, 38, 20))
		Look.write(self, "NEW" if _offer.next_level == 1 else "LEVEL %d OF %d" % [_offer.next_level, most],
			Vector2(28, 446), 28, Look.RED, Look.SLANT, wide, HORIZONTAL_ALIGNMENT_CENTER)
	draw_style_box(Look.slab(Look.INK, 0.15), Rect2(SIZE.x * 0.5 - 36, 490, 72, 54))
	Look.write(self, str(_index + 1), Vector2(SIZE.x * 0.5 - 36, 489), 48, Look.PAPER, Look.LOUD, 72, HORIZONTAL_ALIGNMENT_CENTER)


func _outline(grow: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(CUT - grow * 0.4, -grow), Vector2(SIZE.x - CUT + grow * 0.4, -grow), Vector2(SIZE.x + grow, CUT - grow * 0.4),
		SIZE + Vector2.ONE * grow, Vector2(-grow, SIZE.y + grow), Vector2(-grow, CUT - grow * 0.4)])
