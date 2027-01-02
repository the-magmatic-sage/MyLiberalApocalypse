class_name Mission
extends RefCounted
## Walks through a mission's objectives and says when it is finished.
## Kinds: kill a number, hold a circle, reach a spot, pop a mascot's layers, beat a boss, and stay by the
## brain scanner while it scans a building.

signal objective_changed(text: String)
signal finished

var row: Dictionary
var index := 0
var progress := 0.0
var elapsed := 0.0
var done := false
## Words that replace the objective for now, such as a mascot's shield timer. The stage writes it.
var note := ""
## True from a boss's door until it is beaten.
var fighting := false
## True while the brain scanner stands at its building.
var scanning := false

var _since_change := 0.0


func _init(id: String, start_index := 0) -> void:
	row = Db.row("missions", id)
	index = start_index


func objective() -> Dictionary:
	return row["objectives"][index]


func goal() -> float:
	if objective()["kind"] == "mascot":
		return float(row["mascots"]["layers"])
	return float(objective().get("count", objective().get("seconds", 1)))


func target() -> Vector2:
	var at: Array = objective().get("at", [0, 0])
	return Vector2(at[0], at[1])


func arena() -> Rect2:
	var sides: Array = objective()["arena"]
	return Rect2(sides[0], sides[1], sides[2] - sides[0], sides[3] - sides[1])


## What to do now, without the numbers.
func job() -> String:
	if note != "":
		return note
	if scanning:
		return objective()["scanning"]
	return objective()["fight"] if fighting else objective()["text"]


## One line for the screen, ready to show.
func status() -> String:
	var line := job()
	if goal() > 1.0 and (objective()["kind"] != "scan" or scanning):
		line += "  %d / %d" % [int(progress), int(goal())]
	return line


func add_kill() -> void:
	if not done and objective()["kind"] == "kill":
		_advance(1.0)


## A mascot lost a layer, or the boss is beaten.
func add_part() -> void:
	if not done and objective()["kind"] in ["mascot", "boss"]:
		_advance(1.0)


## The scanner ran for this long with the hero beside it.
func scan(seconds: float) -> void:
	if not done and objective()["kind"] == "scan":
		_advance(seconds)


func tick(delta: float, player_at: Vector2) -> void:
	if done:
		return
	elapsed += delta
	_since_change += delta
	if objective()["kind"] in ["hold", "reach"] and player_at.distance_to(target()) <= float(objective()["radius"]):
		_advance(delta if objective()["kind"] == "hold" else 1.0)


## How many zombies should be alive now: from the objectives, or from the mission's curve over time.
func wanted_alive() -> int:
	if not row.has("alive_curve"):
		var before := float(row["start_alive"] if index == 0 else row["objectives"][index - 1]["alive"])
		return int(lerpf(before, float(objective()["alive"]), minf(1.0, _since_change / float(row["ramp_seconds"]))))
	var curve: Array = row["alive_curve"]
	for i in range(1, curve.size()):
		if elapsed < float(curve[i][0]):
			return int(remap(elapsed, curve[i - 1][0], curve[i][0], curve[i - 1][1], curve[i][1]))
	return int(curve[-1][1])


func _advance(amount: float) -> void:
	progress += amount
	if progress < goal():
		return
	progress = 0.0
	scanning = false
	if index + 1 >= (row["objectives"] as Array).size():
		done = true
		finished.emit()
	else:
		index += 1
		_since_change = 0.0
		objective_changed.emit(objective()["text"])
