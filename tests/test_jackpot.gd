extends RefCounted
## The slot machine before the cards: when it comes, what it shows, and that it changes nothing.


func test_every_gain_has_its_own_picture(t: Node) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/ui/gain_symbol.gd")
	for id: String in Db.table("boosts")["boosts"]:
		t.check(source.contains('"%s":' % id), "%s needs a picture for the reels" % id)
	t.check(Db.table("boosts")["rules"]["rarities"].has(Jackpot.BEST), "the best rarity should exist")


func test_only_the_best_cards_bring_it(t: Node) -> void:
	var game := await _game(t)
	_deal(game, ["mid", "solid", "mid"])
	t.check(game._choice.visible and not game._jackpot.visible, "ordinary cards should come at once")
	_deal(game, ["goated", "mid", "solid"])
	t.check(game._jackpot.visible and not game._choice.visible, "a goated card should bring the slot machine")
	var elapsed := game.mission.elapsed
	var health := game.player.health
	var reels := game._jackpot._reels
	t.check(reels[0].time > reels[1].time and reels[0].time > reels[2].time, "the best card should stop last")
	await _frames(t, 130)
	t.check(reels[1].landed and reels[2].landed and not reels[0].landed, "only the best reel should still turn")
	await _frames(t, 80)
	t.check(reels[0].landed and not game._jackpot.is_spinning(), "all reels should have stopped")
	for i in 3:
		t.check(reels[i].offer == game._dealt[i], "reel %d should show its card" % i)
	await _frames(t, 150)
	t.check(game._choice.visible and not game._jackpot.visible, "the cards should follow by themselves")
	t.check(game._choice._offers == game._dealt, "they should be the cards the reels showed")
	t.check(game.mission.elapsed == elapsed and game.player.health == health, "the fight should wait")
	await _close(t, game)


func test_it_can_be_skipped_but_not_by_accident(t: Node) -> void:
	var game := await _game(t)
	_deal(game, ["mid", "goated", "goated"])
	await _frames(t, 10)
	_press(game)
	t.check(game._jackpot.is_spinning(), "mashing dodge should not skip it")
	await _frames(t, 40)
	_press(game)
	t.check(game._jackpot.visible and not game._jackpot.is_spinning(), "the first press should stop the reels")
	_press(game)
	t.check(not game._choice.visible, "a double press should not rush past the result")
	await _frames(t, 25)
	_press(game)
	t.check(game._choice.visible, "the next press should bring the cards")
	t.check(game.levels.owned.is_empty() and game.levels.waiting == 1, "skipping should pick nothing")
	await _frames(t, 40)
	game._choice.pick(2)
	t.check(game.state == Main.State.PLAY and game.levels.owned.size() == 1, "the pick should count")
	await _close(t, game)


func test_leaving_the_fight_stops_it(t: Node) -> void:
	var game := await _game(t)
	_deal(game, ["goated"])
	game.levels.waiting = 0
	game._enter(Main.State.PLAY)
	await _frames(t, 300)
	t.check(not game._jackpot.visible and not game._choice.visible, "no cards should open later")
	await _close(t, game)


func _press(game: Main) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	game._jackpot._unhandled_input(key)


## Cards of these rarities, as a level-up would bring them.
func _deal(game: Main, rarities: Array) -> void:
	game.levels.waiting = 1
	game._enter(Main.State.CHOICE)
	var offers: Array[Levels.Offer] = []
	while offers.size() < rarities.size():
		offers = game.levels.offers().slice(0, rarities.size())
	for i in rarities.size():
		offers[i].rarity = rarities[i]
	game._show_cards(offers)


func _game(t: Node) -> Main:
	var game: Main = load("res://scenes/main.tscn").instantiate()
	game.mission_id = "test_arena"
	t.add_child(game)
	game.start()
	await _frames(t, 5)
	return game


func _close(t: Node, game: Main) -> void:
	game.queue_free()
	await _frames(t, 2)


func _frames(t: Node, amount: int) -> void:
	for i in amount:
		await t.get_tree().physics_frame
