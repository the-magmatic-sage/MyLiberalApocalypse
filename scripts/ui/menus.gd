class_name Menus
extends Node
## Every menu outside the fight, and the way between them. Main only hears what the player decided.

signal play
signal resume
signal restart
signal change_hero
signal leave_bench
signal shop
signal leave_mall
signal quit
## On to the next place after a win, and another place from the title.
signal next_stop
signal change_stop

var title := TitleScreen.new()
var pause := PauseScreen.new()
var settings := SettingsScreen.new()
var results := ResultsScreen.new()
var credits := CreditsScreen.new()
var bench := BenchScreen.new()
var mall := MallScreen.new()

## The screen to go back to after settings or credits.
var _under: GameScreen


func _ready() -> void:
	Settings.load_saved()
	for screen: Node in [title, pause, results, settings, credits, bench, mall]:
		add_child(screen)
	title.play.connect(play.emit)
	title.settings.connect(_over.bind(title, settings))
	title.credits.connect(_over.bind(title, credits))
	pause.closed.connect(resume.emit)
	pause.settings.connect(_over.bind(pause, settings))
	pause.restart.connect(restart.emit)
	pause.quit.connect(quit.emit)
	results.again.connect(restart.emit)
	results.change_hero.connect(change_hero.emit)
	results.next_stop.connect(next_stop.emit)
	title.change_stop.connect(change_stop.emit)
	results.quit.connect(quit.emit)
	title.shop.connect(shop.emit)
	results.shop.connect(shop.emit)
	mall.closed.connect(leave_mall.emit)
	bench.closed.connect(leave_bench.emit)
	settings.closed.connect(func() -> void: _under.open())
	credits.closed.connect(func() -> void: _under.open())


func close_all() -> void:
	for screen: GameScreen in [title, pause, results, settings, credits, bench, mall]:
		screen.close()


func _over(under: GameScreen, screen: GameScreen) -> void:
	_under = under
	under.close()
	screen.open()
