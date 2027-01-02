"""Where everything sits on the rest of the OBUR Games pack: one row a gun, in the pack's own units.

Piece numbers come from pack.py, 0 is the piece with the most triangles. Places are (forward, up) or
(forward, left, up). What is not given gets a sensible place from the others: see finish().

long: metres from end to end. slide, bolt, mag, pump, trigger ...: the pieces that move.
second: pieces in the second paint. Big pieces take the main paint, small ones and `steel` stay as they are.
cut: takes the faces inside a box (from forward, from up, to forward, to up) out of a bigger piece and makes them that part.
lose: pieces to leave out. bolt_at: where the left hand pulls it back.
yaw, pitch, flip: turn the gun to face forward first. A yawed gun's places are after the turn, a pitched gun's before it.
"""
r = lambda a, b: list(range(a, b + 1))

PISTOLS = {
    "entry_level": dict(pack="Glock_17", long=0.2, slide=[1, 5, 6], trigger=[4], second=[0], right=(-1.9, -2.0), mag=(-4.0, -8.7), sight=(-1, 6), under=(10, 1.9)),
    "legacy_code": dict(pack="Beretta_M9", long=0.215, slide=[0, 19, 13], trigger=[11], second=[17, 1], right=(-3.5, -2.4), mag=(-4.6, -8.4), sight=(-2, 2.6), under=(5, -0.4)),
    "seniority": dict(pack="Government", long=0.215, slide=[1, 7, 12], trigger=[6], second=[15, 16], right=(-3.6, -1.6), mag=(-5.2, -6.5), sight=(-2, 3.2), under=(4, 0.5)),
    "middle_management": dict(pack="HK_USP", long=0.2, slide=[1, 7], trigger=[4], second=[0], right=(-3.5, -1.9), mag=(-4.6, -7.2), sight=(-2, 3.3), under=(5, 0.3)),
    "work_life": dict(pack="CZ_75", long=0.205, slide=[1, 6, 9], trigger=[5], second=[0], right=(-1.9, -1.0), mag=(-3.0, -6.2), sight=(-0.5, 4.4), under=(5, 1.2)),
    "overtime": dict(pack="CZ_75_Auto", long=0.25, slide=[1, 7, 9], trigger=[8], second=[3, 4, 2], right=(-3.2, -1.8), mag=(-4.0, -7.2), sight=(-1, 3.7), left=(5.6, 0.3, -2.6)),
    "high_ground": dict(pack="HK_45", long=0.2, slide=[1, 12, 13], trigger=[6], second=[0], right=(-4.0, -1.8), mag=(-5.0, -7.0), sight=(-2.5, 3.8), under=(4, 0.6)),
    "presence": dict(pack="HK_Mark23", long=0.245, slide=[1, 10, 12], trigger=[11], second=[0, 7], right=(-3.2, -1.7), mag=(-4.2, -7.1), sight=(-1.5, 3.1), under=(5, -0.4)),
    "backup_plan": dict(pack="Sig_Saguer_P226", long=0.2, slide=[3, *r(15, 32)], trigger=[5], second=[1], right=(-4.6, -1.9), mag=(-5.9, -7.2), sight=(-3, 3.3), under=(3, 0)),
    "side_hustle": dict(pack="Canit_TP9_Elite_Combat", yaw=90, long=0.205, slide=[0, 14], trigger=[3], second=[1], right=(-5.2, -2.6), mag=(-6.3, -9.2), sight=(-1.5, 2.9), under=(4, -0.2)),
    "hand_me_down": dict(pack="Makarov", long=0.175, cut={"slide": (-7.5, -0.3, 8, 3)}, slide=[7, 12, *r(13, 26)], trigger=[4], second=[1], right=(-3.9, -3.0), mag=(-5.6, -9.4), sight=(-2.5, 1.9)),
    "opening_argument": dict(pack="Luger_P08", long=0.23, slide=[4, 7, 12], trigger=[5], second=[1, 2], steel=[3], right=(-1.0, -0.8), mag=(-3.4, -5.6), sight=(0, 3.9)),
    "soft_launch": dict(pack="X13", long=0.185, slide=[2, 6, 8, 10, *r(11, 20)], trigger=[9], second=[0], right=(-2.3, -1.5), mag=(-3.5, -6.0), sight=(-1.5, 3.2), under=(4.5, 0)),
    "compensation": dict(pack="Desert_Eagle", long=0.28, cut={"slide": (-4.3, -0.25, 0.45, 2)}, slide=[4, *r(9, 36)], trigger=[7], second=[1], right=(-2.5, -1.9), mag=(-2.7, -5.6), sight=(-0.6, 1.75), under=(4, -0.45)),
    "non_disclosure": dict(pack="PSS_Assassin_Pistol", long=0.18, cut={"slide": (-3.6, 2.9, 8.4, 5)}, slide=[5], trigger=[6], second=[1, 2], right=(-1.0, -1.6), mag=(-2.0, -6.9), sight=(1, 4.8)),
    "silent_treatment": dict(pack="Weldrod_Mark1", long=0.31, bolt=[1], trigger=[6], second=[2], right=(-2.0, -2.3), mag=(-2.7, -5.9), sight=(2, 2.2)),
    "microaggression": dict(pack="2MM_Kalibri", long=0.13, trigger=[6], second=[1, 2], right=(-0.8, -3.2), mag=(-2.0, -8.7), sight=(0, 2.8)),
    "triple_threat": dict(pack="Baretta_93_R", long=0.25, slide=[4, 16, 17], trigger=[9], second=[1, 2, 6], right=(-2.5, -1.2), mag=(-3.9, -5.6), sight=(-1, 2.7), left=(3.6, 0.2, -0.9)),
    "six_figures": dict(pack="Nagant_M1895", long=0.235, cylinder=[0], axle=(1.8, 0, 1.8), trigger=[2], second=[4, 5], right=(-3.9, -1.6), sight=(2, 3.8), load=(0.4, 0.9, 2.2), most=3200),
    "olde_opinion": dict(pack="Flintlock", long=0.42, trigger=[10], second=[4], steel=[0], right=(-6.3, -0.4), left=(5.0, 0, -0.6), load=(17, 0.6, 3.3), eject=(4, -0.8, 3), most=3200, bolt_at=(0.5, 0.3, 3)),
}

