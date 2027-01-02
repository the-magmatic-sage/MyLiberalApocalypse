extends RefCounted
## The slot machine at a level-up: how long it rolls, what it shows, and that it changes nothing.


func test_every_gain_has_its_own_picture(t: Node) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/ui/gain_symbol.gd")
	for id: String in Db.table("boosts")["boosts"]:
		t.check(source.contains('"%s":' % id), "%s needs a picture for the reels" % id)
	t.check(Db.table("boosts")["rules"]["rarities"].has(Choice.BEST), "the best rarity should exist")


func test_ordinary_cards_are_quick(t: Node) -> void:
	var game := await _game(t)
	_deal(game, ["mid", "solid", "mid"])
	t.check(game._choice.visible and game._choice.is_spinning(), "the machine should roll")
	game._choice.pick(0)
	t.check(game.levels.waiting == 1, "a rolling card should not be picked")
	await _frames(t, 32)
	t.check(game._choice.can_pick(), "ordinary cards should be ready in half a second")
	_press(game)
	t.check(game.state == Main.State.CHOICE, "mashing dodge should not pick")
	_press(game, KEY_2)
	t.check(game.state == Main.State.PLAY and game.levels.owned.size() == 1, "the 2 key should pick")
	await _close(t, game)


func test_the_best_card_lands_last(t: Node) -> void:
	var game := await _game(t)
	_deal(game, ["goated", "mid", "solid"])
	var elapsed := game.mission.elapsed
	var health := game.player.health
	var cards := game._choice._cards
	t.check(cards[0].time > cards[1].time and cards[0].time > cards[2].time, "the best card should stop last")
	await _frames(t, 130)
	t.check(cards[1].landed and cards[2].landed and not cards[0].landed, "only the best card should still turn")
	game._choice._ask_reroll()
	t.check(game.levels.rerolls == 2, "a reroll should wait until all cards stand")
	await _frames(t, 80)
	t.check(cards[0].landed and not game._choice.is_spinning(), "all cards should have stopped")
	for i in 3:
		t.check(cards[i].offer == game._choice._offers[i], "card %d should show its offer" % i)
	t.check(game.mission.elapsed == elapsed and game.player.health == health, "the fight should wait")
	await _frames(t, 30)
	game._choice.pick(0)
	t.check(game.state == Main.State.PLAY and game.levels.owned.has(cards[0].offer.id), "the best card should be picked in the machine")
	await _close(t, game)


func test_it_can_be_skipped_but_not_by_accident(t: Node) -> void:
	var game := await _game(t)
	_deal(game, ["mid", "goated", "goated"])
	await _frames(t, 10)
	_press(game)
	t.check(game._choice.is_spinning(), "mashing dodge should not skip it")
	await _frames(t, 40)
	_press(game)
	t.check(not game._choice.is_spinning(), "a press should stop the cards")
	_press(game, KEY_1)
	t.check(game.levels.owned.is_empty() and game.levels.waiting == 1, "a second press right away should pick nothing")
	await _frames(t, 40)
	_press(game, KEY_3)
	t.check(game.state == Main.State.PLAY and game.levels.owned.size() == 1, "the pick should count")
	await _close(t, game)


func test_leaving_the_fight_stops_it(t: Node) -> void:
	var game := await _game(t)
	_deal(game, ["goated"])
	game.levels.waiting = 0
	game._enter(Main.State.PLAY)
	await _frames(t, 300)
	t.check(not game._choice.visible and game.levels.owned.is_empty(), "no cards should open later")
	await _close(t, game)


func _press(game: Main, code := KEY_SPACE) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = true
	game._choice._unhandled_input(key)


## Cards of these rarities, as a level-up would bring them.
func _deal(game: Main, rarities: Array) -> void:
	game.levels.waiting = 1
	game._enter(Main.State.CHOICE)
	var offers: Array[Levels.Offer] = []
	while offers.size() < rarities.size():
		offers = game.levels.offers().slice(0, rarities.size())
	for i in rarities.size():
		offers[i].rarity = rarities[i]
	game._choice.offer(game.levels, offers)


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
