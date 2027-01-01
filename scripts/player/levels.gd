class_name Levels
extends RefCounted
## Brain Cells, levels, and the choice of Gains at each level-up.

## One card in the choice. An empty `id` is the heal offered when nothing is left to learn.
class Offer:
	var id := ""
	var rarity := "mid"
	var amount := 0.0
	var next_level := 0


var level := 1
var cells := 0
var waiting := 0
var rerolls := 0
## Gain id to level, in the order they were picked.
var owned: Dictionary[String, int] = {}

var _boosts: Boosts
## Stats this character is offered twice as often.
var _favours: Array
var _rules: Dictionary = Db.table("boosts")["rules"]
var _rows: Dictionary = Db.table("boosts")["boosts"]
var _xp: Dictionary = Db.table("player")["xp"]
var _rng := RandomNumberGenerator.new()


func _init(boosts: Boosts, seed_value := 0, favours: Array = []) -> void:
	_boosts = boosts
	_favours = favours
	rerolls = int(_rules["rerolls"])
	if seed_value != 0:
		_rng.seed = seed_value


func needed() -> int:
	return int(_xp["base"]) + int(_xp["per_level"]) * level


func add_cells(amount: int) -> void:
	cells += amount
	while cells >= needed():
		cells -= needed()
		level += 1
		waiting += 1


func offers() -> Array[Offer]:
	var ids: Array[String] = []
	for id: String in _rows:
		var has_room := owned.has(id) or owned.size() < int(_rules["slots"])
		if has_room and owned.get(id, 0) < int(_rules["max_level"]):
			ids.append(id)
	var result: Array[Offer] = []
	while not ids.is_empty() and result.size() < int(_rules["choices"]):
		var offer := Offer.new()
		offer.id = ids.pop_at(_pick(ids))
		offer.rarity = _roll_rarity()
		offer.amount = float(_rows[offer.id]["per_level"]) * float(_rules["rarities"][offer.rarity]["power"])
		offer.next_level = owned.get(offer.id, 0) + 1
		result.append(offer)
	if result.is_empty():
		result.append(Offer.new())
	return result


func reroll() -> bool:
	if rerolls <= 0:
		return false
	rerolls -= 1
	return true


func take(offer: Offer) -> void:
	waiting -= 1
	if offer.id == "":
		return
	owned[offer.id] = offer.next_level
	_boosts.add(_rows[offer.id]["stat"], offer.amount)


func _pick(ids: Array[String]) -> int:
	var weights := PackedFloat32Array()
	for id in ids:
		weights.append(2.0 if _favours.has(_rows[id]["stat"]) else 1.0)
	return _rng.rand_weighted(weights)


## Luck makes the better rarities more likely.
func _roll_rarity() -> String:
	var rarities: Dictionary = _rules["rarities"]
	var weights := PackedFloat32Array()
	for id: String in rarities:
		var weight := float(rarities[id]["weight"])
		weights.append(weight if id == "mid" else _boosts.raised(weight, "luck"))
	return rarities.keys()[_rng.rand_weighted(weights)]
