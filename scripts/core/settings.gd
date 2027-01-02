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
## The little numbers over a zombie that is hit, and the health bars of the wounded.
static var hit_numbers := true
static var radar := true

## What a computer has to work for. See PRESETS.
static var crowd := 150  # The most zombies alive at once
static var sharpness := 1.0  # Size of the 3D picture against the screen. Menus and text are always sharp.
static var effects := true  # Bloom, mist and the reflection in the pond
static var smooth := false  # Smooth edges
## Let the game switch things off by itself while it runs too slowly.
static var ease_off := true

const PRESETS: Dictionary[String, Dictionary] = {
	"SLOW PC": {"crowd": 80, "sharpness": 0.7, "effects": false, "smooth": false},
	"NORMAL": {"crowd": 150, "sharpness": 1.0, "effects": true, "smooth": false},
	"FAST PC": {"crowd": 250, "sharpness": 1.0, "effects": true, "smooth": true},
}
const LEAST_SHARP := 0.5


static func load_saved() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for bus in BUSES:
			volume[bus] = clampf(float(file.get_value("volume", bus, volume[bus])), 0.0, 1.0)
		shake = clampf(float(file.get_value("view", "shake", shake)), 0.0, 1.0)
		flashes = bool(file.get_value("view", "flashes", flashes))
		gore = clampi(int(file.get_value("view", "gore", gore)), 0, Blood.size() - 1) as Blood
		show_speed = bool(file.get_value("view", "show_speed", show_speed))
		hit_numbers = bool(file.get_value("view", "hit_numbers", hit_numbers))
		radar = bool(file.get_value("view", "radar", radar))
		crowd = clampi(int(file.get_value("computer", "crowd", crowd)), CrowdSize.LEAST, CrowdSize.MOST)
		sharpness = clampf(float(file.get_value("computer", "sharpness", sharpness)), LEAST_SHARP, 1.0)
		effects = bool(file.get_value("computer", "effects", effects))
		smooth = bool(file.get_value("computer", "smooth", smooth))
		ease_off = bool(file.get_value("computer", "ease_off", ease_off))
	apply()


static func save() -> void:
	var file := ConfigFile.new()
	for bus in BUSES:
		file.set_value("volume", bus, volume[bus])
	file.set_value("view", "shake", shake)
	file.set_value("view", "flashes", flashes)
	file.set_value("view", "gore", gore)
	file.set_value("view", "show_speed", show_speed)
	file.set_value("view", "hit_numbers", hit_numbers)
	file.set_value("view", "radar", radar)
	file.set_value("computer", "crowd", crowd)
	file.set_value("computer", "sharpness", sharpness)
	file.set_value("computer", "effects", effects)
	file.set_value("computer", "smooth", smooth)
	file.set_value("computer", "ease_off", ease_off)
	file.save(PATH)


static func use_preset(id: String) -> void:
	var row := PRESETS[id]
	crowd = row["crowd"]
	sharpness = row["sharpness"]
	effects = row["effects"]
	smooth = row["smooth"]


## The preset these settings belong to, or "" for the player's own mix.
static func preset() -> String:
	for id in PRESETS:
		var row := PRESETS[id]
		if crowd == row["crowd"] and is_equal_approx(sharpness, row["sharpness"]) and effects == row["effects"] and smooth == row["smooth"]:
			return id
	return ""


static func set_volume(bus: String, share: float) -> void:
	volume[bus] = clampf(share, 0.0, 1.0)
	apply()


## Buses that are not in the game yet are skipped.
static func apply() -> void:
	for bus in BUSES:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			AudioServer.set_bus_volume_linear(index, volume[bus])
