class_name PauseScreen
extends GameScreen
## On a break: resume, settings, start over or leave, next to how the shift is going.

signal settings
signal restart
signal quit

const CONTROLS: Array = [["CONTROLS"], ["Move", "W A S D"], ["Aim and shoot", "Mouse, left click"], ["Heavy swing", "Right click"],
	["Dodge", "Space"], ["Skills", "Q, E and R"], ["Weapons", "1 to 4, mouse wheel"],
	["Reload", "C"], ["Open a crate", "F"], ["Fewer effects, faster", "G"], ["Break", "Esc or P"]]

var _notes := PaperSheet.new()


func _build() -> void:
	root.add_child(Look.shade(Color(Look.INK, 0.78)))
	heading("ON A BREAK", Vector2(0, 0.5), Vector2(120, -330), 120)
	first = menu([["BACK TO WORK", closed.emit], ["SETTINGS", settings.emit], ["START OVER", restart.emit], ["QUIT TO TITLE", quit.emit]],
		Vector2(0, 0.5), Vector2(140, -130), 520)
	_notes.title = "SHIFT NOTES"
	_notes.text_size = 29
	Look.place(root, _notes, Vector2(1, 0.5), Rect2(-760, -440, 620, 880))


func tell(game: Main) -> void:
	var levels := game.levels
	var lines: Array = [[game.player.character["name"], game.player.character["title"]], ["Time", clock(game.mission.elapsed)],
		["Zombies popped", str(game.kills)], ["Citizens saved", str(game.citizens.saved_count)], ["Level", str(levels.level)], []]
	lines.append(["GAINS"])
	for id: String in levels.owned:
		lines.append([Db.table("boosts")["boosts"][id]["name"], "%d of %d" % [levels.owned[id], int(Db.table("boosts")["rules"]["max_level"])]])
	if levels.owned.is_empty():
		lines.append(["None yet. Pick up Brain Cells.", ""])
	lines.append([])
	_notes.lines = lines + CONTROLS
	open()


func _unhandled_input(event: InputEvent) -> void:
	if not is_ready():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
	focus_on_arrow(event, first)


static func clock(seconds: float) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]
