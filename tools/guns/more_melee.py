"""The second batch of melee weapons: same recipe as MELEE in make_melee.py. file "pack:" is a piece of the OBUR Games pack.

`turn` is which way round each lies in its own file: (end for end, edge for back).
`node` may list several nodes of one file. Everything is heavier than life, so that it reads from high above.
"""
WOOD, DARK_WOOD, PALE = (0.42, 0.2, 0.07), (0.2, 0.08, 0.03), (0.6, 0.38, 0.17)
STEEL, DARK, GREY, RED = (0.5, 0.53, 0.57), (0.035, 0.035, 0.045), (0.14, 0.15, 0.17), (0.55, 0.03, 0.02)
GOLD, BRONZE, BLUE, GREEN = (0.8, 0.48, 0.08), (0.62, 0.3, 0.1), (0.04, 0.12, 0.3), (0.08, 0.16, 0.05)
TAN, PINK, TEAL, ORANGE = (0.42, 0.3, 0.16), (0.75, 0.1, 0.3), (0.03, 0.3, 0.28), (0.85, 0.25, 0.02)


def row(file, node, length, grip, fat, paint, **more):
    return {"file": file, "node": node, "length": length, "grip": grip, "fat": fat, "paint": paint} | more


def knife(file, node, length, handle, colour, metal=STEEL, fat=(1.5, 1.9), **more):
    return row(file, node, length, handle * 0.45, fat, ((handle, colour), (handle + 0.04, GOLD if metal is STEEL else DARK), (1, metal)), edge=0.28, **more)