SMGS = {
    "impulse": dict(pack="Tec_9", long=0.34, cut={"mag": (-5.3, -14, -2.2, -3.95)}, trigger=[4], bolt=[5], second=[2], right=(-10.5, -3.0), left=(-3.4, -2.6), sight=(-7, 2), mag=(-3.7, -13)),
    "hot_take": dict(pack="UZI", long=0.56, parts={"mag": [7]}, bolt=[3], trigger=[15], second=[4, 6, 19, 22, 2], right=(-0.1, -2.0), left=(6, -0.8), sight=(1, 1.6), under=(6.8, -0.8), mag=(0.2, -6.1)),
    "special_interest": dict(pack="HK_MP5", long=0.66, parts={"mag": [2]}, trigger=[17, 24], second=[1, 6, 3, 5], right=(-4.4, -2.5), left=(6, -0.7), sight=(-1, 2.1), under=(7.4, -0.9), mag=(3.5, -7)),
    "lobbyist": dict(pack="HK_MP7", long=0.55, cut={"mag": (-6.2, -15, -1, -8.0)}, trigger=[26], second=[1, 9, 13, 7], right=(-4.7, -4.2), left=(6.9, -3.2), sight=(0, 3), mag=(-3.2, -13.9)),
    "filibuster": dict(pack="FN_P90", long=0.54, parts={"mag": [3]}, trigger=[11], second=[0, 5], right=(-2.3, -2.2), left=(4.4, -4.6), mag=(-6, 3.4), out=(-8, 1.5, 6), eject=(-4, -1, -2), bolt_at=(6.3, 0.8, 0.4)),
    "talking_points": dict(pack="KrissVector", long=0.64, parts={"mag": [5]}, trigger=[8], second=[1, 6, 5, 7, 2], right=(-5.3, -1.2), left=(6.4, -0.7), sight=(1.5, 2.9), mag=(-0.9, -10.5)),
    "clickbait": dict(pack="CZ_Scorpion_Evo", long=0.68, parts={"mag": [4]}, trigger=[9], second=[5, 6, 2], right=(-6.5, -3.2), left=(6, -1.4), sight=(0, 2.6), under=(7.6, -1.6), mag=(1.9, -9)),
    "gig": dict(pack="Sig_Saguer_Mpx", long=0.66, cut={"mag": (-1.4, -14, 5, -4.35)}, trigger=[15], second=[1, 3], right=(-6.7, -3.6), left=(4.6, -1), sight=(2, 2.5), under=(7.4, -1), mag=(2.9, -12.6)),
    "exit_interview": dict(pack="ARP-9", long=0.62, parts={"mag": [11]}, bolt=[8], trigger=[13], second=[2, 5, 11], right=(-5.5, -3.6), left=(5.8, -0.9), sight=(2, 2), under=(7.6, -0.9), mag=(0.4, -11.4)),
    "short_king": dict(pack="AKS74U", long=0.7, parts={"mag": [5]}, trigger=[22], second=[12, 1, 8, 5], right=(-5.9, -2.4), left=(10.6, -0.1), sight=(-2, 3.8), under=(12.6, 0), mag=(5.2, -9)),
}

