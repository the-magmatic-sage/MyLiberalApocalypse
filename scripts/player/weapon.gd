class_name Weapon
extends RefCounted
## Fire timing and heat for one weapon. No ammo: too much heat jams it.

signal overheated

var stats: Dictionary
var heat := 0.0
var locked_for := 0.0

var _boosts: Boosts
var _rules: Dictionary = Db.table("player")["heat"]
var _wait := 0.0
var _since_shot := 99.0


func _init(id: String, boosts := Boosts.new()) -> void:
	_boosts = boosts
	stats = Db.row("weapons", id)


func tick(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	_since_shot += delta
	if locked_for > 0.0:
		locked_for = maxf(0.0, locked_for - delta)
		heat = heat_capacity() * locked_for / float(_rules["overheat_lock"])
	elif _since_shot >= float(_rules["cool_delay"]):
		heat = maxf(0.0, heat - float(_rules["cool_per_second"]) * delta)


func try_fire() -> bool:
	if _wait > 0.0 or locked_for > 0.0:
		return false
	_wait = 1.0 / _boosts.raised(float(stats["shots_per_second"]), "fire_rate")
	_since_shot = 0.0
	heat += float(stats["heat_per_shot"])
	if heat >= heat_capacity():
		heat = heat_capacity()
		locked_for = float(_rules["overheat_lock"])
		overheated.emit()
	return true


func heat_capacity() -> float:
	return _boosts.raised(float(_rules["capacity"]), "heat_capacity")
