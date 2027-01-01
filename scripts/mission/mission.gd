class_name Mission
extends RefCounted
## Walks through a mission's objectives and says when it is finished.

signal objective_changed(text: String)
signal finished

var row: Dictionary
var index := 0
var progress := 0.0
var elapsed := 0.0
var done := false


func _init(id: String) -> void:
	row = Db.row("missions", id)


func objective() -> Dictionary:
	return row["objectives"][index]


func goal() -> float:
	return float(objective().get("count", objective().get("seconds", 1)))


func target() -> Vector2:
	var at: Array = objective().get("at", [0, 0])
	return Vector2(at[0], at[1])


func add_kill() -> void:
	if not done and objective()["kind"] == "kill":
		_advance(1.0)


func tick(delta: float, player_at: Vector2) -> void:
	if done:
		return
	elapsed += delta
	if objective()["kind"] == "hold" and player_at.distance_to(target()) <= float(objective()["radius"]):
		_advance(delta)


## How many zombies should be alive now, read from the mission's curve.
func wanted_alive() -> int:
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
	if index + 1 >= (row["objectives"] as Array).size():
		done = true
		finished.emit()
	else:
		index += 1
		objective_changed.emit(objective()["text"])
