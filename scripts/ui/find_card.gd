class_name FindCard
extends CanvasLayer
## Shows what was in a crate, points to a crate that is out of view, and names the key that opens one.

const TIME := 4.5
const SIZE := Vector2(660, 150)
## The line about what else was in the crate.
const EXTRA := 28.0
const TITLES := {"gun": "NEW GUN!", "attachment": "NEW ATTACHMENT!", "melee": "NEW SWING!", "coins": "AURA COINS!"}
const WENT := {"hands": "It is in your hands now.", "gun": "Bolted onto your %s.", "bench": "It waits for you under WEAPONS.", "purse": "Added to your total."}
const EDGE := 130.0

var _find: Finds.Find
var _went := ""
var _age := TIME
var _card := Control.new()
var _arrow := Control.new()
var _sign := Control.new()
var _sign_key := ""
var _crate := Vector2.INF


func _ready() -> void:
	var root := Look.sheet()
	add_child(root)
	Look.place(root, _card, Vector2(0.5, 1), Rect2(-SIZE.x * 0.5, -430, SIZE.x, SIZE.y))
	_arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_arrow)
	Look.place(root, _sign, Vector2.ZERO, Rect2(0, 0, 148, 52))
	_sign.draw.connect(_draw_sign)
	_card.draw.connect(_draw_card)
	_arrow.draw.connect(_draw_arrow)
	for item: Control in root.get_children():
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE


func tell(find: Finds.Find, went: String) -> void:
	_find = find
	_went = went
	_age = 0.0
	_card.queue_redraw()


func clear() -> void:
	_age = TIME


func is_up() -> bool:
	return _age < TIME


## Stands still with the game, and hides behind menus.
func follow(game: Main, chests: Chests) -> void:
	visible = game.state == Main.State.PLAY
	if not visible:
		return
	_age += get_physics_process_delta_time()
	_card.visible = is_up()
	var shown := ease(minf(1.0, _age / 0.25), 0.3) * ease(clampf((TIME - _age) / 0.3, 0.0, 1.0), 0.5)
	_card.modulate.a = shown
	_card.offset_top = -430 + 60.0 * (1.0 - shown)
	_card.offset_bottom = _card.offset_top + SIZE.y
	_hold_sign(game.player, chests)
	var waiting := chests.stage in [Chests.Step.FALLING, Chests.Step.CLOSED]
	var now := Vector2.INF
	var camera := get_viewport().get_camera_3d()
	if waiting and camera:
		var place := Vector3(chests.at.x, 0.5, chests.at.y)
		var view := _arrow.get_viewport_rect().size
		var point := camera.unproject_position(place)
		if camera.is_position_behind(place) or not Rect2(Vector2.ZERO, view).grow(-20).has_point(point):
			now = (point - view * 0.5) * (-1.0 if camera.is_position_behind(place) else 1.0)
	if now != _crate:
		_crate = now
		_arrow.queue_redraw()


## Over the crate, as long as the hero can reach it.
func _hold_sign(player: Player, chests: Chests) -> void:
	var camera := get_viewport().get_camera_3d()
	_sign.visible = camera != null and chests.in_reach()
	if not _sign.visible:
		return
	_sign.position = camera.unproject_position(Vector3(chests.at.x, Ground.height(chests.at) + 1.9, chests.at.y)) - _sign.size * 0.5
	var key := "X" if player.by_stick else "F"
	if key != _sign_key:
		_sign_key = key
		_sign.queue_redraw()


func _draw_sign() -> void:
	_sign.draw_style_box(Look.slab(Look.INK, 30, Look.TAPE, 4), Rect2(Vector2.ZERO, _sign.size))
	_sign.draw_style_box(Look.slab(Look.TAPE), Rect2(8, 8, 36, 36))
	Look.write(_sign, _sign_key, Vector2(8, 6), 32, Look.INK, Look.LOUD, 36, HORIZONTAL_ALIGNMENT_CENTER)
	Look.write(_sign, "OPEN", Vector2(50, 6), 32, Look.TAPE, Look.LOUD, 92, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_card() -> void:
	if _find == null:
		return
	var lit := Look.TAPE if _find.kind == "gun" else Look.PAPER
	var more := " and ".join(_find.more.map(func(id: String) -> String: return Finds.title(Finds.Find.new(_find.kind, id))))
	_card.draw_style_box(Look.slab(Look.INK, 34, lit, 5), Rect2(Vector2.ZERO, SIZE + Vector2(0, EXTRA if more != "" else 0.0)))
	_card.draw_style_box(Look.slab(lit, 24), Rect2(14, 12, 214, SIZE.y - 24))
	if _find.kind == "coins":
		_card.draw_circle(Vector2(121, SIZE.y * 0.5), 44, Look.INK, true, -1, true)
		Look.write(_card, "A", Vector2(71, SIZE.y * 0.5 - 40), 66, lit, Look.LOUD, 100, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		GunCard.picture(_card, _find.id, Rect2(32, 24, 178, SIZE.y - 48), Look.INK)
	var wide := SIZE.x - 268
	var title := Finds.title(_find)
	Look.write(_card, TITLES[_find.kind], Vector2(244, 12), 24, Look.TAPE, Look.SLANT)
	Look.write(_card, title, Vector2(244, 36), Look.fit(title, Look.LOUD, 42, wide), Look.PAPER, Look.LOUD)
	var about := Finds.about(_find)
	Look.write(_card, about, Vector2(244, 84), Look.fit(about, Look.PLAIN, 23, wide), Look.MUTED)
	var went: String = WENT[_went]
	if _went == "gun":
		went = went % Db.row("weapons", _find.onto)["name"]
	Look.write(_card, went, Vector2(244, 110), Look.fit(went, Look.PLAIN, 23, wide), Look.PAPER)
	if more != "":
		more = "At the bench now: %s." % more
		Look.write(_card, more, Vector2(244, 136), Look.fit(more, Look.PLAIN, 23, wide), Look.TAPE)


func _draw_arrow() -> void:
	if not _crate.is_finite():
		return
	var half := _arrow.size * 0.5 - Vector2(EDGE, EDGE)
	var along := _crate.normalized()
	var reach := minf(half.x / maxf(absf(along.x), 0.001), half.y / maxf(absf(along.y), 0.001))
	var middle := _arrow.size * 0.5 + along * reach
	var side := along.orthogonal()
	Look.shape(_arrow, PackedVector2Array([middle + along * 52, middle + along * 26 + side * 18, middle + along * 26 - side * 18]), Look.TAPE)
	_arrow.draw_style_box(Look.slab(Look.TAPE, 30, Look.INK, 4), Rect2(middle - Vector2(46, 20), Vector2(92, 40)))
	Look.write(_arrow, "CRATE", middle - Vector2(46, 17), 25, Look.INK, Look.SLANT, 92, HORIZONTAL_ALIGNMENT_CENTER)
