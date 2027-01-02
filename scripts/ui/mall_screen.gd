class_name MallScreen
extends GameScreen
## Last Mall Standing: seven stores that sell clothes for Aura Coins, and a locker with things only this hero
## can wear. Trying on is free, and the hero in the picture is the real one. Anything tried and not bought goes back on the shelf at the door.

const CARD := Vector2(236, 236)
const ACROSS := 3
## Dragging the picture turns the hero, this much per pixel.
const DRAG := 0.008
## How far the hero turns to show what the store sells.
const SHOW_BACK := 2.75
## The tab above the stores.
const LOCKER := "locker"

var hero := "chad"
## The open tab: a slot, which is also a store, or the locker.
var store := LOCKER
## The open page of the locker.
var page := "uniform"
## The piece last clicked, or none.
var chosen := ""
## Slot to piece: what the hero has on in the mirror.
var tried: Dictionary = {}
var turned := 0.0

var _game: Main
var _set: MallSet
## The dark card under the clothes. Shorter while there is no button on it.
var _shelf := Look.panel(Color(Look.INK, 0.72))
var _goal := 0.0
var _tabs: Array[StoreTab] = []
var _pages: Array[StoreTab] = []
var _cards: Array[WearCard] = []
var _wallet := CoinPanel.new()
var _line := Look.label(30, Look.PAPER, Look.SLANT)
var _name := Look.label(52, Look.PAPER, Look.LOUD)
var _text := Look.label(30, Look.PAPER, Look.SLANT)
var _buy: Button
var _who := Look.label(34, Look.PAPER, Look.LOUD, HORIZONTAL_ALIGNMENT_CENTER)


func _build() -> void:
	Look.place(root, _shelf, Vector2(1, 0.5), Rect2(-840, -424, 800, 910))
	heading("LAST MALL STANDING", Vector2(0, 0), Vector2(70, 40), 84)
	var back := menu_button("LEAVE", leave, 36)
	Look.place(root, back, Vector2(0, 0), Rect2(74, 168, 170, 54))
	Look.place(root, _wallet, Vector2(1, 0), Rect2(-330, 34, 290, 74))
	for which: String in [LOCKER] + Wardrobe.SLOTS:
		var tab := StoreTab.new(which)
		if which != LOCKER:
			tab.title = Db.table("mall")["stores"][which]["name"]
			tab.goods = Wardrobe.in_store(which)
		# The locker stands a little apart from the stores.
		Look.place(root, tab, Vector2(0, 0.5), Rect2(70, (-308 if which == LOCKER else -294) + _tabs.size() * 72, 384, 64))
		tab.pressed.connect(func() -> void:
			if is_ready():
				visit(which))
		_tabs.append(tab)
	for which: String in Db.table("lockers")["pages"]:
		var tab := StoreTab.new(which)
		tab.title = Db.table("lockers")["pages"][which]
		Look.place(root, tab, Vector2(1, 0.5), Rect2(-806 + _pages.size() * (CARD.x + 16), -402, CARD.x, 46))
		tab.pressed.connect(func() -> void:
			if is_ready():
				page = which
				visit(LOCKER))
		_pages.append(tab)
	Look.place(root, _line, Vector2(1, 0.5), Rect2(-808, -398, 740, 40))
	for i in ACROSS * 2:
		var card := WearCard.new()
		Look.place(root, card, Vector2(1, 0.5), Rect2(Vector2(-806 + (i % ACROSS) * (CARD.x + 16), -346 + floori(i / float(ACROSS)) * (CARD.y + 20)), CARD))
		card.pressed.connect(func() -> void:
			if is_ready():
				try_on(card.id))
		card.focus_entered.connect(card.queue_redraw)
		_cards.append(card)
	Look.place(root, _name, Vector2(1, 0.5), Rect2(-806, 178, 740, 64))
	Look.place(root, _text, Vector2(1, 0.5), Rect2(-806, 244, 740, 84))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_buy = menu_button("", press, 54, true)
	_buy.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Look.place(root, _buy, Vector2(1, 0.5), Rect2(-790, 374, 700, 88))
	for way: int in [-1, 1]:
		var turn := menu_button("<" if way < 0 else ">", next_hero.bind(way), 44)
		turn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		Look.place(root, turn, Vector2(0.5, 1), Rect2(-225 + way * 190 - 42, -98, 84, 60))
	Look.place(root, _who, Vector2(0.5, 1), Rect2(-365, -92, 280, 48))
	first = _tabs[0]


## Opens at a store, or where the last visit ended.
func tell(game: Main, background: MallSet, at := "") -> void:
	_game = game
	_set = background
	_wallet.refresh(Progress.wealth(), 1.0)
	_dress(game.hero)
	visit(at if at else store)
	open()


