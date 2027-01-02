class_name Armoury
## The guns the player carries: which ones, what is bolted on, and how they are painted.
## Kept between visits. Nothing leaves the computer.

## The most guns a hero takes along, one for each of the keys 1 to 4.
const CARRIED := 4
const PAINTS: Array[Color] = [Color("2b2d33"), Color("8d929a"), Color("f2ead6"), Color("d9a520"), Color("d9741a"), Color("c43a22"),
	Color("d94f9a"), Color("7a4fd0"), Color("2f6fd0"), Color("2a8f86"), Color("5f8a2c"), Color("7a4a22")]

## Patterns for the paint, drawn in the second colour over the first. The shader knows them by their place here.
const WRAPS: Array[String] = ["Plain and Simple", "Hazard Pay", "Hiding From It", "Race to the Bottom", "Connect the Dots", "Two-Party System",
	"Paper Tiger", "Modern Art", "Mirror, Mirror"]

## Where the choices are kept. The tests use their own file.
static var path := "user://weapons.cfg"
## The ids of the guns taken along, in the order of their keys. Starts with two.
static var carried: Array[String] = []
## Gun id -> slot name -> attachment id. A missing slot is empty.
static var fitted: Dictionary[String, Dictionary] = {}
## Gun id -> main and second colour. A missing gun has its factory paint.
static var painted: Dictionary[String, Array] = {}
## Gun id -> its place in WRAPS. A missing gun has none.
static var wrapped: Dictionary[String, int] = {}
## Hero id -> what they swing. A missing hero swings their own.
static var swung: Dictionary[String, String] = {}


static func ids() -> Array:
	return Db.table("weapons").keys()


static func look(id: String) -> Dictionary:
	return Db.row("gun_looks", id)


static func slots(id: String) -> Array:
	return look(id)["slots"]


## Attachments that fit this slot, by id.
static func options(slot: String) -> Array[String]:
	var found: Array[String] = []
	for id: String in Db.table("attachments"):
		if Db.row("attachments", id)["slot"] == slot:
			found.append(id)
	return found


static func parts(id: String) -> Array[String]:
	var found: Array[String] = []
	for slot: String in slots(id):
		var part: String = fitted.get(id, {}).get(slot, "")
		if part != "":
			found.append(part)
	return found


## An empty part takes the slot's attachment off.
static func fit(id: String, slot: String, part: String) -> void:
	assert(slot in slots(id), "%s has no %s slot" % [id, slot])
	assert(part == "" or Db.row("attachments", part)["slot"] == slot, "%s does not go on the %s" % [part, slot])
	if not fitted.has(id):
		fitted[id] = {}
	fitted[id][slot] = part


static func paint(id: String) -> Array:
	if painted.has(id):
		return painted[id]
	return (look(id).get("paint", []) as Array).map(func(code: String) -> Color: return Color(code))


static func set_paint(id: String, which: int, colour: Color) -> void:
	var both := paint(id).duplicate()
	both[which] = colour
	painted[id] = both


static func factory_paint(id: String) -> void:
	painted.erase(id)
	wrapped.erase(id)


static func wrap(id: String) -> int:
	return wrapped.get(id, 0)


## Puts a gun in a slot. If another slot holds it, the two swap. Past the last gun means the next empty slot.
static func carry(slot: int, id: String) -> void:
	var other := carried.find(id)
	if slot >= carried.size():
		if other < 0 and carried.size() < CARRIED:
			carried.append(id)
		return
	if other >= 0 and other != slot:
		carried[other] = carried[slot]
	carried[slot] = id


static func melee(hero: String) -> String:
	return swung.get(hero, Melee.OWN[hero])


## Anything can be tried at the bench. Only what was found in a crate comes along.
static func drop_locked() -> void:
	var starters: Array = Db.table("player")["weapons"]
	for slot in range(carried.size() - 1, -1, -1):
		if not Finds.owns("gun", carried[slot]):
			var spare := starters.filter(func(id: String) -> bool: return id not in carried)
			if spare.is_empty():
				carried.remove_at(slot)
			else:
				carried[slot] = spare[0]
	for id in fitted:
		for slot: String in fitted[id]:
			if fitted[id][slot] != "" and not Finds.owns("attachment", fitted[id][slot]):
				fitted[id][slot] = ""
	for hero: String in swung.keys():
		if not Finds.owns("melee", swung[hero], hero):
			swung.erase(hero)


## The gun's numbers with its attachments counted in.
static func stats(id: String, with := parts(id)) -> Dictionary:
	var row := Db.row("weapons", id).duplicate()
	row["crit"] = float(row.get("crit", 0.0))
	# How much harder the heavy swing hits with this gun in the other hand.
	row["swing"] = 0.0
	var sums: Dictionary[String, float] = {}
	for part in with:
		var extra := Db.row("attachments", part)
		row["crit"] += float(extra.get("crit", 0.0))
		row["swing"] += float(extra.get("swing", 0.0))
		for stat: String in extra["change"]:
			sums[stat] = sums.get(stat, 0.0) + float(extra["change"][stat])
	for stat in sums:
		if row.has(stat):
			row[stat] = float(row[stat]) * (1.0 + sums[stat])
	if row.has("magazine"):
		row["magazine"] = maxi(1, roundi(row["magazine"]))
	return row


static func reset() -> void:
	carried.assign(Db.table("player")["weapons"])
	fitted.clear()
	painted.clear()
	wrapped.clear()
	swung.clear()


## Anything in the file that this version does not know is dropped.
static func load_saved() -> void:
	reset()
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for slot in CARRIED:
		var id := str(file.get_value("carried", str(slot), carried[slot] if slot < carried.size() else ""))
		if id in ids():
			carry(slot, id)
	for hero: String in Melee.OWN:
		var arm := str(file.get_value("swung", hero, ""))
		if Db.table("melee").has(arm):
			swung[hero] = arm
	for id: String in ids():
		for slot: String in slots(id):
			var part := str(file.get_value("fitted", "%s %s" % [id, slot], ""))
			if part in options(slot):
				fit(id, slot, part)
		var factory := paint(id)
		var pattern: Variant = file.get_value("wrapped", id, 0)
		if pattern is int and pattern > 0 and pattern < WRAPS.size() and not factory.is_empty():
			wrapped[id] = pattern
		for which in factory.size():
			var colour: Variant = file.get_value("painted", "%s %d" % [id, which], false)
			if colour is Color and colour != factory[which]:
				set_paint(id, which, colour)
	drop_locked()


static func save() -> void:
	var file := ConfigFile.new()
	for hero in swung:
		file.set_value("swung", hero, swung[hero])
	for slot in carried.size():
		file.set_value("carried", str(slot), carried[slot])
	for id in fitted:
		for slot: String in fitted[id]:
			file.set_value("fitted", "%s %s" % [id, slot], fitted[id][slot])
	for id in painted:
		for which in painted[id].size():
			file.set_value("painted", "%s %d" % [id, which], painted[id][which])
	for id in wrapped:
		file.set_value("wrapped", id, wrapped[id])
	file.save(path)
