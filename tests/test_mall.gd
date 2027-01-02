extends RefCounted
## Aura Coins, unlocks, clothes and the mall.

const TICK := 1.0 / 60.0


func test_money_and_unlocks_are_kept(t: Node) -> void:
	Progress.reset()
	Progress.earn(50)
	t.check(not Progress.buy("clothes", "gold_crown", 180) and Progress.coins == 50, "a poor hero should keep the coins")
	t.check(Progress.buy("clothes", "traffic_cone", 25) and Progress.coins == 25, "the cone should cost 25")
	t.check(not Progress.buy("clothes", "traffic_cone", 25) and Progress.coins == 25, "nothing should be paid twice")
	t.check(Progress.unlock("gun", "smg") and not Progress.unlock("gun", "smg"), "a chest should learn that a gun is not new")
	Wardrobe.put_on("dot", "traffic_cone")
	Progress.load_saved()
	Wardrobe.load_saved()
	t.check(Progress.coins == 25 and Progress.owns("clothes", "traffic_cone") and Progress.owns("gun", "smg"), "a new visit should find it all")
	t.check(Wardrobe.wears("dot", "traffic_cone") and not Wardrobe.wears("chad", "traffic_cone"), "only Dot should wear the cone")
	Progress.reset()
	Wardrobe.load_saved()
	t.check(Wardrobe.outfit("dot").is_empty(), "clothes that are not owned should not load")
	DirAccess.remove_absolute(Progress.path)
	Progress.load_saved()
	t.check(Progress.coins == int(Db.table("mall")["welcome"]), "the first visit should bring store credit")
	_forget()


func test_every_piece_is_complete(t: Node) -> void:
	for id: String in Db.table("mall")["clothes"]:
		var row := Wardrobe.row(id)
		t.check(row["slot"] in Wardrobe.SLOTS and int(row["price"]) > 0, "%s needs a store and a price" % id)
		t.check(ResourceLoader.exists("res://assets/ui/clothes/%s.png" % id), "%s needs a picture" % id)
		t.check(not row.has("model") or Dresser.mesh_of(row["model"]) != null, "%s needs its model" % id)
		t.check(not row.has("cloth") or row["cloth"] in Tailor.KINDS, "%s has an unknown pattern" % id)
	for slot in Wardrobe.SLOTS:
		var size := Wardrobe.in_store(slot).size()
		t.check(size > 0 and size <= MallScreen.ACROSS * 2, "the %s store should fit its shelves, got %d" % [slot, size])


func test_every_locker_is_complete(t: Node) -> void:
	for id: String in Db.table("lockers")["things"]:
		var row := Wardrobe.row(id)
		t.check(not Db.table("mall")["clothes"].has(id) and Db.table("characters").has(row["hero"]) and int(row["price"]) > 0, "%s needs an id of its own, a hero and a price" % id)
		t.check(ResourceLoader.exists("res://assets/ui/clothes/%s.png" % id), "%s needs a picture" % id)
		match row["slot"]:
			"uniform": t.check(row.has("main") and row.has("second"), "%s needs two colours" % id)
			"hair": t.check(row.has("hair"), "%s needs a colour" % id)
			_: t.check(row["slot"] in Wardrobe.SLOTS and Dresser.mesh_of(row["model"]) != null, "%s needs its model" % id)
	for hero: String in Db.table("characters"):
		t.check(ResourceLoader.exists("res://assets/models/%s_dye.png" % hero) and Db.table("dye_shades").has(hero), "%s needs make_dyes.py" % hero)
		for page: String in Db.table("lockers")["pages"]:
			var size := Wardrobe.in_locker(hero, page).size()
			t.check(size > 0 and size <= MallScreen.ACROSS * 2, "%s's %s page should fit its shelves, got %d" % [hero, page, size])


func test_things_from_a_locker_fit_one_hero(t: Node) -> void:
	Progress.reset()
	Progress.unlock("clothes", "chad_lime")
	t.check(Wardrobe.fits("chad", "chad_lime") and not Wardrobe.fits("dot", "chad_lime"), "the vest is Chad's alone")
	Wardrobe.put_on("chad", "chad_lime")
	# A save file that someone changed by hand
	Wardrobe.worn["dot"] = {"uniform": "chad_lime"}
	Wardrobe.save()
	Wardrobe.load_saved()
	t.check(Wardrobe.wears("chad", "chad_lime") and Wardrobe.outfit("dot").is_empty(), "Dot should not get it from a changed file")
	var player := Player.new()
	t.add_child(player)
	await t.get_tree().process_frame
	var look := (player.figure as HeroBody).look
	t.check((look.skin.get_shader_parameter("dye_main") as Color).is_equal_approx(Color("c4ee1c")), "the vest should be lime")
	player.dresser.dress({})
	t.check((look.skin.get_shader_parameter("dye_main") as Color).a == 0.0, "and orange again without it")
	player.queue_free()
	_forget()


