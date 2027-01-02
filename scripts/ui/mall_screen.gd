class_name MallScreen
extends GameScreen
## Last Mall Standing: seven stores that sell clothes for Aura Coins. Trying on is free, and the hero in the
## picture is the real one. Anything tried and not bought goes back on the shelf at the door.

const CARD := Vector2(236, 236)
const ACROSS := 3
## Dragging the picture turns the hero, this much per pixel.
const DRAG := 0.008
## How far the hero turns to show what the store sells.
const SHOW_BACK := 2.75

var hero := "chad"
var slot := "head"
## The piece last clicked, or none.
var chosen := ""
## Slot to piece: what the hero has on in the mirror.
var tried: Dictionary = {}
var turned := 0.0

var _game: Main
var _set: MallSet
var _goal := 0.0
var _tabs: Array[StoreTab] = []
var _cards: Array[WearCard] = []
var _wallet := CoinPanel.new()
var _line := Look.label(30, Look.PAPER, Look.SLANT)
var _name := Look.label(52, Look.PAPER, Look.LOUD)
var _text := Look.label(30, Look.PAPER, Look.SLANT)
var _buy: Button
var _who := Look.label(34, Look.PAPER, Look.LOUD, HORIZONTAL_ALIGNMENT_CENTER)


func _build() -> void:
	var dark := Look.shade(Color(Look.INK, 0.62))
	dark.set_anchors_preset(Control.PRESET_TOP_LEFT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Look.place(root, dark, Vector2(1, 0.5), Rect2(-840, -410, 800, 910))
	heading("LAST MALL STANDING", Vector2(0, 0), Vector2(70, 40), 84)
	var back := menu_button("LEAVE", leave, 36)
	Look.place(root, back, Vector2(0, 0), Rect2(74, 168, 170, 54))
	Look.place(root, _wallet, Vector2(1, 0), Rect2(-330, 34, 290, 74))
	for store: String in Wardrobe.SLOTS:
		var tab := StoreTab.new(store)
		Look.place(root, tab, Vector2(0, 0.5), Rect2(70 - _tabs.size() * 4, -280 + _tabs.size() * 76, 384, 66))
		tab.pressed.connect(func() -> void:
			if is_ready():
				visit(store))
		_tabs.append(tab)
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
	_buy = menu_button("", press, 54)
	_buy.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Look.place(root, _buy, Vector2(1, 0.5), Rect2(-790, 374, 700, 88))
	for way: int in [-1, 1]:
		var turn := menu_button("<" if way < 0 else ">", next_hero.bind(way), 44)
		turn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		Look.place(root, turn, Vector2(0.5, 1), Rect2(-225 + way * 190 - 42, -98, 84, 60))
	Look.place(root, _who, Vector2(0.5, 1), Rect2(-365, -92, 280, 48))
	first = _tabs[0]


func tell(game: Main, background: MallSet) -> void:
	_game = game
	_set = background
	_wallet.refresh(Progress.wealth(), 1.0)
	_dress(game.hero)
	visit(slot)
	open()


func leave() -> void:
	tried = Wardrobe.outfit(hero).duplicate()
	closed.emit()


func visit(store: String) -> void:
	slot = store
	chosen = ""
	_goal = SHOW_BACK if store == "back" else 0.0
	_set.name_store(Db.table("mall")["stores"][store]["name"])
	_line.text = Db.table("mall")["stores"][store]["line"]
	var goods := Wardrobe.in_store(store)
	for i in _cards.size():
		_cards[i].visible = i < goods.size()
		_cards[i].id = goods[i] if i < goods.size() else ""
	_refresh()


## Puts it on in the mirror. A second click takes it off again.
func try_on(id: String) -> void:
	if tried.get(slot, "") == id and chosen == id:
		tried.erase(slot)
	else:
		tried[slot] = id
	chosen = id
	Sfx.play("equip")
	_game.player.dresser.dress(tried)
	_refresh()


## The one big button: buy, wear or take off.
func press() -> void:
	if chosen == "":
		return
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
	_refresh()


func _wear(id: String) -> void:
	Wardrobe.put_on(hero, id)
	tried[slot] = id


func _dress(id: String) -> void:
	hero = id
	chosen = ""
	tried = Wardrobe.outfit(id).duplicate()
	_game._show_hero(id)
	_who.text = Db.row("characters", id)["name"].to_upper()


func _refresh() -> void:
	for tab in _tabs:
		tab.on = tab.slot == slot
	for card in _cards:
		if card.id != "":
			card.tried = tried.get(slot, "") == card.id
			card.worn = Wardrobe.wears(hero, card.id)
		card.queue_redraw()
	_buy.visible = chosen != ""
	if chosen == "":
		_name.text = "Try something on"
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
		focus_on_arrow(event, _tabs[Wardrobe.SLOTS.find(slot)])
