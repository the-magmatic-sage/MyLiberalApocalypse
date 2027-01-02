class_name Skill
extends RefCounted
## One of the hero's three skills: a button, a cooldown, and one of nine kinds.
## `row` comes from data/characters.json. `act` in it names the move the body makes, for looks only.

## A rush cannot be hit for this much longer than it lasts.
const RUSH_SAFE := 0.1

var row: Dictionary
var wait := 0.0

var _hero: Player
## Seconds left of a skill that lasts.
var _left := 0.0
var _pulses := 0
var _pulse_wait := 0.0
## Where a fire burns, for the kinds that stay in one place.
var _place := Vector2.ZERO


func _init(hero: Player, numbers: Dictionary) -> void:
	_hero = hero
	row = numbers


func tick(delta: float) -> void:
	wait = maxf(0.0, wait - delta)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_end()
	if _pulses > 0:
		_pulse_wait -= delta
		if _pulse_wait <= 0.0:
			_pulse()


## How much of a skill that lasts is left: 1 as it starts, 0 when it is not running.
func share_left() -> float:
	if row["kind"] == "burn":
		return _pulses / float(row["pulses"])
	return maxf(0.0, _left) / float(row["seconds"]) if row.has("seconds") else 0.0


func use() -> bool:
	if wait > 0.0 or (row["kind"] == "rush" and not _hero.can_rush()):
		return false
	wait = float(row["wait"])
	_left = float(row.get("seconds", 0.0))
	_add_bonuses(1.0)
	var at := _hero.flat()
	if row["kind"] not in ["blast", "burn"]:
		_act()
	match row["kind"]:
		"blast":
			_pulses = int(row["pulses"])
			_pulse()
		"burn":
			_act()
			_pulses = int(row["pulses"])
			var reach := float(row["reach"])
			_place = at + _hero.aim * _hero.swarm.nav.shot_length(at, _hero.aim, reach) if reach > 0.0 else Vector2.INF
			_pulse()
		"rush":
			_hero.rush(_hero.aim, float(row["distance"]), float(row["time"]), row)
			_hero.protect(float(row["time"]) + RUSH_SAFE)
			_hero.skill_shown.emit(self, at, _radius())
		"shot":
			_shoot()
		"throw":
			_hero.lobbed.emit(_hero.muzzle(), _hero.aim, row)
			_hero.skill_shown.emit(self, at, 1.0)
		"pull":
			_hero.swarm.damage_arc(at, _hero.aim, 360.0, _radius(), _hero.rolled(float(row["damage"])), 0.0)
			_hero.swarm.pull(at, _radius(), float(row["gap"]))
			_hero.swarm.stun(at, _radius(), float(row["stun"]))
			_hero.skill_shown.emit(self, at, _radius())
		"freeze":
			_hero.swarm.stun(at, _radius(), _left)
			_hero.skill_shown.emit(self, at, _radius())
		"buff":
			_hero.heal(float(row.get("heal", 0.0)))
			if row.get("refill", false):
				for weapon in _hero.weapons:
					weapon.refill()
			_hero.skill_shown.emit(self, at, 2.0)
		"summon":
			for companion in _hero.companions:
				companion.active = true
			_hero.skill_shown.emit(self, at, 2.0)
	return true


## One blow of a blast, or one lick of a fire.
func _pulse() -> void:
	_pulses -= 1
	_pulse_wait = float(row.get("every", 0.0))
	var burns: bool = row["kind"] == "burn"
	var at := _place if burns and _place.is_finite() else _hero.flat()
	if not burns:
		_act()
	_hero.swarm.damage_arc(at, _hero.aim, float(row.get("arc_degrees", 360.0)), _radius(),
		_hero.boosts.raised(float(row["damage"]), "damage"), float(row["knockback"]))
	if burns:
		_hero.flared.emit(at, Vector2.ZERO if _place.is_finite() else _hero.aim, _radius())
	_hero.skill_shown.emit(self, at, _radius() if not burns or _place.is_finite() else 0.0)


## Big shots that leave the gun in hand without using its rounds or heat.
func _shoot() -> void:
	var shots := int(row["shots"])
	var wide := deg_to_rad(float(row["spread_degrees"]))
	var ends := PackedVector2Array()
	for i in shots:
		var direction := _hero.aim.rotated(wide * (i / float(shots - 1) - 0.5) if shots > 1 else 0.0)
		ends.append(_hero.swarm.damage_ray(_hero.flat(), direction, float(row["range"]), _hero.rolled(float(row["damage"])),
			float(row["knockback"]), int(row["pierce"])))
	_hero.figure.kick()
	_hero.shot.emit(ends)
	_hero.skill_shown.emit(self, _hero.flat(), 1.0)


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


func _act() -> void:
	if _hero.figure.has_method("act"):
		_hero.figure.call("act", row["act"])


## Some heroes eat after so many kills. Returns what it healed.
static func meal(hero: Player, kills: int) -> int:
	var row_of_it: Dictionary = hero.character.get("meal", {})
	if row_of_it.is_empty() or kills % int(row_of_it["kills"]) != 0:
		return 0
	hero.heal(float(row_of_it["heal"]))
	return int(row_of_it["heal"])