YESHE, PSX, RETRO, EGYPT = "8b59699e", "6971be25", "462aba08", "24ad5fb0"
MORE = {
    # Knives: quick and short
    "letter_opener": row("made", None, 0.56, 0.15, (1, 1), ()),
    "prep_work": row(RETRO, ["kitchenKnife_"], 0.62, 0.16, (1.3, 2.0), ((0.36, DARK), (1, STEEL)), edge=0.25),
    "downsizing": knife("pack:Kabar_1250", None, 0.56, 0.4, GREEN, GREY),
    "sharp_elbows": knife("pack:Kabar_Tanto", None, 0.56, 0.36, DARK_WOOD),
    "a_knife": knife("pack:Bowie_Knife", None, 0.68, 0.38, WOOD, fat=(1.45, 2.6)),
    "fine_point": knife("pack:Gerber_LMF", None, 0.54, 0.52, ORANGE, GREY, fat=(1.5, 3.0)),
    "spin_doctor": knife("pack:M48_Cyclone", None, 0.6, 0.38, DARK, fat=(1.6, 1.6)),
    "the_catch": row("pack:M48_Falcon", None, 0.6, 0.3, (1.1, 3.0), ((0.5, TEAL), (1, STEEL)), edge=0.2),
    "survival_bias": knife("pack:Halmak_Komando", None, 0.66, 0.42, DARK, fat=(1.4, 1.8)),
    "phishing": row(YESHE, ["Fisherman_Knife_Handle_15", "Fishermans_Knife_Blade_16"], 0.6, 0.17, (1.5, 2.2), ((0.4, BLUE), (1, STEEL)), edge=0.3),
    "learning_curve": row(YESHE, ["Kukri_Blade_0"], 0.72, 0.15, (1.3, 2.0), ((0.34, DARK_WOOD), (1, STEEL)), edge=0.25),
    # Blades: long arcs
    "collectors_item": row(YESHE, ["Blade.001_8", "Habaki.001_9", "Seppa.001_10", "Tsuba.002_11", "Tsuba_Middle_12", "Tsuka.001_13"], 1.18, 0.12, (1.25, 1.7),
        ((0.3, RED), (0.34, GOLD), (1, STEEL)), edge=0.35),
    "final_draft": row(PSX, ["Katana"], 1.16, 0.12, (1.35, 1.35), ((0.26, DARK), (0.3, GOLD), (1, (0.3, 0.32, 0.36))), edge=0.35),
    "denial": row(EGYPT, ["Sword"], 1.0, 0.1, (1.5, 2.0), ((0.05, GOLD), (0.18, BLUE), (0.23, GOLD), (0.9, BRONZE), (1, GOLD)), most=900),
    "on_a_curve": row(EGYPT, ["Egyptian Sabre"], 1.0, 0.1, (1.5, 1.8), ((0.05, GOLD), (0.18, TEAL), (0.22, GOLD), (1, BRONZE)), edge=0.3),
    "corner_cutting": row(YESHE, ["Machete_Blade_3"], 0.92, 0.12, (1.5, 2.0), ((0.25, ORANGE), (1, GREY)), edge=0.3),
    "hedge_fund": row(RETRO, ["machete_"], 0.88, 0.13, (1.3, 1.8), ((0.28, GREEN), (1, STEEL)), edge=0.3),
    # Axes and hammers
    "tree_hugger": row(RETRO, ["axe_"], 1.0, 0.18, (1.1, 1.7), ((0.78, WOOD), (1, GREY)), edge=0.25, head=(0.76, 1.15, 1.3), **{"from": 0.84}),
    "old_money": row(EGYPT, ["Axe"], 1.22, 0.24, (1.5, 2.2), ((0.05, GOLD), (0.5, DARK_WOOD), (0.54, GOLD), (0.74, DARK_WOOD), (1, BRONZE)), edge=0.25, most=420),
    "split_decision": row(EGYPT, ["OneHandedAxe"], 0.86, 0.17, (1.1, 1.8), ((0.05, GOLD), (0.62, WOOD), (0.66, BLUE), (1, BRONZE)), edge=0.22),
    "hatchet_job": row("pack:SOG_HAWK", None, 0.84, 0.2, (1.2, 2.6), ((0.35, DARK), (0.8, GREY), (1, STEEL)), edge=0.2, **{"from": 0.82}),
    "load_bearing": row(YESHE, ["Brick_Hammer_14"], 0.82, 0.2, (1.15, 1.5), ((0.4, BLUE), (0.78, STEEL), (1, RED))),
    # Blunt: big shoves
    "barbed_comment": row(YESHE, ["Baseball_Bat_with_Nails_20", "wire_45"], 1.0, 0.14, (1.4, 1.4), ((0.34, RED), (1, PALE)), wire=(1, STEEL), most=1200),
    "home_advantage": row(PSX, ["Baseball Bat"], 1.0, 0.14, (1.25, 1.25), ((0.3, DARK), (0.34, GOLD), (0.7, BLUE), (0.74, GOLD), (1, BLUE))),
    "little_league": row(RETRO, ["bat_"], 0.84, 0.15, (1.5, 1.4), ((0.3, TEAL), (1, ORANGE))),
    "ground_game": row("pack:Tactic_Shovel", None, 1.0, 0.2, (1.1, 1.9), ((0.6, GREEN), (1, GREY)), edge=0.12, **{"from": 0.72}),
    "talking_stick": row("pack:Telescopic_Baton", None, 0.86, 0.17, (1.5, 1.5), ((0.35, DARK), (0.66, STEEL), (0.97, GREY), (1, STEEL))),
    "safe_space": row("pack:Riot_Shield", None, 0.95, 0.5, (1.0, 1.0), ((1, BLUE),), shield=True),
    "support_staff": row("made", None, 1.65, 0.42, (1, 1), ()),
}
TURNS = {name: (1, 1) for name in MORE} | dict.fromkeys(
    ("downsizing", "the_catch", "collectors_item", "final_draft", "on_a_curve", "split_decision", "hatchet_job", "home_advantage", "ground_game",
     "talking_stick", "spin_doctor"), (-1, 1)) | dict.fromkeys(
    ("prep_work", "a_knife", "survival_bias", "learning_curve", "corner_cutting", "tree_hugger", "load_bearing"), (1, -1)) | {"sharp_elbows": (-1, -1)}
