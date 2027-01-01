class_name SoundTable
extends RefCounted
## The mix: how loud each effect is and how often it may play.
## Every file is made equally loud (tools/sound), so `db` alone sets the balance.

const DEFAULTS := {
	"db": -8.0,      # Loudness
	"gap": 0.05,     # Shortest time between two of these, in seconds
	"most": 2,       # How many may overlap
	"rank": 1,       # 0 chatter, 1 combat, 2 must be heard. A higher rank takes a voice from a lower one
	"vary": 0.04,    # Random pitch change, up or down
	"duck": 0.0,     # Seconds the music dips for
}

const ROWS := {
	# Weapons
	"nail_shot": {"db": -13.0, "gap": 0.06, "most": 3},
	"boom_shot": {"db": -5.0, "gap": 0.2, "rank": 2},
	"boom_pump": {"db": -14.0, "gap": 0.3, "most": 1},
	"shot_pistol": {"db": -8.0, "gap": 0.06, "most": 3, "rank": 2},
	"shot_smg": {"db": -11.0, "gap": 0.04, "most": 3, "rank": 2},
	"shot_carbine": {"db": -9.0, "gap": 0.05, "most": 3, "rank": 2},
	"shot_rifle": {"db": -8.0, "gap": 0.06, "most": 3, "rank": 2},
	"shot_lmg": {"db": -9.0, "gap": 0.05, "most": 3, "rank": 2},
	"shot_shotgun": {"db": -4.0, "gap": 0.2, "rank": 2},
	"shot_sniper": {"db": -3.0, "gap": 0.2, "rank": 2, "duck": 0.3},
	"shot_launcher": {"db": -7.0, "gap": 0.2, "rank": 2},
	"shot_quiet": {"db": -17.0, "gap": 0.04, "most": 3, "rank": 2},
	"shot_quiet_heavy": {"db": -14.0, "gap": 0.06, "most": 3, "rank": 2},
	"tail_light": {"db": -17.0, "gap": 0.2, "most": 1, "rank": 0},
	"tail_heavy": {"db": -14.0, "gap": 0.2, "most": 1, "rank": 0},
	"mag_out": {"db": -14.0, "most": 1, "rank": 2},
	"mag_in": {"db": -11.0, "most": 1, "rank": 2},
	"rack": {"db": -12.0, "most": 1, "rank": 2},
	"belt": {"db": -16.0, "most": 1},
	"cover_open": {"db": -14.0, "most": 1, "rank": 2},
	"cover_close": {"db": -11.0, "most": 1, "rank": 2},
	"shell_in": {"db": -13.0, "most": 1, "rank": 2},
	"grenade_in": {"db": -12.0, "most": 1, "rank": 2},
	"cylinder_open": {"db": -13.0, "most": 1, "rank": 2},
	"cylinder_close": {"db": -11.0, "most": 1, "rank": 2},
	"break_open": {"db": -12.0, "most": 1, "rank": 2},
	"break_close": {"db": -10.0, "most": 1, "rank": 2},
	"dry_click": {"db": -13.0, "gap": 0.1, "most": 1, "rank": 2},
	"case_brass": {"db": -26.0, "gap": 0.07, "rank": 0, "vary": 0.1},
	"case_shell": {"db": -23.0, "gap": 0.1, "rank": 0, "vary": 0.1},
	"mag_drop": {"db": -18.0, "most": 1, "rank": 0},
	"laser_on": {"db": -18.0, "most": 1},
	"laser_loop": {"db": -36.0, "most": 1, "rank": 0, "vary": 0.0},
	"robot_shot": {"db": -19.0, "gap": 0.1, "rank": 0},
	"weapon_jam": {"db": -8.0, "most": 1, "rank": 2},
	"weapon_ready": {"db": -11.0, "most": 1, "rank": 2},
	"weapon_swap": {"db": -11.0, "most": 1},
	"propane_launch": {"db": -6.0},
	"explosion": {"db": -4.0, "gap": 0.08, "most": 3, "rank": 2, "vary": 0.08, "duck": 0.5},
	"flame_loop": {"db": -12.0, "most": 1, "vary": 0.0},
	# Zombies
	"hit": {"db": -17.0, "gap": 0.045, "most": 3, "rank": 0, "vary": 0.1},
	"crit": {"db": -10.0, "gap": 0.07},
	"pop": {"db": -10.0, "gap": 0.035, "most": 6, "vary": 0.1},
	"groan": {"db": -17.0, "gap": 0.25, "most": 3, "rank": 0, "vary": 0.12},
	"grab": {"db": -9.0},
	"screech_breath": {"db": -8.0, "gap": 0.2, "rank": 2},
	"screech": {"db": -8.0, "gap": 0.3, "rank": 2},
	"shield_block": {"db": -10.0, "gap": 0.06},
	"ticket": {"db": -9.0},
	"puddle": {"db": -11.0},
	# The hero
	"swing_windup": {"db": -12.0, "most": 1},
	"swing_miss": {"db": -8.0, "most": 1},
	"swing_hit": {"db": -3.0, "gap": 0.1, "rank": 2},
	"melee_clang": {"db": -9.0, "gap": 0.1, "most": 2},
	"melee_crack": {"db": -7.0, "gap": 0.1, "most": 2},
	"melee_chop": {"db": -7.0, "gap": 0.1, "most": 2},
	"dodge": {"db": -10.0, "most": 1},
	"hurt": {"db": -7.0, "gap": 0.15, "rank": 2},
	"heartbeat": {"db": -8.0, "gap": 0.5, "most": 1, "rank": 2, "vary": 0.0},
	"player_down": {"db": -4.0, "most": 1, "rank": 2, "vary": 0.0, "duck": 1.5},
	"heal": {"db": -12.0, "gap": 0.3, "most": 1, "vary": 0.0},
	"cell_pickup": {"db": -16.0, "gap": 0.045, "most": 3, "rank": 0, "vary": 0.0},
	"skill_blast": {"db": -3.0, "most": 1, "rank": 2, "duck": 0.6},
	"skill_kick": {"db": -6.0, "gap": 0.1, "rank": 2},
	"skill_freeze": {"db": -6.0, "most": 1, "rank": 2, "duck": 0.8},
	"skill_buff": {"db": -8.0, "most": 1, "rank": 2, "vary": 0.0},
	"skill_summon": {"db": -11.0, "most": 1, "rank": 2, "vary": 0.0},
	"skill_ready": {"db": -12.0, "most": 1, "rank": 2, "vary": 0.0},
	# Citizens
	"citizen_help": {"db": -13.0, "gap": 0.6, "most": 2, "vary": 0.08},
	"citizen_saved": {"db": -8.0, "rank": 2, "vary": 0.0},
	"citizen_turned": {"db": -8.0, "rank": 2},
	# The mission
	"cause_siren": {"db": -7.0, "most": 1, "rank": 2, "vary": 0.0, "duck": 2.6},
	"cause_start": {"db": -7.0, "most": 1, "rank": 2, "vary": 0.0},
	"objective_done": {"db": -6.0, "most": 1, "rank": 2, "vary": 0.0},
	# Menus
	"ui_hover": {"db": -22.0, "most": 1, "vary": 0.02},
	"ui_click": {"db": -13.0, "most": 1, "rank": 2},
	"card_deal": {"db": -11.0, "most": 1, "rank": 2},
	"card_pick": {"db": -8.0, "most": 1, "rank": 2, "vary": 0.0},
	"card_reroll": {"db": -10.0, "most": 1, "rank": 2},
	"hero_pick": {"db": -6.0, "most": 1, "rank": 2, "vary": 0.0},
	# Loot and call-ins, ready for when they are built
	"loot_drop": {"db": -12.0, "gap": 0.08},
	"loot_solid": {"db": -9.0, "vary": 0.0},
	"loot_goated": {"db": -5.0, "rank": 2, "vary": 0.0, "duck": 1.0},
	"loot_cursed": {"db": -5.0, "rank": 2, "vary": 0.0, "duck": 1.0},
	"pack_open": {"db": -8.0, "most": 1, "rank": 2},
	"equip": {"db": -9.0, "most": 1, "rank": 2},
	"callin_key": {"db": -10.0, "rank": 2, "vary": 0.0},
	"callin_ready": {"db": -7.0, "most": 1, "rank": 2, "vary": 0.0},
	"callin_wrong": {"db": -9.0, "most": 1, "rank": 2, "vary": 0.0},
	"beacon_beep": {"db": -12.0, "vary": 0.0},
	"drop_falling": {"db": -8.0, "rank": 2, "duck": 1.2},
	"forklift_crash": {"db": -3.0, "rank": 2, "duck": 0.8},
	"forklift_horn": {"db": -9.0, "vary": 0.0},
	"scoop_shot": {"db": -14.0, "gap": 0.08},
	"freeze_hit": {"db": -14.0, "gap": 0.08},
	"toilet_door": {"db": -8.0, "most": 1, "rank": 2},
	# Bosses and the rest
	"megaphone": {"db": -6.0, "most": 1, "rank": 2, "duck": 0.8},
	"sign_slam": {"db": -3.0, "rank": 2, "duck": 0.5},
	"barricade_land": {"db": -7.0, "rank": 2},
	"boss_windup": {"db": -7.0, "rank": 2, "vary": 0.0},
	"boss_hurt": {"db": -11.0, "gap": 0.06, "most": 3},
	"boss_phase": {"db": -4.0, "most": 1, "rank": 2, "duck": 1.2},
	"boss_down": {"db": -3.0, "most": 1, "rank": 2, "vary": 0.0, "duck": 2.0},
	"mascot_pop": {"db": -5.0, "rank": 2},
	"board_smash": {"db": -6.0, "rank": 2},
	"van_horn": {"db": -7.0, "most": 1, "rank": 2, "vary": 0.0},
	"van_loop": {"db": -14.0, "most": 1, "vary": 0.0},
	"dog_bark": {"db": -10.0},
	"goose_honk": {"db": -11.0, "gap": 0.15},
	"zap": {"db": -12.0, "gap": 0.08},
	"strike": {"db": -7.0},
	"boing": {"db": -8.0},
	"roomba_loop": {"db": -18.0, "most": 1, "vary": 0.0},
	"dart_land": {"db": -12.0, "gap": 0.06},
}


static func row(id: String) -> Dictionary:
	return DEFAULTS.merged(ROWS.get(id, {}), true)
