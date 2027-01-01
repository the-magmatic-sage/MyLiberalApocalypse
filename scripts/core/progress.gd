class_name Progress
## What the player keeps between runs: Aura Coins, and everything unlocked. Nothing leaves the computer.
## The one owner of this file. Weapon chests, the mall and later rewards all go through here.

## Tests point this somewhere else.
static var path := "user://progress.cfg"
static var coins := 0
## Every unlock, as "kind id": "clothes cowboy_hat", "gun smg".
static var _owned: Dictionary[String, bool] = {}
static var _loaded := false


static func owns(kind: String, id: String) -> bool:
	_load()
	return _owned.has("%s %s" % [kind, id])


## True if it was new.
static func unlock(kind: String, id: String) -> bool:
	if owns(kind, id):
		return false
	_owned["%s %s" % [kind, id]] = true
	save()
	return true


static func wealth() -> int:
	_load()
	return coins


static func earn(amount: int) -> void:
	_load()
	coins += maxi(0, amount)
	save()


## Pays for something and unlocks it, or does nothing. True if it went through.
static func buy(kind: String, id: String, price: int) -> bool:
	if owns(kind, id) or price < 0 or coins < price:
		return false
	coins -= price
	return unlock(kind, id)


static func reset() -> void:
	coins = 0
	_owned.clear()
	_loaded = true


static func load_saved() -> void:
	reset()
	var file := ConfigFile.new()
	if file.load(path) != OK:
		coins = int(Db.table("mall")["welcome"])
		return
	coins = maxi(0, int(file.get_value("money", "coins", 0)))
	for entry: Variant in file.get_value("unlocked", "all", []):
		_owned[str(entry)] = true


static func save() -> void:
	var file := ConfigFile.new()
	file.set_value("money", "coins", coins)
	file.set_value("unlocked", "all", _owned.keys())
	file.save(path)


static func _load() -> void:
	if not _loaded:
		load_saved()
