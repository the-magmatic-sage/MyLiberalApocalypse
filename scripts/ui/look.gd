class_name Look
## The one place for the game's look: fonts, colours, panels and small drawing helpers.
## The idea is a hardware-store clearance flyer: ink, cream paper, price stickers and hazard tape.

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


## A leaning block with smooth edges. Shared, so never change the result.
static func slab(colour: Color, lean := 0.0, edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var key := "%s %s %s %d" % [colour.to_html(), lean, edge.to_html(), width]
	if not _slabs.has(key):
		var box := StyleBoxFlat.new()
		box.bg_color = colour
		box.skew = Vector2(lean, 0)
		box.border_color = edge
		box.set_border_width_all(width)
		_slabs[key] = box
	return _slabs[key]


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
	on.draw_style_box(slab(TAPE, 0.12, INK, 3), box)
	write(on, text, box.position + Vector2(0, (tall - LOUD.get_height(size)) * 0.5), size, INK, LOUD, wide, HORIZONTAL_ALIGNMENT_CENTER)


static var _faces: Dictionary[String, Texture2D] = {}


## A hero's photo, cut to the head and shoulders, on their own colour.
static func face(on: CanvasItem, hero: String, colour: Color, box: Rect2, edge := PAPER, width := 5) -> void:
	if not _faces.has(hero):
		_faces[hero] = load("res://assets/ui/heroes/%s.png" % hero)
	on.draw_rect(box.grow(width + 3), INK)
	on.draw_rect(box.grow(width), edge)
	on.draw_rect(box, colour)
	# A lighter corner, as if printed with a flash.
	on.draw_colored_polygon(PackedVector2Array([box.position, box.position + Vector2(box.size.x, 0), box.position + Vector2(0, box.size.y)]), Color(1, 1, 1, 0.16))
	var tall := 196.0 * box.size.y / box.size.x
	on.draw_texture_rect_region(_faces[hero], box, Rect2(30, 6, 196, tall))


static func shape(on: CanvasItem, points: PackedVector2Array, colour: Color) -> void:
	on.draw_colored_polygon(points, colour)
	var edge := points.duplicate()
	edge.append(points[0])
	on.draw_polyline(edge, colour, 1.5, true)


## A price sticker.
static func burst(on: CanvasItem, middle: Vector2, radius: float, colour: Color, spikes := 14) -> void:
	var points := PackedVector2Array()
	for i in spikes * 2:
		points.append(middle + Vector2.from_angle(PI * i / spikes) * (radius if i % 2 == 0 else radius * 0.86))
	shape(on, points, colour)


## A sheet of paper with a torn lower edge.
static func paper(on: CanvasItem, rect: Rect2, colour := PAPER) -> void:
	var points := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y)])
	var teeth := maxi(2, roundi(rect.size.x / 18.0))
	for i in teeth + 1:
		var drop := 0.0 if i % 2 == 0 else 7.0 + 4.0 * sin(i * 2.7)
		points.append(Vector2(rect.end.x - rect.size.x * i / teeth, rect.end.y - drop))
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
