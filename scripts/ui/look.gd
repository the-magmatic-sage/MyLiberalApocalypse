class_name Look
## The one place for the game's look: fonts, colours, panels and small drawing helpers.
## The idea is a hardware-store clearance flyer: ink, cream paper, price stickers and hazard tape.
## Shapes are die-cut stickers: round corners, pill buttons, scalloped paper. Nothing leans and nothing has a sharp corner.

const INK := Color("17130f")
const PAPER := Color("f6ecd2")
const PAPER_DARK := Color("d8c8a2")
const MUTED := Color("b3a78f")
const RED := Color("e0301e")
const TAPE := Color("ffc81f")
const LIFE := Color("b6e03a")
const CELL := Color("ff73b8")

const LOUD: Font = preload("res://assets/fonts/passion_one_black.woff2")
const PLAIN: Font = preload("res://assets/fonts/barlow_condensed_bold.woff2")
const SLANT: Font = preload("res://assets/fonts/barlow_condensed_slant.woff2")
## For the slot machine only.
const SERIF: Font = preload("res://assets/fonts/vollkorn_extrabold.woff2")

static var _slabs: Dictionary[String, StyleBoxFlat] = {}


static func label(size: int, colour := PAPER, font := PLAIN, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var item := Label.new()
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", colour)
	item.horizontal_alignment = align
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item


static func place(root: Control, item: Control, anchor: Vector2, rect: Rect2) -> void:
	root.add_child(item)
	item.anchor_left = anchor.x
	item.anchor_right = anchor.x
	item.anchor_top = anchor.y
	item.anchor_bottom = anchor.y
	item.offset_left = rect.position.x
	item.offset_top = rect.position.y
	item.offset_right = rect.end.x
	item.offset_bottom = rect.end.y


## A block with round corners. Low ones become pills by themselves. Shared, so never change the result.
static func slab(colour: Color, curve := 16, edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var key := "%s %d %s %d" % [colour.to_html(), curve, edge.to_html(), width]
	if not _slabs.has(key):
		_slabs[key] = block(colour, curve, edge, width)
	return _slabs[key]


## The same as `slab`, but a new one each time, for buttons that change their own colours.
static func block(colour: Color, curve := 16, edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(curve)
	return box


## A die-cut sticker for a headline: a cream edge and a soft shadow.
static func sticker(colour: Color, curve := 30) -> StyleBoxFlat:
	var box := block(colour, curve, PAPER, 7)
	box.shadow_color = Color(INK, 0.4)
	box.shadow_size = 10
	box.shadow_offset = Vector2(0, 8)
	box.content_margin_left = 40
	box.content_margin_right = 40
	return box


## A card that lies under other controls. It never blocks the mouse.
static func panel(colour: Color, curve := 34) -> Panel:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", slab(colour, curve))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


## The top strip of a card, round only where the card is round.
static func cap(on: CanvasItem, box: Rect2, colour: Color, curve := 22) -> void:
	var key := "cap %s %d" % [colour.to_html(), curve]
	if not _slabs.has(key):
		var strip := block(colour, 0)
		strip.corner_radius_top_left = curve
		strip.corner_radius_top_right = curve
		_slabs[key] = strip
	on.draw_style_box(_slabs[key], box)


## A bar that fills up: one dark pill with a bright one in it.
static func gauge(on: CanvasItem, box: Rect2, share: float, colour: Color, track := Color(1, 1, 1, 0.14)) -> void:
	on.draw_style_box(slab(track, 30), box)
	if share > 0.0:
		on.draw_style_box(slab(colour, 30), Rect2(box.position, Vector2(maxf(minf(box.size.y, box.size.x), box.size.x * minf(share, 1.0)), box.size.y)))


## Writes one line with its top left corner at `at`. Returns the width of the text.
static func write(on: CanvasItem, text: String, at: Vector2, size: int, colour := PAPER, font := PLAIN,
		width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, outline := 0) -> float:
	var base := at + Vector2(0, font.get_ascent(size))
	if outline > 0:
		on.draw_string_outline(font, base, text, align, width, size, outline, INK)
	on.draw_string(font, base, text, align, width, size, colour)
	return font.get_string_size(text, align, -1, size).x


## The biggest size up to `most` at which the text fits the width.
static func fit(text: String, font: Font, most: int, width: float) -> int:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, most).x
	return most if wide <= width else maxi(8, floori(most * width / wide))


## The key to press, on a small yellow sticker with its middle at `middle`.
static func key_cap(on: CanvasItem, text: String, middle: Vector2, tall := 34.0) -> void:
	var size := roundi(tall * 0.86)
	var wide := maxf(tall, LOUD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + tall * 0.5)
	var box := Rect2(middle - Vector2(wide, tall) * 0.5, Vector2(wide, tall))
	on.draw_style_box(slab(TAPE, 11, INK, 3), box)
	write(on, text, box.position + Vector2(0, (tall - LOUD.get_height(size)) * 0.5), size, INK, LOUD, wide, HORIZONTAL_ALIGNMENT_CENTER)


static var _faces: Dictionary[String, Texture2D] = {}


## A hero's photo in a round frame, on their own colour.
static func face(on: CanvasItem, hero: String, colour: Color, middle: Vector2, radius: float, edge := PAPER, width := 5.0) -> void:
	if not _faces.has(hero):
		_faces[hero] = load("res://assets/ui/heroes/%s.png" % hero)
	if width > 0.0:
		on.draw_circle(middle, radius + width, edge, true, -1, true)
	on.draw_circle(middle, radius, colour, true, -1, true)
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	for i in 40:
		var way := Vector2.from_angle(TAU * i / 40.0)
		points.append(middle + way * radius)
		# The head and shoulders sit in the upper part of the picture.
		places.append((Vector2(128, 104) + way * 98.0) / 256.0)
	on.draw_colored_polygon(points, Color.WHITE, places, _faces[hero])


static func shape(on: CanvasItem, points: PackedVector2Array, colour: Color) -> void:
	on.draw_colored_polygon(points, colour)
	var edge := points.duplicate()
	edge.append(points[0])
	on.draw_polyline(edge, colour, 1.5, true)


## A price sticker: a seal with a wavy edge.
static func burst(on: CanvasItem, middle: Vector2, radius: float, colour: Color, waves := 12) -> void:
	var points := PackedVector2Array()
	for i in waves * 6:
		var turn := TAU * i / (waves * 6.0)
		points.append(middle + Vector2.from_angle(turn) * radius * (0.94 + 0.06 * cos(turn * waves)))
	shape(on, points, colour)


## A sheet of paper with round corners at the top and a scalloped lower edge.
static func paper(on: CanvasItem, rect: Rect2, colour := PAPER, curve := 22.0) -> void:
	var points := PackedVector2Array()
	for corner: Array in [[rect.position + Vector2(curve, curve), PI], [Vector2(rect.end.x - curve, rect.position.y + curve), PI * 1.5]]:
		for i in 9:
			points.append((corner[0] as Vector2) + Vector2.from_angle(float(corner[1]) + PI * 0.5 * i / 8.0) * curve)
	var lobes := maxi(3, roundi(rect.size.x / 34.0))
	var half := rect.size.x / lobes * 0.5
	for lobe in lobes:
		var middle := Vector2(rect.end.x - half * (lobe * 2 + 1), rect.end.y - half * 0.7)
		for i in 8:
			var way := Vector2.from_angle(PI * i / 8.0)
			points.append(middle + Vector2(way.x * half, way.y * half * 0.7))
	points.append(Vector2(rect.position.x, rect.end.y - half * 0.7))
	shape(on, points, colour)


## Cooling down: the dark part shrinks clockwise as `left` goes from 1 to 0.
static func pie(on: CanvasItem, middle: Vector2, radius: float, left: float, colour: Color) -> void:
	if left <= 0.01:
		return
	var points := PackedVector2Array([middle])
	var steps := maxi(3, ceili(32 * left))
	for i in steps + 1:
		points.append(middle + Vector2.from_angle(-PI / 2 - TAU * minf(left, 0.999) * i / steps) * radius)
	on.draw_colored_polygon(points, colour)


## A full-screen holder that never blocks the mouse.
static func sheet() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root


static func shade(colour: Color) -> ColorRect:
	var cover := ColorRect.new()
	cover.color = colour
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	return cover


## A white cross with a dark edge, so the aim shows on any ground.
static func crosshair() -> ImageTexture:
	var image := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
	for part: Array in [[3, INK], [1, TAPE]]:
		var half: int = part[0]
		for start: int in [4, 30]:
			image.fill_rect(Rect2i(start - half + 1, 24 - half, 12 + half * 2, half * 2), part[1])
			image.fill_rect(Rect2i(24 - half, start - half + 1, half * 2, 12 + half * 2), part[1])
		image.fill_rect(Rect2i(24 - half, 24 - half, half * 2, half * 2), part[1])
	return ImageTexture.create_from_image(image)
