class_name ResultsScreen
extends GameScreen
## The end of a shift, won or lost: a headline, a printed receipt and what to do next.

signal again
signal change_hero
signal shop
signal quit

const PER_LINE := 0.14

var _head: Label
var _cover := Look.shade(Look.INK)
var _line := Look.label(46, Look.PAPER, Look.SLANT)
var _slip := PaperSheet.new()


func _build() -> void:
	root.add_child(_cover)
	_head = heading("", Vector2(0, 0.5), Vector2(110, -330), 130)
	_line.rotation_degrees = -2.0
	Look.place(root, _line, Vector2(0, 0.5), Rect2(140, -170, 1000, 60))
	first = menu([["TRY AGAIN", again.emit], ["SPEND IT AT THE MALL", shop.emit], ["CHANGE HERO", change_hero.emit], ["QUIT TO TITLE", quit.emit]], Vector2(0, 0.5), Vector2(140, -70), 640)
	Look.place(root, _slip, Vector2(1, 0.5), Rect2(-720, -330, 560, 620))


func tell(won: bool, game: Main) -> void:
	# Lighter after a win, so the sunrise shows.
	_cover.color.a = 0.3 if won else 0.72
	var hero: String = game.player.character["name"]
	_head.text = game.mission.row.get("ending", "SUNRISE") if won else "%s HAS BEEN" % hero.to_upper()
	_head.add_theme_font_size_override("font_size", Look.fit(_head.text, Look.LOUD, 130, 1000))
	_head.size = Vector2.ZERO
	_line.text = (game.mission.row.get("ending_line", "%s turns the radio off.") as String) % hero if won else "reasoned with."
	_line.add_theme_font_size_override("font_size", 54 if won else 84)
	(first as Button).text = "WORK AGAIN" if won else "TRY AGAIN"
	if not won and game.has_checkpoint():
		(first as Button).text = "BACK TO THE CHECKPOINT"
	_slip.title = "SHIFT COMPLETE" if won else "SHIFT ENDED EARLY"
	_slip.lines = [
		["Time", PauseScreen.clock(game.mission.elapsed)], ["Zombies popped", str(game.kills)], ["Level reached", str(game.levels.level)],
		["Citizens saved", str(game.citizens.saved_count)], ["Citizens turned", str(game.citizens.lost_count)], [],
		["Aura Coins earned", "+%d" % game.purse], ["Causes outlived", str(game.causes.seen)], ["Apologies issued", "0"], []]
	_slip.stamp = "APOCALYPSE CANCELLED" if won else "UNPAID OVERTIME"
	_slip.printed = 0
	open()


func _process(delta: float) -> void:
	super(delta)
	if visible:
		_slip.printed = int(maxf(0.0, age - 0.3) / PER_LINE)


func _unhandled_input(event: InputEvent) -> void:
	if is_ready():
		focus_on_arrow(event, first)
