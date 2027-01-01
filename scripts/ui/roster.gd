class_name Roster
extends CanvasLayer
## The character select screen: one card each, by mouse, 1 to 6, arrows or controller.

signal picked(id: String)

const CARD := Vector2(570, 380)
const GAP := 30.0
const COLUMNS := 3
const INPUT_DELAY := 0.3

var _rows: Dictionary = Db.table("characters")
var _cards: Array[Button] = []
var _age := 0.0


func _ready() -> void:
	layer = 2
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.05, 0.12, 0.9)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var title := Hud._label(64)
	title.text = "WHO IS CANCELLING THE APOCALYPSE?"
	Hud._place(root, title, Vector2(0.5, 0.5), Rect2(-900, -490, 1800, 90))
	for id: String in _rows:
		var i := _cards.size()
		var row: Dictionary = _rows[id]
		var colour := Color(row["colour"] as String)
		var card := Choice.card(colour)
		Choice.line(card, CARD.x, 12, 46, row["name"], Color.WHITE)
		Choice.line(card, CARD.x, 74, 25, "%s, %d" % [row["title"], int(row["age"])], Color(0.8, 0.8, 0.9))
		Choice.line(card, CARD.x, 110, 25, row["build"], colour)
		Choice.line(card, CARD.x, 154, 24, row["about"], Color(0.8, 0.8, 0.9))
		Choice.line(card, CARD.x, 234, 26, row["perk"], Color(0.6, 1.0, 0.65))
		Choice.line(card, CARD.x, 276, 22, "Starts with %s" % Db.row("weapons", row["weapons"][0])["name"], Color.WHITE)
		Choice.line(card, CARD.x, 314, 32, str(i + 1), Color.WHITE)
		var column := i % COLUMNS - (COLUMNS - 1) * 0.5
		var at := Vector2(column * (CARD.x + GAP) - CARD.x * 0.5, -370 + floori(i / float(COLUMNS)) * (CARD.y + GAP))
		Hud._place(root, card, Vector2(0.5, 0.5), Rect2(at, CARD))
		card.pressed.connect(pick.bind(i))
		_cards.append(card)


func open() -> void:
	_age = 0.0
	visible = true


func close() -> void:
	visible = false


func pick(index: int) -> void:
	if visible and _age >= INPUT_DELAY and index < _rows.size():
		picked.emit(_rows.keys()[index])


func _process(delta: float) -> void:
	_age += delta


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key >= KEY_1 and key <= KEY_9:
			pick(key - KEY_1)
	Choice.focus_on_arrow(event, _cards)
