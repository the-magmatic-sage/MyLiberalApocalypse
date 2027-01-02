class_name CrowdFrames
extends Resource
## Where every point of the crowd's mesh is in every frame, each place stored once. The mesh repeats
## a point wherever its paint has a seam, and more than half of the file used to be such copies.

## For each point of the mesh, its line in the pictures.
@export var line := PackedInt32Array()
## One line per place, one column per frame: a point hardly moves between frames, so this way
## round compresses to half the size of the way the shader reads it.
@export var positions: Image
@export var normals: Image

static var _ready_made: Dictionary[String, Array] = {}


## The positions and the normals as the shader wants them: one column per point, one row per frame.
static func textures(path: String) -> Array:
	if not _ready_made.has(path):
		var frames: CrowdFrames = load(path)
		_ready_made[path] = [ImageTexture.create_from_image(frames._spread(frames.positions)),
			ImageTexture.create_from_image(frames._spread(frames.normals))]
	return _ready_made[path]


## Finds the copies. Positions are kept to 2 mm and normals to 2 degrees, which also compresses better.
static func pack(full_positions: Image, full_normals: Image) -> CrowdFrames:
	full_positions.convert(Image.FORMAT_RGBH)
	_turn(full_positions)
	_turn(full_normals)
	var frames := CrowdFrames.new()
	var known := {}
	var kept := PackedInt32Array()
	for point in full_positions.get_height():
		var place := Rect2i(0, point, full_positions.get_width(), 1)
		var key := full_positions.get_region(place).get_data() + full_normals.get_region(place).get_data()
		if not known.has(key):
			known[key] = kept.size()
			kept.append(point)
		frames.line.append(known[key])
	frames.positions = _pick(full_positions, kept)
	frames.normals = _pick(full_normals, kept)
	for y in kept.size():
		for x in full_positions.get_width():
			var at := frames.positions.get_pixel(x, y)
			frames.positions.set_pixel(x, y, Color(snappedf(at.r, 1 / 512.0), snappedf(at.g, 1 / 512.0), snappedf(at.b, 1 / 512.0)))
			var way := frames.normals.get_pixel(x, y)
			frames.normals.set_pixel(x, y, Color8(way.r8 & 0xFC | 2, way.g8 & 0xFC | 2, way.b8 & 0xFC | 2))
	return frames


static func _pick(from: Image, lines: PackedInt32Array) -> Image:
	var to := Image.create_empty(from.get_width(), lines.size(), false, from.get_format())
	for y in lines.size():
		to.blit_rect(from, Rect2i(0, lines[y], from.get_width(), 1), Vector2i(0, y))
	return to


## Swaps lines and columns.
static func _turn(picture: Image) -> void:
	picture.rotate_90(CLOCKWISE)
	picture.flip_x()


func _spread(small: Image) -> Image:
	var full := _pick(small, line)
	_turn(full)
	return full
