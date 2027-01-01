class_name Settings
## The player's options, kept between visits. Nothing leaves the computer.

## Blood and torn limbs: dark red, green slime, or none, when zombies pop like toys.
enum Blood { RED, SLIME, OFF }

const PATH := "user://settings.cfg"
const BUSES: Array[String] = ["Master", "Music", "Ambience", "Sfx", "Voice"]

static var volume: Dictionary[String, float] = {"Master": 1.0, "Music": 0.8, "Ambience": 0.8, "Sfx": 1.0, "Voice": 1.0}
static var shake := 1.0
static var flashes := true
static var gore := Blood.RED
static var show_speed := false


static func load_saved() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for bus in BUSES:
			volume[bus] = clampf(float(file.get_value("volume", bus, volume[bus])), 0.0, 1.0)
		shake = clampf(float(file.get_value("view", "shake", shake)), 0.0, 1.0)
		flashes = bool(file.get_value("view", "flashes", flashes))
		gore = clampi(int(file.get_value("view", "gore", gore)), 0, Blood.size() - 1) as Blood
		show_speed = bool(file.get_value("view", "show_speed", show_speed))
	apply()


static func save() -> void:
	var file := ConfigFile.new()
	for bus in BUSES:
		file.set_value("volume", bus, volume[bus])
	file.set_value("view", "shake", shake)
	file.set_value("view", "flashes", flashes)
	file.set_value("view", "gore", gore)
	file.set_value("view", "show_speed", show_speed)
	file.save(PATH)


static func set_volume(bus: String, share: float) -> void:
	volume[bus] = clampf(share, 0.0, 1.0)
	apply()


## Buses that are not in the game yet are skipped.
static func apply() -> void:
	for bus in BUSES:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			AudioServer.set_bus_volume_linear(index, volume[bus])