func test_clothes_on_both_kinds_of_body(t: Node) -> void:
	var player := Player.new()
	t.add_child(player)
	for hero: String in ["chad", "dot"]:
		player.become(hero)
		await t.get_tree().process_frame
		var bare := player.figure.find_children("*", "MeshInstance3D", true, false).size()
		var outfit := {}
		for slot in Wardrobe.SLOTS:
			outfit[slot] = Wardrobe.in_store(slot)[0]
		player.dresser.dress(outfit)
		t.check(player.dresser._made.size() == Wardrobe.SLOTS.size(), "%s should wear one of each" % hero)
		player.dresser.dress({})
		await t.get_tree().process_frame
		t.check(player.figure.find_children("*", "MeshInstance3D", true, false).size() == bare, "%s should undress without leftovers" % hero)
	player.queue_free()


func test_a_top_follows_the_body(t: Node) -> void:
	var player := Player.new()
	t.add_child(player)
	await t.get_tree().process_frame
	var skeleton: Skeleton3D = player.figure.find_children("*", "Skeleton3D", true, false)[0]
	player.dresser.dress({"top": "flannel"})
	var garment := player.dresser._made[0] as MeshInstance3D
	t.check(garment.get_node_or_null(garment.skeleton) == skeleton, "the top should hang on the same bones")
	var box := garment.mesh.get_aabb()
	var rest := Tailor.Measure.new(skeleton)
	t.check(box.position.y > rest.hips.y - 0.12 and box.end.y < rest.neck.y + 0.12, "the top should end at the hips and the neck, got %s" % box)
	t.check(box.size.x > 1.1, "the sleeves should reach the wrists")
	player.queue_free()


func test_coins_in_a_run(t: Node) -> void:
	Progress.reset()
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	game.start("chad")
	game.coins.drop(game.player.flat(), 3)
	for i in 10:
		await t.get_tree().physics_frame
	t.check(game.purse == 3 and Progress.coins == 0, "picked-up coins should wait in the purse, got %d" % game.purse)
	game._pause()
	t.check(Progress.coins == 3, "a break should save them")
	game._enter(Main.State.PLAY)
	game._end(true)
	t.check(Progress.coins == 3 + int(Db.table("mall")["pay"]["won"]), "winning should pay, and nothing twice, got %d" % Progress.coins)
	game._open_title()
	t.check(Progress.coins == 3 + int(Db.table("mall")["pay"]["won"]) and game.purse == 0, "leaving should not pay again")
	game.queue_free()
	await t.get_tree().process_frame
	_forget()


func test_shopping(t: Node) -> void:
	Progress.reset()
	Progress.earn(70)
	var game: Main = load("res://scenes/main.tscn").instantiate()
	t.add_child(game)
	game._menus.title.shop.emit()
	var mall := game._menus.mall
	t.check(game.state == Main.State.MALL and mall.visible and game._mall_set.visible, "the title should lead to the mall")
	for i in 25:
		await t.get_tree().process_frame
	mall.visit(MallScreen.LOCKER)
	t.check(mall._cards[0].id == "chad_lime" and mall._tabs[0].title == "CHAD'S LOCKER", "the locker should be Chad's")
	mall.try_on("chad_lime")
	t.check(mall.tried["uniform"] == "chad_lime", "work clothes should be tried on like the rest")
	mall.next_hero(1)
	t.check(mall._cards[0].id == "dot_fragile" and mall.tried.is_empty(), "the next hero brings another locker")
	mall.next_hero(-1)
	mall.visit("head")
	mall.try_on("gold_crown")
	t.check(mall.tried["head"] == "gold_crown" and Wardrobe.outfit("chad").is_empty(), "trying on should be free and not last")
	mall.press()
	t.check(Progress.coins == 70 and not Wardrobe.owns("gold_crown"), "the crown costs more than that")
	mall.visit("face")
	mall.try_on("aviators")
	mall.press()
	t.check(Progress.coins == 10 and Wardrobe.wears("chad", "aviators"), "buying should pay and put it on")
	mall.press()
	t.check(not Wardrobe.wears("chad", "aviators") and Progress.coins == 10, "the same button should take it off")
	mall.press()
	mall.next_hero(1)
	t.check(mall.hero == "dot" and game.player.hero == "dot", "the arrows should bring the next hero")
	mall.next_hero(-1)
	mall.leave()
	t.check(game.state == Main.State.TITLE and not game._mall_set.visible, "leaving should go back to the title")
	t.check(game.player.hero == "chad" and game.player.dresser._made.size() == 1, "Chad should leave with the glasses, without the crown")
	game.queue_free()
	await t.get_tree().process_frame
	_forget()


func _forget() -> void:
	Progress.reset()
	Wardrobe.reset()
