extends Node
## Saves every small picture that is drawn in code to /tmp/icons/now, 256 pixels wide. Run it with xvfb-run.


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(256, 256)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var jobs: Dictionary[String, Callable] = {}
	for id: String in Db.table("boosts")["boosts"]:
		jobs["gain_" + id] = func(on: Control) -> void: GainSymbol.draw(on, id, Vector2(128, 128))
	for hero: String in Db.table("characters"):
		for row: Dictionary in Db.row("characters", hero)["skills"]:
			var colour := Color(Db.row("characters", hero)["colour"] as String)
			jobs["skill_" + Icons.id_of(row["name"])] = func(on: Control) -> void:
				on.draw_circle(Vector2(128, 128), 122, Look.INK, true, -1, true)
				on.draw_circle(Vector2(128, 128), 114, colour, true, -1, true)
				SkillIcon.draw(on, row, Vector2(128, 128), 66, Look.INK)
	jobs["hud_aura_coin"] = func(on: Control) -> void: AuraCoins.draw_coin(on, Vector2(128, 128), 100)
	for name: String in jobs:
		var on := Control.new()
		on.size = Vector2(256, 256)
		on.draw.connect(jobs[name].bind(on))
		view.add_child(on)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("/tmp/icons/now/%s.png" % name)
		on.free()
	get_tree().quit()
