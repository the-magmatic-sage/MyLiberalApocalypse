class_name CauseDirector
extends RefCounted
## Picks the Current Thing: warns first, then applies it, and never repeats.

signal announced(cause: Dictionary)
signal started(cause: Dictionary)

var next_in := 0.0
var current_id := ""
## How many causes have come and gone.
var seen := 0

var _pending_id := ""
var _timing: Dictionary = Db.table("causes")["timing"]
var _ids: Array[String] = []
var _rng := RandomNumberGenerator.new()


func _init(seed_value := 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	var causes: Dictionary = Db.table("causes")["causes"]
	for id: String in causes:
		if causes[id]["built"]:
			_ids.append(id)
	next_in = float(_timing["first_at"])


func tick(delta: float) -> void:
	next_in -= delta
	if _pending_id == "" and next_in <= float(_timing["warning"]):
		_pending_id = _pick()
		announced.emit(row(_pending_id))
	if next_in <= 0.0:
		current_id = _pending_id
		seen += 1
		_pending_id = ""
		next_in += float(_timing["interval"])
		started.emit(row(current_id))


static func row(id: String) -> Dictionary:
	return Db.table("causes")["causes"][id]


func _pick() -> String:
	var options := _ids.filter(func(id: String) -> bool: return id != current_id)
	return options[_rng.randi_range(0, options.size() - 1)]
