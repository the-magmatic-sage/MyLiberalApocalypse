extends Node
## Saves a picture of every part of Missions 1 and 2 to /tmp/tour_*.png. Run it with xvfb-run and --fixed-fps 60.
## Each spot: name, x, z, objective, seconds to wait, and the mission when it is not the first.
var spots := [["gate",0,40,0,2.0],["armadillo",-45,40,0,3.0],["ring",-27,8,1,1.5],["cactus",44,5,1,3.0],["green",-9,16,2,2.45],["board2",0,-36,4,8.6],["tie",0,-37,4,6.0],["longhorn",-45,-29,3,3.0],["board",0,-37,4,5.0],["house",-29,0,1,1.0],["van",0,44,0,0.5],["pond",0,-1.5,3,2.0],["pondside",-9.5,-10,3,2.0],["hills",-50,-50,3,1.0],["lamp",-31,-10,1,2.0],["corner",-4,43,0,0.4],["pile",-32.3,-17.5,1,0.4],["skip",-32.3,16,1,0.4],["logs",33,16,1,0.4],["queue",-5,-28.5,1,0.4],["road",-10,26.5,1,0.4],["yard",-34,50,1,0.4],["garbage",-26,-2,1,0.4],["mail",26,3,1,0.4],["dig",17,-9,1,0.4],["crash",25,-15,1,0.4],["dirt",25,20,1,0.4],["tow",-26,20,1,0.4],["police",3,-27,1,0.4],["ambulance",-20,-26,1,0.4],["taxi",20,26,1,0.4],["drive1",-35,-22,1,0.4],["drive2",35,7,1,0.4],["bed1",-46,-5,1,0.4],["bed2",46,29,1,0.4],["bed3",-46,-25,1,0.4],["front",-30,34,1,0.4],["ring2",-6,-3,1,0.4],["lawn",-20,-14,1,0.4],["h1",-34,-26,1,0.4],["h2",32,-26.8,1,0.4],["h3",-30,-2,1,0.4],["h4",30,-2,1,0.4],["h5",-30,32,1,0.4],["h6",30,32,1,0.4],["behind",-37,7.5,1,0.4],["behind2",-37,-6.8,1,0.4],["club",-4,-45.5,1,0.4],["fence",-44,2,1,0.4],["tree",20,-14,1,0.4],["c_gate",0,46,0,0.4,"unlearning"],["c_hall",-37,45.5,0,0.4,"unlearning"],["c_maths",-37,-18.5,0,0.4,"unlearning"],["c_vibes",38,-18.5,0,0.4,"unlearning"],["c_library",0,-36.5,0,0.4,"unlearning"],["c_lib2",-16,-37,0,0.4,"unlearning"],["c_canteen",-36,14,0,0.4,"unlearning"],["c_lecture",37,6,0,0.4,"unlearning"],["c_camp",-10,20,0,0.4,"unlearning"],["c_founder",0,13,0,0.4,"unlearning"],["c_dorm",38,41,0,0.4,"unlearning"],["c_line",0,-8,0,0.4,"unlearning"],["quad",0,10,0,0.4,"unlearning"],["fountain",0,-4,0,0.4,"unlearning"],["gate2",0,40,0,0.4,"unlearning"],["hall",30,20,1,0.4,"unlearning"],["canteen",-36,14,1,0.4,"unlearning"],["lecture",36,0,1,0.4,"unlearning"],["steps",0,-20,1,0.4,"unlearning"],["tents",-14,0,1,0.4,"unlearning"],["edge",-44,-40,1,0.4,"unlearning"],["oaks",16,-14,1,0.4,"unlearning"],["west",-20,20,1,0.4,"unlearning"],["east",20,32,1,0.4,"unlearning"]]
func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	var game: Main
	for s: Array in spots:
		if not only.is_empty() and not s[0] in only: continue
		var place: String = s[5] if s.size() > 5 else "pleasant_acres"
		if game == null or game.mission_id != place:
			if game:
				game.free()
			game = load("res://scenes/main.tscn").instantiate()
			game.mission_id = place
			add_child(game)
		game._checkpoint = {}
		game.state = Main.State.TITLE
		game.start("chad")
		game._checkpoint = {"index": s[3], "elapsed": 0.0, "kills": 0, "levels": game.levels.save(), "at": Vector2(s[1], s[2]), "saved": 0, "lost": 0}
		game.state = Main.State.DEAD
		game.start()
		game.player.invincible = true
		# Nothing is drawn while the game plays up to the picture. This needs --fixed-fps.
		RenderingServer.render_loop_enabled = false
		for i in int(s[4] * 60): await get_tree().physics_frame
		if s[0] == "tie":
			(game.stage.boss as Board)._tie("TIE VOTE!", 4.0)
			for i in 12: await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/tour_%s.png" % s[0])
	get_tree().quit()
