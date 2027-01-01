class_name Boosts
extends RefCounted
## Adds up every stat bonus Chad has. Gains and gear share one total and one cap per stat.

var _sums: Dictionary[String, float] = {}
var _caps: Dictionary = Db.table("boosts")["caps"]


func add(stat: String, amount: float) -> void:
	assert(_caps.has(stat), "unknown stat %s" % stat)
	_sums[stat] = _sums.get(stat, 0.0) + amount


func clear() -> void:
	_sums.clear()


## The bonus as a share: 0.2 means 20%.
## `extra` comes from the gun in hand and shares the cap.
func bonus(stat: String, extra := 0.0) -> float:
	return minf(_sums.get(stat, 0.0) + extra, float(_caps[stat]))


func raised(base: float, stat: String) -> float:
	return base * (1.0 + bonus(stat))


func lowered(base: float, stat: String) -> float:
	return base * (1.0 - bonus(stat))
