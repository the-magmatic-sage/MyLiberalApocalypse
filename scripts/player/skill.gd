class_name Skill
extends RefCounted
## The hero's own active skill: one button, one cooldown, one of four kinds.

var row: Dictionary
var wait := 0.0

var _hero: Player
## Seconds left of a skill that lasts.
var _left := 0.0
var _pulses := 0
var _pulse_wait := 0.0


func _init(hero: Player) -> void:
	_hero = hero
	row = hero.character["skill"]


func tick(delta: float) -> void:
	wait = maxf(0.0, wait - delta)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_end()
	if _pulses > 0:
		_pulse_wait -= delta
		if _pulse_wait <= 0.0:
			_blast()


func use() -> bool:
	if wait > 0.0:
		return false
	wait = float(row["wait"])
	_left = float(row.get("seconds", 0.0))
	_add_bonuses(1.0)
	match row["kind"]:
		"blast":
			_pulses = int(row["pulses"])
			_blast()
		"freeze":
			_hero.swarm.stun(_hero.flat(), _radius(), _left)
			_hero.skill_shown.emit(_radius())
		"buff":
			_hero.heal(float(row.get("heal", 0.0)))
			_hero.skill_shown.emit(2.0)
		"summon":
			for companion in _hero.companions:
				companion.active = true
			_hero.skill_shown.emit(2.0)
	return true


func _blast() -> void:
	_pulses -= 1
	_pulse_wait = float(row.get("every", 0.0))
	_hero.swarm.damage_arc(_hero.flat(), _hero.aim, 360.0, _radius(),
		_hero.boosts.raised(float(row["damage"]), "damage"), float(row["knockback"]))
	_hero.skill_shown.emit(_radius())


func _end() -> void:
	_add_bonuses(-1.0)
	if row["kind"] == "summon":
		for companion in _hero.companions:
			companion.active = false


## Any skill that lasts can also raise stats until it ends.
func _add_bonuses(direction: float) -> void:
	var bonuses: Dictionary = row.get("bonuses", {})
	for stat: String in bonuses:
		_hero.boosts.add(stat, float(bonuses[stat]) * direction)


func _radius() -> float:
	return _hero.boosts.raised(float(row["radius"]), "area")


## Some heroes eat after so many kills. Returns what it healed.
static func meal(hero: Player, kills: int) -> int:
	var row_of_it: Dictionary = hero.character.get("meal", {})
	if row_of_it.is_empty() or kills % int(row_of_it["kills"]) != 0:
		return 0
	hero.heal(float(row_of_it["heal"]))
	return int(row_of_it["heal"])