ASSAULT = {
    "peer_review": dict(pack="Colt_M16A2", long=0.9, parts={"mag": [3]}, trigger=[9], second=[4, 5, 0], right=(-4.9, -2.7), left=(8.0, 0.2), sight=(0.5, 4.6), under=(11, 0.2), mag=(3.7, -6.9), eject=(-1, -1, 1.5), bolt_at=(-4.5, 0, 2.7)),
    "stiff_lip": dict(pack="L85A2", long=0.78, parts={"mag": [7]}, trigger=[17], second=[1, 2, 3], right=(0.9, -2.8), left=(9, -1.2), sight=(-2.5, 4.8), under=(11.8, -1.2), mag=(-4.9, -8.2), eject=(-3, -1, 1), bolt_at=(1, -0.9, 1.5)),
    "neutral_party": dict(pack="SIG556", long=0.84, parts={"mag": [1]}, trigger=[29], second=[5, 8, 1], right=(-9.9, -2.9), left=(5, -1.5), sight=(-3, 2.2), under=(9, -1.6), mag=(-3, -8.4)),
    "backwards": dict(pack="STEYR_AUG_A3", long=0.78, parts={"mag": [2]}, trigger=[17], second=[3, 7, 2], right=(-2.9, -2.5), left=(7.5, -2.6), mag=(-7.5, -7.5), eject=(-5, -1.2, 1), bolt_at=(1, 0.5, 2.2)),
    "terms": dict(pack="G36_K", long=0.8, parts={"mag": [9]}, trigger=[11], second=[3, 1, 6], right=(-6.3, -2.6), left=(7, -0.7), under=(10, -0.9), mag=(0.7, -7.2), eject=(-2, -0.9, 0.8), bolt_at=(-2, 0, 1.7)),
    "fine_print": dict(pack="G36C", long=0.7, parts={"mag": [6]}, trigger=[7], second=[0, 15, 3, 2], right=(-3.3, -2.9), left=(8.8, -0.8), sight=(3, 3.6), under=(12, -0.8), mag=(4.3, -8.3), eject=(1, -1, 1), bolt_at=(0, 0, 2)),
    "mission_statement": dict(pack="FN_SCAR_L", long=0.84, parts={"mag": [2]}, trigger=[20], second=[3, 8, 12, 28, 19, 5], right=(-7.5, -3.3), left=(4.6, -0.9), sight=(0, 2.7), under=(7.0, -0.9), mag=(-0.8, -7.3)),
    "breaking_news": dict(pack="Famas", long=0.76, parts={"mag": [14]}, trigger=[33], second=[2, 0, 11], right=(-4.4, -2.7), left=(5, -1), sight=(2, 6), under=(8, -1), mag=(-11, -8), eject=(-7, -1, 1), bolt_at=(2, 0, 3)),
    "vintage": dict(pack="HK33", long=0.88, parts={"mag": [2]}, trigger=[14], second=[0, 1, 8], right=(-5.6, -2.9), left=(8, 0), sight=(-1, 2.6), under=(12, 0), mag=(4.4, -5.8)),
    "subscription": dict(pack="HK_416", long=0.84, parts={"mag": [4]}, trigger=[13], second=[9, 10, 4, 7], right=(-12, -3.5), left=(1.5, -0.7), sight=(-6, 3), under=(6, -0.8), mag=(-3.7, -9)),
    "influencer": dict(pack="LVOA-C", long=0.8, parts={"mag": [3]}, trigger=[18], second=[0, 14, 9], right=(-13.3, -3.6), left=(1.5, -0.5), sight=(-8, 2.6), under=(7, -0.6), mag=(-5, -8.3)),
    "study_abroad": dict(pack="Korean_K2", long=0.9, parts={"mag": [4]}, trigger=[13], second=[1, 2, 3], right=(-6.9, -2.5), left=(4, 0.1), sight=(-2.5, 2.5), under=(7, 0.2), mag=(-0.7, -6.5)),
}

