class_name CreditsScreen
extends GameScreen
## Scrolling credits. Keep this in step with CREDITS_AND_DISCLOSURES.md. Never show a link here.

const SPEED := 70.0
const PARTS: Array = [
	["A GAME BY", "Engelbert"],
	["CROWD MODEL", "Zombie crowd and citizens based on \"Zombie\" by pxltiger (Sketchfab),\nlicensed under CC BY 4.0. Changed by us."],
	["GUN MODELS", "Guns based on \"Weapon Pack\" by OBUR Games (Sketchfab),\nlicensed under CC BY 4.0. Changed by us."],
	["MELEE MODELS", "Based on \"Melee Weapons Pack\" by MadeByYeshe, \"PSX Melee Pack\" by IIShazlyII,\n\"Retro / PSX-like Horror Melee Weapons Pack\" by turnip_liker and \"Egyptian Weapons\"\nby Kelisei Ventura (Sketchfab), licensed under CC BY 4.0. Changed by us."],
	["PROPS", "Based on \"Old | Street | Fences | Pack\" by Erroratten, \"Post-Apocalyptic objects\" by sam,\n\"PS1 Style objects pack\" by AlbertPP, \"Street Objects Pack 2 [Revamped]\" by Paul Cheeseburger\n(after \"Street Asset Pack\" by vmatthew), \"Compass\" by Balen96, \"Leather journal\" by Jeant_220\nand \"Map with compass\" by denoises (Sketchfab), licensed under CC BY 4.0. Rebuilt by us."],
	["VEHICLES", "Based on \"Generic passenger car pack\" and \"Generic civil service vehicles pack\" by Comrade1280\nand \"Two-Wheeler Vehicles Pack Low-Poly\" by SymetrikGames (Sketchfab),\nlicensed under CC BY 4.0. Rebuilt by us."],
	["HOUSES AND GARDENS", "Based on \"Garden Tools Pack\" by gozdemrl, \"Free Pack - Stylized Grass\" by PolyOne Studio,\n\"Low Poly Stylized Plants Pack Free\" by Red_Ilya, \"Realistic fir trees pack\" by LOLIPOP\nand \"US town suburb\" by FUD-UJEP (Sketchfab), licensed under CC BY 4.0. Rebuilt by us."],
	["CITY", "Based on \"Houston, Texas, USA\" and \"New York (Brooklyn, Lower Manhattan), USA\" by jack.simmons,\n\"Apocalyptic City\" by ruslans3d and \"Postwar City - Exterior Scene\" by Aurélien Martel (Sketchfab),\nlicensed under CC BY 4.0. Rebuilt by us."],
	["WALLS, ROOFS AND WOOD", "Made from surfaces photographed by Rob Tuytel, Dimitrios Savva, Rico Cilliers\nand colormass for Poly Haven, in the public domain (CC0). Changed by us."],
	["MUSIC", "Original, written for this game.\nInstruments: FluidR3 GM, copyright 2000-2002, 2008 Frank Wen, MIT licence"],
	["GUN AND IMPACT SOUNDS", "Cut and layered by us from recordings in the public domain (CC0) on Freesound, by\nFilmmakersManual, _Linus_Sebastian, qubodup, Kodack, Clutvh, MATRIXXX_, unfa, brianhanson2nd,\nmorganpurkis, TampaJoey, Dredile, sentryx86, rammbostein, JohnDelayniKIng, j1987,\ndustboxednorth, leo153, bellick and RoyalRose"],
	["FONTS", "Passion One, by Fontstage\nBarlow Condensed, by The Barlow Project Authors\nVollkorn, by The Vollkorn Project Authors\nAll under the SIL Open Font License 1.1"],
	["MADE WITH AI", "Code, models, music, menus and tests: Claude\nProject brief: a Google AI tool"],
	["ENGINE", "Godot Engine"],
]
const LAST := "No real people, parties or armadillos were used in this game.\nEvery resemblance is a coincidence, and it should apologise."

var _roll := VBoxContainer.new()
var _offset := 0.0


func _build() -> void:
	layer = 3
	root.add_child(Look.shade(Color(Look.INK, 0.97)))
	root.add_child(_roll)
	_roll.anchor_right = 1.0
	_roll.add_theme_constant_override("separation", 10)
	_roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add("MY LIBERAL APOCALYPSE", 110, Look.PAPER, Look.LOUD)
	for part: Array in PARTS:
		_add(part[0], 36, Look.TAPE, Look.SLANT, 70)
		_add(part[1], 46, Look.PAPER)
	_add(Engine.get_license_text(), 26, Look.MUTED)
	var used := PackedStringArray()
	for part: Dictionary in Engine.get_copyright_info():
		if part["name"] != "Godot Engine":
			used.append(part["name"])
	_add("Godot itself is built with:\n" + ", ".join(used), 24, Look.MUTED, Look.PLAIN, 30)
	_add(LAST, 46, Look.PAPER, Look.SLANT, 90)
	first = menu([["BACK", leave]], Vector2(0, 1), Vector2(60, -130), 220, 48)


func open() -> void:
	super()
	_offset = 0.0


func leave() -> void:
	close()
	closed.emit()


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	_offset += delta * SPEED * (6.0 if Input.is_action_pressed("ui_down") else 1.0)
	_roll.position.y = root.size.y * 0.35 - _offset
	if _roll.position.y + _roll.size.y < root.size.y * 0.5:
		_offset = root.size.y * 0.35 + _roll.size.y - root.size.y * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if is_ready() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		leave()


func _add(text: String, size: int, colour: Color, font := Look.PLAIN, gap := 0) -> void:
	var label := Look.label(size, colour, font, HORIZONTAL_ALIGNMENT_CENTER)
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if gap > 0:
		var space := Control.new()
		space.custom_minimum_size.y = gap
		_roll.add_child(space)
	var side := MarginContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("margin_left", 300)
	side.add_theme_constant_override("margin_right", 300)
	side.add_child(label)
	_roll.add_child(side)
