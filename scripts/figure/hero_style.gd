class_name HeroStyle
## How each hero carries themselves, so that six people do not share one walk.
##   stride, lift   length of a step and height of the foot, against the usual
##   bounce, hips   how much the body bobs, and how far the hips swing, against the usual
##   wide           how much further apart the feet stand, in metres
##   slouch, chin   back bent forwards, and head bent down (radians)
##   sway, pace     weight shifting from foot to foot while standing (metres), and how fast
##   spring         bouncing on the toes while standing, in metres
##   dodge          which move of Act

const USUAL := {"stride": 1.0, "lift": 1.0, "bounce": 1.0, "hips": 1.0, "wide": 0.0, "slouch": 0.0, "chin": 0.0,
	"sway": 0.025, "pace": 1.0, "spring": 0.0, "dodge": ""}
const STYLES := {
	# Heavy and planted.
	"chad": {"stride": 1.06, "lift": 0.95, "bounce": 1.3, "hips": 1.1, "wide": 0.035, "slouch": -0.04, "sway": 0.03, "pace": 0.8, "dodge": "charge"},
	# Light, quick steps, always about to leave.
	"dot": {"stride": 0.88, "lift": 1.3, "bounce": 0.9, "slouch": 0.05, "chin": -0.04, "sway": 0.022, "pace": 1.7, "spring": 0.006, "dodge": "roll"},
	# Has not slept. Shuffles with his head hanging.
	"mark": {"stride": 0.97, "lift": 0.6, "bounce": 0.7, "hips": 0.7, "slouch": 0.15, "chin": 0.1, "sway": 0.045, "pace": 0.55, "dodge": "stumble"},
	# On her toes like before a match.
	"roxy": {"stride": 0.94, "lift": 1.2, "bounce": 1.1, "hips": 1.1, "wide": 0.05, "slouch": 0.05, "sway": 0.02, "pace": 1.3, "spring": 0.022, "dodge": "flying_kick"},
	# Brisk and upright, from years between hot pans.
	"aleika": {"stride": 0.98, "lift": 0.85, "bounce": 0.8, "hips": 1.4, "slouch": -0.05, "sway": 0.03, "dodge": "twirl"},
	# Drilled. Nothing moves that need not.
	"red": {"lift": 1.05, "bounce": 0.55, "hips": 0.6, "wide": 0.015, "slouch": -0.06, "sway": 0.01, "pace": 0.8, "dodge": "roll"},
}


static func of(hero: String) -> Dictionary:
	return USUAL.merged(STYLES.get(hero, {}), true)