BATTLE = {
    "my_day": dict(pack="M14_Classic", long=1.0, parts={"mag": [5]}, trigger=[15], second=[0], right=(-9.3, -1.5), left=(4, -0.8), sight=(-3.5, 1.3), under=(8, -0.7), mag=(-2.5, -5.2)),
    "worded_letter": dict(pack="HK_G3", long=0.98, parts={"mag": [6, 22]}, trigger=[33], second=[0, 7, 4], right=(-9.7, -2.8), left=(4, 0), sight=(-4, 2), under=(9, 0), mag=(-2.3, -5.8)),
    "escalation": dict(pack="HK417A2", long=0.9, parts={"mag": [15]}, trigger=[20], second=[11, 6, 16, 1], right=(-11.1, -4.0), left=(4, -1.4), sight=(-4, 2.4), under=(8.5, -1.5), mag=(-3, -8.2)),
    "hostile_work": dict(pack="MK17", long=0.94, parts={"mag": [12]}, trigger=[20], second=[2, 8, 28, 11, 4], right=(-7.1, -3.8), left=(4.8, -1.1), sight=(0, 2.3), under=(7, -1.2), mag=(-1.2, -6.8)),
    "criticism": dict(pack="Armalite_AR10", long=0.98, parts={"mag": [1]}, trigger=[11], second=[0, 2], right=(-4.0, -2.5), left=(8, 0.1), sight=(0.5, 4.2), under=(11.5, 0.3), mag=(2, -5.5), eject=(1, -1, 1.2), bolt_at=(0, 0, 2.6)),
    "mic_drop": dict(pack="M1_Grand", long=1.04, bolt=[4], trigger=[14], second=[0], right=(-9.1, -1.7), left=(5, -1), load=(-1.5, 0, 1.4), sight=(1.5, 1.2)),
    "midlife": dict(pack="M14_EBR", long=0.94, parts={"mag": [5]}, second=[9, 32, 8, 4], right=(-13.4, -2.6), left=(1, -1), sight=(0, 2.2), under=(5.5, -0.6), mag=(-6.3, -3.9)),
    "measured": dict(pack="MK12", long=0.94, parts={"mag": [17]}, trigger=[20], second=[11, 0, 18, 8], right=(-9.0, -3.4), left=(5.6, -0.6), sight=(-3, 2.6), under=(11.5, 0), mag=(-2.2, -5.7)),
    "performance": dict(pack="SR_25_Apply", long=0.98, parts={"mag": [6]}, second=[1, 5, 0], right=(-10.7, -2.9), left=(3, -0.7), sight=(-3, 1.9), under=(8, -0.7), mag=(-4.9, -5.8)),
    "cold_shoulder": dict(pack="SVD_Drogunov", long=1.1, parts={"mag": [3]}, trigger=[12], second=[0, 2], right=(-11.0, -1.9), left=(4, -0.1), sight=(-5, 1.9), under=(8, 0), mag=(-3.4, -3.8)),
    "due_diligence": dict(pack="HK_G28", long=0.92, parts={"mag": [12]}, trigger=[24], second=[9, 14, 1, 7, 0], right=(-6.3, -3.4), left=(5.4, -3.2), mag=(0, -6.8), eject=(-1, -1, 0), bolt_at=(-3, 0, 1)),
    "quiet_quitting": dict(pack="VSS_Vintorez", long=0.88, parts={"mag": [13]}, second=[0], right=(-1.5, -2.0), left=(7, 0), sight=(0, 2.5), under=(8.6, 0.1), mag=(4.5, -4)),
}

