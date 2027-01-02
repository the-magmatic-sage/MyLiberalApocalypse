class_name GroundPlan
extends RefCounted
## Roads, paving, brick paths and beds of a place, painted as plain rectangles and circles. The picture is
## blurred once, so that every corner becomes a curve, and shaders/ground.gdshader lays kerbs and edging
## stones along its outlines. Paint first: after outlines() nothing changes any more.

## Each layer lies on top of those after it.
enum Layer { ROAD, SLABS, BRICKS, SOIL }

const DETAIL := Terrain.DETAIL

var _reach := 0.0
var _wide := 0
## One grey picture per layer.
var _layers: Array[Image] = []
## The colour of the lawn, with the shade of the slabs in its alpha.
var _tint: Image
var _soft: Image


func _init(reach: float) -> void:
	_reach = reach
	_wide = int(reach * 2.0) * DETAIL
	for layer in Layer.size():
		_layers.append(Image.create_empty(_wide, _wide, false, Image.FORMAT_L8))
	_tint = Image.create_empty(_wide, _wide, false, Image.FORMAT_RGBA8)


func fill(lawn: Color) -> void:
	_tint.fill(Color(lawn, 1.0))


func pave(area: Rect2, layer: Layer) -> void:
	# A road has paving under it, and paving has bricks: then no lawn shows where a curve cuts a corner.
	for under in range(layer, Layer.SOIL if layer != Layer.SOIL else Layer.size()):
		_layers[under].fill_rect(_pixels(area), Color.WHITE)


func pave_round(at: Vector2, radius: float, layer: Layer) -> void:
	for i in int(radius * 2.0 * DETAIL):
		var y := (i + 0.5) / DETAIL - radius
		var wide := sqrt(radius * radius - y * y)
		pave(Rect2(at.x - wide, at.y + y - 0.5 / DETAIL, wide * 2.0, 0.9 / DETAIL), layer)


## Greener grass here. The colours run into each other over a metre or two.
func tint_lawn(area: Rect2, colour: Color) -> void:
	_tint.fill_rect(_pixels(area), Color(colour, 1.0))


## Older, darker slabs: a drive, or a yard.
func shade_slabs(area: Rect2, shade: float) -> void:
	var box := _pixels(area)
	var lawn := _tint.get_pixelv(box.get_center())
	_tint.fill_rect(box, Color(lawn, shade))


## Whether this spot lies inside the curved outline of a layer. For tests.
func paved(at: Vector2, layer: Layer) -> bool:
	return outlines().get_pixelv(Vector2i(((at + Vector2.ONE * _reach) * DETAIL).floor()))[layer] > 0.5


## The layers in one picture, blurred over about a metre. The outline is where it crosses one half.
func outlines() -> Image:
	if _soft != null:
		return _soft
	var wide := _wide / DETAIL
	var layers: Array[PackedByteArray] = []
	for image in _layers:
		# Half the size twice: each point is now the average of one square metre.
		image.shrink_x2()
		image.shrink_x2()
		layers.append(image.get_data())
	var points := PackedByteArray()
	points.resize(wide * wide * 4)
	for y in wide:
		var here := y * wide
		var above := maxi(y - 1, 0) * wide
		var below := mini(y + 1, wide - 1) * wide
		for x in wide:
			var left := maxi(x - 1, 0)
			var right := mini(x + 1, wide - 1)
			for layer in layers.size():
				var from := layers[layer]
				points[(here + x) * 4 + layer] = (from[above + left] + from[above + right] + from[below + left] + from[below + right]
					+ 2 * (from[above + x] + from[below + x] + from[here + left] + from[here + right]) + 4 * from[here + x] + 8) >> 4
	_soft = Image.create_from_data(wide, wide, false, Image.FORMAT_RGBA8, points)
	_soft.resize(_wide, _wide, Image.INTERPOLATE_CUBIC)
	return _soft


func colours() -> Image:
	_tint.shrink_x2()
	_tint.shrink_x2()
	return _tint


func _pixels(area: Rect2) -> Rect2i:
	var from := Vector2i(((area.position + Vector2.ONE * _reach) * DETAIL).floor())
	var to := Vector2i(((area.end + Vector2.ONE * _reach) * DETAIL).ceil())
	return Rect2i(from, to - from).intersection(Rect2i(0, 0, _wide, _wide))
