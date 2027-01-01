class_name SpeedMeter
extends RefCounted
## Average fps and the slowest 1% of frames over the last few seconds.

const FRAMES := 600

var _times := PackedFloat32Array()


func add(delta: float) -> void:
	_times.append(delta)
	if _times.size() > FRAMES:
		_times.remove_at(0)


func reset() -> void:
	_times.clear()


func average() -> float:
	var total := 0.0
	for time in _times:
		total += time
	return _times.size() / total if total > 0.0 else 0.0


func low() -> float:
	if _times.is_empty():
		return 0.0
	var sorted := _times.duplicate()
	sorted.sort()
	return 1.0 / sorted[int((sorted.size() - 1) * 0.99)]


func describe(zombies: int, test: int) -> String:
	var text := "%.0f fps   slowest 1%%: %.0f   zombies: %d   draw calls: %d" % [
		average(), low(), zombies, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	return text + ("\nSPEED TEST %d (T for next)" % test if test > 0 else "")