SNIPERS = {
    "grandpa": dict(pack="91/30_Mosin_Nagant", long=1.16, bolt=[12], trigger=[11], second=[0, 1], right=(-12.6, -1.1), left=(0, -0.6), load=(-5, 0, 1.6), sight=(-3, 1.5)),
    "budget_version": dict(pack="Mosin_Nagant_Pistol", long=0.5, bolt=[3, 5, 9], trigger=[6], second=[0], steel=[2], right=(-7.2, -0.5), left=(4, -0.8), load=(-1.5, 0, 1.6), sight=(1, 1.7)),
    "overreaction": dict(pack="Mauser_1918T_Gewehr", long=1.3, cut={"drop": (3, -8, 5.6, -0.55)}, bolt=[9], trigger=[11], second=[1], right=(-12.7, -2.1), left=(-1.5, -0.8), load=(-7, 0, 1.5), sight=(-5, 1.4)),
    "cancellation": dict(pack="AW_338", long=1.16, parts={"mag": [1]}, bolt=[8], trigger=[15], second=[26, 7], right=(-6.9, -2.4), left=(5.5, -1), sight=(1, 2.4), under=(9, -0.6), mag=(-0.4, -3.8)),
    "ghosted": dict(pack="JNG_90", long=1.14, parts={"mag": [7]}, bolt=[9], trigger=[15], second=[2, 8, 3, 11], right=(-6.5, -2.8), left=(6, -0.7), sight=(-1, 2.9), under=(10, -0.6), mag=(0.8, -3.2)),
    "read_receipt": dict(pack="M24_Apply", long=1.1, parts={"mag": [5]}, bolt=[2], trigger=[4], second=[0], right=(-8.9, -1.7), left=(4.5, -0.8), sight=(-1.5, 2.1), under=(8.5, -0.8), mag=(-2, -2.8)),
    "distant_relative": dict(pack="M200", long=1.22, cut={"drop": (11, -9, 14, 0.25)}, wide=(10, 1.5), parts={"mag": [6]}, bolt=[2], trigger=[16], second=[5, 1, 0], right=(-11.6, -3.2), left=(1.6, -2.6), sight=(-3, 3.1), mag=(-2.6, -4.8)),
    "passive_income": dict(pack="STEYR_SSG69", long=1.08, bolt=[2], trigger=[3], second=[0], right=(-3.1, -1.1), left=(8, 0.1), load=(1.5, 0, 2.3), sight=(4, 2.4)),
    "tiny_apartment": dict(pack="Desert_Tech_SRS", long=0.9, parts={"mag": [14]}, bolt=[5], trigger=[6], second=[2, 0], right=(-8.2, -2.8), left=(6, -0.7), sight=(-2, 2.2), under=(11, -0.6), mag=(-14, -4.8)),
    "trust_fund": dict(pack="Blaser_R93", long=1.14, lose=[21, 24, 25], cut={"drop": (14.3, -10, 20, -1.3)}, bolt=[8], trigger=[26], second=[5, 7, 0], right=(-7.1, -2.6), left=(5.5, -1.9), load=(0, 0.4, -3.2), eject=(0, -1, 1.6)),
    "final_notice": dict(pack="Remington_Scoplu_Applied", long=1.14, parts={"mag": [24]}, bolt=[8], second=[12, 10, 18, 3, 1], right=(-12, -3.8), left=(3, -1), under=(8.5, -1), mag=(-2.6, -5), eject=(-3, -1, 0.9)),
}