func leave() -> void:
	tried = Wardrobe.outfit(hero).duplicate()
	closed.emit()


func visit(at: String) -> void:
	store = at
	chosen = ""
	_goal = SHOW_BACK if store == "back" else 0.0
	_tabs[0].title = "%s'S LOCKER" % _who.text
	_tabs[0].goods.clear()
	for tab in _pages:
		tab.goods = Wardrobe.in_locker(hero, tab.slot)
		_tabs[0].goods.append_array(tab.goods)
		tab.visible = store == LOCKER
	var goods := Wardrobe.in_locker(hero, page) if store == LOCKER else Wardrobe.in_store(store)
	_set.name_store(_tabs[0].title if store == LOCKER else Db.table("mall")["stores"][store]["name"])
	_line.text = "" if store == LOCKER else Db.table("mall")["stores"][store]["line"]
	for i in _cards.size():
		_cards[i].visible = i < goods.size()
		_cards[i].id = goods[i] if i < goods.size() else ""
	_refresh()


## Puts it on in the mirror. A second click takes it off again.
func try_on(id: String) -> void:
	var slot: String = Wardrobe.row(id)["slot"]
	if tried.get(slot, "") == id and chosen == id:
		tried.erase(slot)
	else:
		tried[slot] = id
	chosen = id
	_goal = SHOW_BACK if slot == "back" else (0.0 if absf(_goal - SHOW_BACK) < 0.01 else _goal)
	Sfx.play("equip")
	_game.player.dresser.dress(tried)
	_refresh()


## The one big button: buy, wear or take off.
func press() -> void:
	if chosen == "":
		return
	var slot: String = Wardrobe.row(chosen)["slot"]
	if not Wardrobe.owns(chosen):
		if not Progress.buy("clothes", chosen, int(Wardrobe.row(chosen)["price"])):
			Sfx.play("too_poor")
			return
		Sfx.play("coins_spent")
		_wear(chosen)
	elif Wardrobe.wears(hero, chosen):
		Wardrobe.take_off(hero, slot)
		tried.erase(slot)
		Sfx.play("equip")
	else:
		_wear(chosen)
		Sfx.play("equip")
	_game.player.dresser.dress(tried)
	_refresh()


func next_hero(way: int) -> void:
	var all := Db.table("characters").keys()
	_dress(all[posmod(all.find(hero) + way, all.size())])
	visit(store)


func _wear(id: String) -> void:
	Wardrobe.put_on(hero, id)
	tried[Wardrobe.row(id)["slot"]] = id


func _dress(id: String) -> void:
	hero = id
	chosen = ""
	tried = Wardrobe.outfit(id).duplicate()
	_game._show_hero(id)
	_who.text = Db.row("characters", id)["name"].to_upper()


func _refresh() -> void:
	for tab in _tabs:
		tab.on = tab.slot == store
	for tab in _pages:
		tab.on = tab.slot == page
	for card in _cards:
		if card.id != "":
			card.tried = tried.get(Wardrobe.row(card.id)["slot"], "") == card.id
			card.worn = Wardrobe.wears(hero, card.id)
		card.queue_redraw()
	_buy.visible = chosen != ""
	_shelf.offset_bottom = 492.0 if _buy.visible else 354.0
	if chosen == "":
		_name.text = "Try something on"
		if store == LOCKER:
			_text.text = "These fit %s and nobody else. Trying is free, and nothing here changes your numbers." % Db.row("characters", hero)["name"]
			return
		_text.text = "Trying is free. Bought once, every hero can wear it. Clothes change your looks, never your numbers."
		return
	var row := Wardrobe.row(chosen)
	var missing := int(row["price"]) - Progress.wealth()
	_name.text = row["name"]
	_text.text = row["text"]
	if Wardrobe.owns(chosen):
		_buy.text = "TAKE IT OFF" if Wardrobe.wears(hero, chosen) else "WEAR IT"
	else:
		_buy.text = "BUY FOR %d" % int(row["price"]) if missing <= 0 else "%d MORE TO GO" % missing


func _process(delta: float) -> void:
	super(delta)
	if visible:
		_wallet.refresh(Progress.wealth(), delta)
		turned = lerp_angle(turned, _goal, minf(1.0, delta * 5.0))


func _unhandled_input(event: InputEvent) -> void:
	if not is_ready():
		return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_goal += (event as InputEventMouseMotion).relative.x * DRAG
		turned = _goal
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
	else:
		focus_on_arrow(event, _tabs[Wardrobe.SLOTS.find(store) + 1])
