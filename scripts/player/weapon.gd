class_name Weapon
extends RefCounted
## Fire timing for one weapon. Tools run hot and jam; guns have a magazine and reload. Spare rounds never run out.

signal overheated
## Reloading began, or ended with the gun ready. A gun loaded one round at a time also tells each round.
signal reload_started
signal round_loaded
signal reload_done

var id: String
var stats: Dictionary
var heat := 0.0
var locked_for := 0.0
var rounds := 0
## Seconds left of the reload, or of this one round. Zero when not reloading.
var reload_left := 0.0

var _boosts: Boosts
var _rules: Dictionary = Db.table("player")["heat"]
var _wait := 0.0
var _since_shot := 99.0
var _from_empty := false


func _init(weapon_id: String, boosts := Boosts.new(), parts := Armoury.parts(weapon_id)) -> void:
	_boosts = boosts
	id = weapon_id
	stats = Armoury.stats(id, parts)
	rounds = magazine()


## `held` is false for the gun on the hero's back: it cools, but nobody reloads it.
func tick(delta: float, held := true) -> void:
	_wait = maxf(0.0, _wait - delta)
	_since_shot += delta
	if has_magazine():
		if held:
			_tick_reload(delta)
		return
	if locked_for > 0.0:
		locked_for = maxf(0.0, locked_for - delta)
		heat = heat_capacity() * locked_for / float(_rules["overheat_lock"])
	elif _since_shot >= float(_rules["cool_delay"]):
		heat = maxf(0.0, heat - float(_rules["cool_per_second"]) * delta)


func try_fire() -> bool:
	if _wait > 0.0 or locked_for > 0.0:
		return false
	if has_magazine():
		if rounds <= 0 or (reload_left > 0.0 and not loads_each()):
			return false
		# A round in the gun beats the round in the hand.
		cancel_reload()
		rounds -= 1
	_wait = 1.0 / _boosts.raised(float(stats["shots_per_second"]), "fire_rate")
	_since_shot = 0.0
	if not has_magazine():
		heat += float(stats["heat_per_shot"])
		if heat >= heat_capacity():
			heat = heat_capacity()
			locked_for = float(_rules["overheat_lock"])
			overheated.emit()
	return true


func has_magazine() -> bool:
	return stats.has("magazine")


## Shells and grenades go in one by one, and a shot may interrupt them.
func loads_each() -> bool:
	return bool(stats.get("reload_each", false))


## The Gain that keeps tools cool gives guns a bigger magazine, by a third as much. Any more and
## the fast guns outgrow the limit on the strongest build.
func magazine() -> int:
	return roundi(float(stats.get("magazine", 0)) * (1.0 + _boosts.bonus("heat_capacity") / 3.0))


func reload() -> bool:
	if not has_magazine() or reload_left > 0.0 or rounds >= magazine():
		return false
	_from_empty = rounds == 0
	reload_left = float(stats["reload"])
	reload_started.emit()
	return true


## Full and cool at once, without the reload.
func refill() -> void:
	cancel_reload()
	rounds = magazine()
	heat = 0.0
	locked_for = 0.0


func cancel_reload() -> void:
	reload_left = 0.0


func is_reloading() -> bool:
	return reload_left > 0.0


## From 0 to 1 through the reload, or through this one round.
func reload_share() -> float:
	return 1.0 - reload_left / float(stats["reload"]) if is_reloading() else 0.0


## Whether the gun was empty, so the first round has to be racked in.
func from_empty() -> bool:
	return _from_empty


func heat_capacity() -> float:
	return _boosts.raised(float(_rules["capacity"]), "heat_capacity")


func _tick_reload(delta: float) -> void:
	if not is_reloading():
		# The last shot finishes first.
		if rounds == 0 and _wait <= 0.0:
			reload()
		return
	reload_left = maxf(0.0, reload_left - delta)
	if reload_left > 0.0:
		return
	if not loads_each():
		rounds = magazine()
		reload_done.emit()
		return
	rounds += 1
	round_loaded.emit()
	if rounds < magazine():
		reload_left = float(stats["reload"])
	else:
		reload_done.emit()
