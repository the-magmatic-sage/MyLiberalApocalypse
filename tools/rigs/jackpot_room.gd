extends Node
## Saves pictures of the slot machine to /tmp/jackpot_*.png. Run it with xvfb-run and --fixed-fps 60.

const TIMES := [0.2, 0.7, 1.9, 3.4, 4.2]


func _ready() -> void:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	game.start("chad")
	game.player.invincible = true
	# Nothing is drawn while the fight warms up. This needs --fixed-fps.
	RenderingServer.render_loop_enabled = false
	for i in 240:
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true
	game._enter(Main.State.CHOICE)
	game.levels.waiting = 1
	var offers := game.levels.offers()
	for i in 3:
		offers[i].rarity = ["mid", "goated", "solid"][i]
		offers[i].amount = float(Db.table("boosts")["boosts"][offers[i].id]["per_level"]) * [1.0, 2.0, 1.5][i]
	game._choice.offer(game.levels, offers)
	var film := "film" in OS.get_cmdline_user_args()
	var clock := 0.0
	for i in TIMES.size():
		while clock < TIMES[i]:
			RenderingServer.render_loop_enabled = film or TIMES[i] - clock < 0.08
			await get_tree().process_frame
			clock += get_process_delta_time()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/jackpot_%d.png" % i)
	# An ordinary level-up with the mouse over a card.
	for i in 3:
		offers[i].rarity = ["mid", "solid", "mid"][i]
		offers[i].next_level = [1, 2, 4][i]
	game._choice.offer(game.levels, offers)
	RenderingServer.render_loop_enabled = film
	for i in 50:
		await get_tree().process_frame
	game._choice._cards[1].grab_focus()
	for i in 20:
		RenderingServer.render_loop_enabled = film or i > 14
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/jackpot_plain.png")
	if film:
		return get_tree().quit()
	game._choice.close()
	var board := Control.new()
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	layer.add_child(board)
	board.draw.connect(func() -> void:
		board.draw_rect(Rect2(0, 0, 1920, 1080), Look.PAPER)
		var ids: Array = Db.table("boosts")["boosts"].keys() + ["?"]
		for i in ids.size():
			GainSymbol.draw(board, ids[i], Vector2(200 + i % 6 * 300, 300 + i / 6 * 400)))
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/jackpot_symbols.png")
	get_tree().quit()
