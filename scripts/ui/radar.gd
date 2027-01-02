class_name Radar
extends Control
## Neighbourhood watch: a round map of who is near. The top of it is the top of the screen.
## It shows every zombie as a dot, so the player sees where the crowd is thin.

const REACH := 34.0  # Metres from the middle to the rim
const RADIUS := 92.0
const EVERY := 0.1

var _game: Main
var _wait := 0.0
var _near := 0
var _dot := _disc()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func refresh(game: Main, delta: float) -> void:
	visible = Settings.radar
	_game = game
	_wait -= delta
	if visible and _wait <= 0.0:
		_wait = EVERY
		queue_redraw()


func _draw() -> void:
	if _game == null or _game.mission == null:
		return
	var middle := Vector2(size.x - RADIUS - 8, RADIUS + 8)
	var me := _game.player.flat()
	var grow := RADIUS / REACH
	draw_circle(middle, RADIUS + 7, Look.INK, true, -1, true)
	draw_circle(middle, RADIUS, Color("2c3524"), true, -1, true)
	draw_arc(middle, RADIUS * 0.5, 0, TAU, 40, Color(Look.PAPER, 0.14), 2.0, true)
	# What the camera shows.
	draw_rect(Rect2(middle - Vector2(14.5, 8.5) * grow, Vector2(29, 17) * grow), Color(Look.PAPER, 0.14), false, 2.0)
	_near = 0
	for i in _game.swarm.count:
		var offset := _game.swarm.position_of(i) - me
		if offset.length_squared() < REACH * REACH:
			_near += 1
			_spot(middle + offset * grow, 3.2, Look.RED)
	for citizen in _game.citizens.slots:
		if citizen and citizen.mood == Citizens.Mood.FREE:
			_rim(middle, (citizen.at - me) * grow, 6.0, CitizenMarkers.GREEN)
	for foe in _game.swarm.foes:
		if foe.title() != "" or foe is Boss:
			if not foe is Board.Seat:
				_rim(middle, (foe.at - me) * grow, 7.0, Color.WHITE)
	if _game.mission.row.has("map") and not _game.mission.fighting and not _game.mission.done:
		_rim(middle, (_game.stage.pointed_at() - me) * grow, 7.0, Look.TAPE)
	# The hero, pointing where they aim.
	var aim := _game.player.aim
	var side := aim.orthogonal()
	Look.shape(self, PackedVector2Array([middle + aim * 11, middle - aim * 6 + side * 7, middle - aim * 6 - side * 7]), Look.PAPER)
	var text := "%d NEAR" % _near
	draw_style_box(Look.slab(Look.INK, 0.2), Rect2(middle.x - 60, middle.y + RADIUS - 12, 120, 32))
	Look.write(self, text, Vector2(middle.x - 60, middle.y + RADIUS - 13), 27, Look.PAPER, Look.SLANT, 120, HORIZONTAL_ALIGNMENT_CENTER)


## Something important that is too far away sits on the rim.
func _rim(middle: Vector2, offset: Vector2, half: float, colour: Color) -> void:
	_spot(middle + offset.limit_length(RADIUS - 4), half + 2.5, Look.INK)
	_spot(middle + offset.limit_length(RADIUS - 4), half, colour)


## One picture for every dot, so that all of them go out in one draw call.
func _spot(at: Vector2, half: float, colour: Color) -> void:
	draw_texture_rect(_dot, Rect2(at - Vector2(half, half), Vector2(half, half) * 2), false, colour)


static func _disc() -> Texture2D:
	var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			image.set_pixel(x, y, Color(1, 1, 1, clampf(8.0 - Vector2(x - 7.5, y - 7.5).length(), 0.0, 1.0)))
	return ImageTexture.create_from_image(image)
