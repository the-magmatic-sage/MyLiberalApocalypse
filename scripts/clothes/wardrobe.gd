class_name Wardrobe
## What every hero wears. Clothes change looks only, never numbers. Mall clothes are bought once and worn by
## anyone. Things in a locker (data/lockers.json) have a "hero" and fit nobody else.

const SLOTS: Array[String] = ["head", "face", "top", "legs", "back", "waist", "aura"]
## Only lockers hold these: a colour for the hero's own work clothes, and one for the hair.
const LOCKER_SLOTS: Array[String] = ["uniform", "hair"]

## Tests point this somewhere else.
static var path := "user://wardrobe.cfg"
## Hero, then slot, then the piece. An empty slot is left out.
static var worn: Dictionary = {}
static var _loaded := false


static func row(id: String) -> Dictionary:
	return Db.table("mall")["clothes"].get(id, Db.table("lockers")["things"].get(id, {}))


static func in_store(slot: String) -> Array[String]:
	var found: Array[String] = []
	for id: String in Db.table("mall")["clothes"]:
		if row(id)["slot"] == slot:
			found.append(id)
	return found


## One page of a hero's locker: "uniform", "hair", or "own" for the things to put on.
static func in_locker(hero: String, page: String) -> Array[String]:
	var found: Array[String] = []
	for id: String in Db.table("lockers")["things"]:
		var slot: String = row(id)["slot"]
		if row(id)["hero"] == hero and page == (slot if slot in LOCKER_SLOTS else "own"):
			found.append(id)
	return found


static func fits(hero: String, id: String) -> bool:
	return row(id).get("hero", hero) == hero


static func owns(id: String) -> bool:
	return Progress.owns("clothes", id)


static func outfit(hero: String) -> Dictionary:
	if not _loaded:
		load_saved()
	return worn.get(hero, {})


static func wears(hero: String, id: String) -> bool:
	return outfit(hero).get(row(id)["slot"], "") == id


static func put_on(hero: String, id: String) -> void:
	assert(owns(id), "%s is not bought yet" % id)
	assert(fits(hero, id), "%s does not fit %s" % [id, hero])
	var outfit_now := outfit(hero).duplicate()
	outfit_now[row(id)["slot"]] = id
	worn[hero] = outfit_now
	save()


static func take_off(hero: String, slot: String) -> void:
	var outfit_now := outfit(hero).duplicate()
	outfit_now.erase(slot)
	worn[hero] = outfit_now
	save()


static func reset() -> void:
	worn.clear()
	_loaded = true


## Anything this version does not know, or that is not owned, is dropped.
static func load_saved() -> void:
	reset()
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for hero: String in Db.table("characters"):
		for slot: String in SLOTS + LOCKER_SLOTS:
			var id := str(file.get_value(hero, slot, ""))
			if row(id).get("slot", "") == slot and owns(id) and fits(hero, id):
				worn.get_or_add(hero, {})[slot] = id


static func save() -> void:
	var file := ConfigFile.new()
	for hero: String in worn:
		for slot: String in worn[hero]:
			file.set_value(hero, slot, worn[hero][slot])
	file.save(path)
