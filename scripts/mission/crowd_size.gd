class_name CrowdSize
## How many zombies this computer gets, and what each one is then worth.
## Missions say how many are alive at their fullest. The setting replaces that number and the rest scales along.

const LEAST := 40
const MOST := 300
## The crowd every mission number was balanced for.
const PLANNED := 62.0
## How much of a bigger crowd is taken back from a zombie's health and its pay. 1 would keep the total the same.
static var tough_power := 0.0
static var pay_power := 0.0
static var harm_power := 0.0

## Lowered by Atmosphere while the computer cannot keep up.
static var eased := 1.0


## The most zombies alive at once, before the mission has its say.
static func most() -> int:
	return clampi(roundi(Settings.crowd * eased), LEAST, MOST)


static func scaled(planned: int) -> int:
	return roundi(planned * most() / PLANNED)


## Smaller crowds are a little tougher, so that a weak computer does not mean an easy game.
static func toughness() -> float:
	return pow(PLANNED / most(), tough_power)


## What a kill pays, against the pay in the mission data. Levels come at the same pace in any crowd.
static func pay() -> float:
	return pow(PLANNED / most(), pay_power)


static func harm() -> float:
	return pow(PLANNED / most(), harm_power)