SHOTGUNS = {
    "open_mic": dict(pack="Remington870", long=0.98, pump=[3], trigger=[6], second=[0, 3], right=(-9.5, -0.9), left=(3.6, -0.8), load=(-3.5, 0, -0.5), sight=(-4.5, 1.4), eject=(-3, -0.8, 0.8)),
    "takeover": dict(pack="Maverick_88", long=0.7, pump=[0, 3], trigger=[10], second=[0, 1], right=(-10.6, -1.8), left=(6.6, -0.6), load=(-2.5, 0, -0.7), sight=(-4, 2.4), eject=(-2.7, -1, 1.6)),
    "surprise": dict(pack="Benelli_M2", long=1.02, bolt=[4], second=[0], right=(-11.1, -0.8), left=(3.5, -1), load=(-3, 0, -0.6), sight=(-4, 2), eject=(-3, -1, 1.4)),
    "group_chat": dict(pack="Benelli_M4", long=0.9, trigger=[18], second=[1, 2, 8], right=(-5.8, -2.1), left=(8.0, -0.4), load=(0, 0, -0.4), sight=(1, 2.6), eject=(-1, -1, 1.4)),
    "carry_on": dict(pack="Kel_Tec_KS7", long=0.66, cut={"pump": (9.9, -0.7, 15.9, 3.75)}, trigger=[10], second=[2, 0], right=(-2.7, -3.0), left=(12.4, 0), load=(4, 0.9, 1), sight=(3, 6.5), eject=(1, -0.9, 1)),
    "double_standard": dict(pack="Utas_UTS15", long=0.74, pump=[2], trigger=[9], second=[2, 4, 0], right=(-11.3, -3.9), left=(4.5, -3), load=(-6, 1.2, 1), sight=(-1, 2.6), eject=(-9, -1.2, 1.5)),
    "town_hall": dict(pack="AA12", long=0.92, parts={"mag": [1]}, trigger=[5], second=[1, 2], right=(-7.7, -2.2), left=(6, 1.2), sight=(-2, 4.8), mag=(-0.4, -6)),
    "crowdfunding": dict(pack="Derya_MK12", long=0.94, parts={"mag": [4]}, trigger=[15], second=[2, 4, 0], right=(-9.0, -2.9), left=(3.6, -0.4), sight=(-1, 2), under=(8, -0.3), mag=(-2.9, -6)),
}

HEAVY = {
    "nostalgia": dict(pack="PKM", long=1.14, lose=[25, 26], parts={"mag": [3, 17, 20], "cover": [16, 18, 22], "belt": r(5, 14)}, hinge=(3.4, 0, 3.0), bolt=[21],
        trigger=[23], second=[0, 4, 3], right=(-8.6, -2.4), left=(6.3, -0.3), sight=(-2.5, 3.9), mag=(1, 0.6, -6.6), cover=(-8, 0, 3), most=5200),
    "comment_section": dict(pack="MG42", long=1.12, pitch=-18.7, trigger=[6], second=[1, 2], drum=(-3.5, 1.0, -0.6), right=(-6.2, -4.0), left=(4.5, 0.3), sight=(-5.5, -0.5), mag=(-3.5, 2.6, -1.6), bolt_at=(-7, -1, -1.6)),
    "reply_all": dict(pack="RPG7", long=0.96, round=[1], put=(15.7, 11.55), trigger=[10], second=[2, 3, 8], right=(7.8, -2.0), left=(13, 1.9), load=(18, 0, 3.2), eject=(0, 0, 3), most=4200),
    "one_time": dict(pack="M_72_LAW", long=0.8, second=[1, 8], right=(-3, -4), left=(9, -4), load=(25, 0, -1.5), eject=(0, 0, 0)),
    "open_letter": dict(pack="MK_153_SMAW", flip=True, long=0.96, second=[1, 5, 2], right=(10.4, -6.4), left=(17.3, -4.8), load=(26, 0, 0), eject=(0, 0, 0)),
    "stopper": dict(pack="M24_Stick_Grenade", pitch=-90, long=0.36, right=(0, -2.6), left=(0, -2.6), load=(0, 0, -2.6), eject=(0, 0, 0)),
    "hot_potato": dict(pack="MK2_Handbomb", long=0.125, tall=True, second=[1, 2], right=(0, 3), left=(0, 3), load=(0, 0, 3), eject=(0, 0, 3)),
}

ALL = PISTOLS | SMGS | ASSAULT | BATTLE | SNIPERS | SHOTGUNS | HEAVY
MOST = 3800
