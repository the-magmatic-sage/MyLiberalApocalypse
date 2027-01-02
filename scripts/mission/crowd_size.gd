class_name CrowdSize
## How many zombies this computer gets, and what each one is then worth.
## Missions say how many are alive at their fullest. The setting replaces that number and the rest scales along.

const LEAST := 40
const MOST := 300
## The crowd every mission number was balanced for.
const PLANNED := 62.0
## How much of the change in size each zombie makes up for: 0 would be nothing, 1 all of it.
## Found with tools/playbot, which should die about as often in every crowd.
const TOUGHER := 0.35
const HURTS_MORE := 0.8
const PAYS_MORE := 0.7

## Lowered by Atmosphere while the computer cannot keep up.
static var eased := 1.0


## The most zombies alive at once, before the mission has its say.
static func most() -> int:
	return clampi(roundi(Settings.crowd * eased), LEAST, MOST)


## Never more than the setting: that is the most this computer was said to manage.
static func scaled(planned: int) -> int:
	return mini(roundi(planned * most() / PLANNED), most())


## Smaller crowds are a little tougher, so that a weak computer does not mean an easy game.
static func toughness() -> float:
	return pow(PLANNED / most(), TOUGHER)


## What a kill pays, against the pay in the mission data. Levels come at the same pace in any crowd.
static func pay() -> float:
	return minf(2.0, pow(PLANNED / most(), PAYS_MORE))


## How hard its touch is, against the mission data. Bosses always hit as hard as they are meant to.
static func harm() -> float:
	return pow(PLANNED / most(), HURTS_MORE)
