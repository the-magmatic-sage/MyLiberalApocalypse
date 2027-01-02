class_name ReloadMoves
## The choreography of each way to reload: where the left hand goes, and when. Times run from 0 to 1.
## Stations are places on the gun, plus "out" (a magazine clear of its well) and "pouch" (the left hip).

const HANDS := {
	"mag": [[0.0, "left"], [0.12, "mag"], [0.16, "mag"], [0.27, "out"], [0.37, "pouch"], [0.47, "pouch"],
		[0.6, "out"], [0.69, "mag"], [0.73, "mag"], [0.81, "bolt"], [0.9, "bolt"], [1.0, "left"]],
	"belt": [[0.0, "left"], [0.07, "cover"], [0.16, "cover"], [0.25, "mag"], [0.28, "mag"], [0.36, "out"],
		[0.43, "pouch"], [0.5, "pouch"], [0.59, "out"], [0.66, "mag"], [0.7, "mag"], [0.76, "cover"],
		[0.84, "cover"], [0.89, "bolt"], [0.95, "bolt"], [1.0, "left"]],
	"shells": [[0.0, "pouch"], [0.15, "pouch"], [0.6, "load"], [0.78, "load"], [1.0, "pouch"]],
	"cylinder": [[0.0, "pouch"], [0.15, "pouch"], [0.6, "load"], [0.78, "load"], [1.0, "pouch"]],
	"break": [[0.0, "left"], [0.22, "left"], [0.36, "pouch"], [0.44, "pouch"], [0.56, "load"], [0.66, "load"],
		[0.76, "left"], [1.0, "left"]],
	# One thing pushed in from above, and the bolt closed on it: a clip of rounds, or a single big one.
	"clip": [[0.0, "left"], [0.1, "left"], [0.3, "pouch"], [0.38, "pouch"], [0.54, "load"], [0.66, "load"],
		[0.78, "bolt"], [0.88, "bolt"], [1.0, "left"]],
	# A revolver: open, empty, six in one push, closed.
	"speed": [[0.0, "left"], [0.16, "left"], [0.34, "pouch"], [0.42, "pouch"], [0.58, "load"], [0.7, "load"],
		[0.84, "left"], [1.0, "left"]],
	"tube": [[0.0, "left"], [0.1, "left"], [0.32, "pouch"], [0.44, "pouch"], [0.64, "load"], [0.76, "load"],
		[0.9, "left"], [1.0, "left"]],
	# The whole thing is new: both hands go down with it and come up again.
	"fresh": [[0.0, "left"], [1.0, "left"]],
}
## Sounds, by the moment they belong to. A "!" in front means only after the gun ran empty.
const SOUNDS := {
	"mag": [[0.15, "mag_out"], [0.68, "mag_in"], [0.83, "!rack"]],
	"belt": [[0.1, "cover_open"], [0.28, "mag_out"], [0.66, "mag_in"], [0.7, "belt"], [0.82, "cover_close"], [0.9, "!rack"]],
	"shells": [[0.66, "shell_in"]],
	"cylinder": [[0.66, "grenade_in"]],
	"break": [[0.06, "break_open"], [0.16, "cases"], [0.6, "shell_in"], [0.8, "break_close"]],
	"clip": [[0.58, "shell_in"], [0.8, "rack"]],
	"speed": [[0.05, "cylinder_open"], [0.16, "cases"], [0.64, "shell_in"], [0.84, "cylinder_close"]],
	"tube": [[0.7, "grenade_in"]],
	"fresh": [[0.55, "equip"]],
}
## While between these times the thing in the left hand can be seen.
const LOOSE := {"shells": [0.1, 0.72], "cylinder": [0.1, 0.72], "break": [0.4, 0.62], "clip": [0.3, 0.62], "speed": [0.34, 0.66], "tube": [0.3, 0.72]}
## Between these times a "fresh" one is not there yet: the last one was thrown or dropped.
const GONE := [0.1, 0.5]
## While between these times the left hand carries the magazine, and before the second pair it is gone.
const MAG := {"mag": [0.16, 0.27, 0.47, 0.69], "belt": [0.28, 0.36, 0.5, 0.66]}
## Wrist from the thing it holds, where the knuckles point, and where the back of the hand faces.
const HOLDS := {
	"left": [Vector3(0.06, -0.04, -0.08), Vector3(-0.45, 0.1, 1), Vector3(0.9, -0.5, 0)],
	"mag": [Vector3(0.06, -0.06, -0.06), Vector3(-0.5, 0.6, 0.6), Vector3(0.9, -0.1, -0.3)],
	"out": [Vector3(0.06, -0.06, -0.06), Vector3(-0.5, 0.6, 0.6), Vector3(0.9, -0.1, -0.3)],
	"load": [Vector3(0.05, -0.07, -0.05), Vector3(-0.5, 0.5, 0.7), Vector3(0.8, -0.5, 0)],
	"pouch": [Vector3(0.0, 0.08, -0.03), Vector3(-0.2, -0.8, 0.5), Vector3(1, 0, 0)],
	"bolt": [Vector3(0.07, 0.02, -0.06), Vector3(-0.8, 0.1, 0.5), Vector3(0.3, 1, 0)],
	"cover": [Vector3(0.06, 0.03, -0.05), Vector3(-0.7, -0.1, 0.6), Vector3(0.3, 1, 0)],
}


## The two stations around this moment, and how far along the way between them.
static func at(move: String, time: float) -> Array:
	var keys: Array = HANDS[move]
	for i in range(1, keys.size()):
		if time <= float(keys[i][0]):
			var from := float(keys[i - 1][0])
			return [keys[i - 1][1], keys[i][1], smoothstep(0.0, 1.0, (time - from) / (float(keys[i][0]) - from))]
	return [keys[-1][1], keys[-1][1], 1.0]


## Whether the left hand has the magazine now, and whether the gun has none at all.
static func has_mag(move: String, time: float) -> bool:
	var times: Array = MAG.get(move, [9, 9, 9, 9])
	return (time >= times[0] and time < times[1]) or (time >= times[2] and time < times[3])


static func no_mag(move: String, time: float) -> bool:
	var times: Array = MAG.get(move, [9, 9, 9, 9])
	return time >= times[1] and time < times[2]


## Rises from 0 to 1 between a and b, and falls back between c and d.
static func bump(time: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, time) * (1.0 - smoothstep(c, d, time))
