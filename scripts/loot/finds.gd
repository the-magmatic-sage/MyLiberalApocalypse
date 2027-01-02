class_name Finds
## What the crates hold: everything for the bench that the hero does not own yet, then Aura Coins.
## `Progress` keeps what was found. The two starter guns and each hero's own melee weapon are free.

## How often each kind turns up, against the others that are left.
const ODDS: Dictionary[String, float] = {"gun": 45.0, "attachment": 35.0, "melee": 20.0}
## As many more of the same kind lie in the same crate, and go to the bench.
const MORE: Dictionary[String, int] = {"gun": 2, "attachment": 0, "melee": 1}
## The very first crate always holds one of these: easy to use, with a magazine and slots to fill.
const FIRST: Array[String] = ["smg", "shotgun", "carbine"]
## Once there is nothing left to find.
const COINS := 25


class Find:
	var kind := ""
	var id := ""
	## The gun it goes onto, for an attachment. Empty: it waits at the bench.
	var onto := ""
	## What else was in the crate. It goes to the bench.
	var more: Array[String] = []

	func _init(what: String, which := "", gun := "") -> void:
		kind = what
		id = which
		onto = gun


static func all(kind: String) -> Array[String]:
	var found: Array[String] = []
	match kind:
		"gun":
			found.assign(Armoury.ids())
		"attachment":
			found.assign(Db.table("attachments").keys())
		"melee":
			found.assign(Melee.ids())
	return found


## `hero` only matters for melee weapons: each hero starts with one.
static func owns(kind: String, id: String, hero := "") -> bool:
	if kind == "gun" and id in Db.table("player")["weapons"]:
		return true
	return (kind == "melee" and Melee.OWN.get(hero, "") == id) or Progress.owns(kind, id)


static func missing(kind: String, hero: String) -> Array[String]:
	return all(kind).filter(func(id: String) -> bool: return not owns(kind, id, hero))


## The contents of a run's crates, in order, no two the same.
## Deciding them before the fight means their models can be made then too.
static func plan(amount: int, hero: String, rng: RandomNumberGenerator) -> Array[Find]:
	var left: Dictionary[String, Array] = {}
	for kind in ODDS:
		left[kind] = missing(kind, hero)
	var carried := Armoury.carried.duplicate()
	var filled: Array[String] = []
	var finds: Array[Find] = []
	for i in amount:
		var kinds := ODDS.keys().filter(func(one: String) -> bool: return not left[one].is_empty())
		if kinds.is_empty():
			finds.append(Find.new("coins"))
			continue
		var kind: String = kinds[rng.rand_weighted(PackedFloat32Array(kinds.map(func(one: String) -> float: return ODDS[one])))]
		var from: Array = left[kind]
		if left["gun"].size() == Armoury.ids().size() - Db.table("player")["weapons"].size():
			kind = "gun"
			from = FIRST
		var find := Find.new(kind, from[rng.randi() % from.size()])
		left[kind].erase(find.id)
		for n in MORE[kind]:
			var other := _relative(kind, find.id, left[kind], rng)
			if other != "":
				find.more.append(other)
				left[kind].erase(other)
		if kind == "gun":
			var slot := spare_slot(carried)
			if slot == carried.size():
				carried.append(find.id)
			elif slot >= 0:
				carried[slot] = find.id
		elif kind == "attachment":
			find.onto = _taker(find.id, carried, filled)
		finds.append(find)
	return finds


## Another one to go with it, of the same class of gun if there is one left.
static func _relative(kind: String, id: String, left: Array, rng: RandomNumberGenerator) -> String:
	var close := left.filter(func(other: String) -> bool: return Armoury.look(other)["class"] == Armoury.look(id)["class"]) if kind == "gun" else []
	var from: Array = left if close.is_empty() else close
	return from[rng.randi() % from.size()] if not from.is_empty() else ""


## Where a new gun goes: the next empty slot, then in place of a starter gun, the one in hand first.
## Guns the player chose are never taken away: -1.
static func spare_slot(carried: Array[String], in_hand := 0) -> int:
	if carried.size() < Armoury.CARRIED:
		return carried.size()
	for slot: int in [in_hand] + range(carried.size()):
		if carried[slot] in Db.table("player")["weapons"]:
			return slot
	return -1


## A carried gun with the right slot still empty.
static func _taker(part: String, carried: Array[String], filled: Array[String]) -> String:
	var slot: String = Db.row("attachments", part)["slot"]
	for gun in carried:
		var place := "%s %s" % [gun, slot]
		if slot in Armoury.slots(gun) and Armoury.fitted.get(gun, {}).get(slot, "") == "" and place not in filled:
			filled.append(place)
			return gun
	return ""


static func title(find: Find) -> String:
	match find.kind:
		"gun":
			return Db.row("weapons", find.id)["name"]
		"attachment":
			return Db.row("attachments", find.id)["name"]
		"melee":
			return Melee.title(find.id)
	return "%d Aura Coins" % COINS


## What it is, in plain words.
static func about(find: Find) -> String:
	match find.kind:
		"gun":
			return Armoury.look(find.id)["kind"]
		"attachment":
			return Db.row("attachments", find.id)["kind"]
		"melee":
			return Melee.row(find.id)["joke"]
	return "You own every weapon already. Take the coins."
