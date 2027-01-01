"""Recipes for the fight that exists now: weapons, zombies, heroes, citizens and menus."""
import numpy as np

import synth as s
from synth import band, decay, drive, high, line, low, mix, noise, rand, ring, room, saw, size, square, sweep, swell, voice


def nail_shot():
    k = rand(0.94, 1.06)
    puff = high(noise(0.09), 1800) * decay(0.09, 0.001, 6)
    thump = sweep(0.08, 320 * k, 90 * k) * decay(0.08, 0.001, 5)
    clack = ring(0.05, (2100 * k, 3350 * k, 5200 * k), 7)
    return mix((drive(thump, 2), 0, 1.0), (puff, 0, 0.8), (clack, 0.004, 0.35))


def boom_shot():
    k = rand(0.94, 1.06)
    crack = noise(0.05) * decay(0.05, 0.0005, 5)
    body = low(noise(0.4), 2600) * decay(0.4, 0.001, 7)
    kick = sweep(0.35, 170 * k, 42) * decay(0.35, 0.001, 5)
    shot = drive(mix((crack, 0, 1.4), (body, 0, 1.7), (kick, 0, 0.9)), 2.5)
    return room(shot, 0.5, 0.3, 2500)


def boom_pump():
    """Played by the game a moment after the shot."""
    clack = lambda f: mix((ring(0.07, (f, f * 1.7, f * 2.9), 7, 0.03), 0, 1), (high(noise(0.03), 2500) * decay(0.03), 0, 1))
    return mix((clack(900), 0, 0.8), (clack(1250), 0.13, 1.0))


def weapon_jam():
    steam = high(noise(0.8), 3000) * line(0.8, 0, 1, 0.5, 0.2, 0)
    clank = ring(0.3, (310, 745, 1320, 2200), 6)
    return mix((clank, 0, 1.0), (ring(0.2, (220, 530, 990), 6), 0.11, 0.8), (steam, 0.05, 0.9))


def weapon_ready():
    return mix((ring(0.08, (1400, 2600), 6), 0, 0.7), (ring(0.16, (2100, 3900), 6), 0.07, 1.0))


def weapon_swap():
    return mix((ring(0.06, (700, 1500, 3100), 6), 0, 0.8), (high(noise(0.05), 2000) * decay(0.05), 0.0, 0.7),
               (ring(0.09, (1150, 2300, 4100), 6), 0.09, 1.0))


def swing_windup():
    air = band(noise(0.33), 250, 900) * line(0.33, 0, 0.3, 1)
    return mix((air, 0, 1.0), (saw(line(0.33, 70, 130)) * line(0.33, 0, 0.5, 1), 0, 0.12))


def swing_miss():
    k = rand(0.85, 1.15)
    return mix((band(noise(0.26), 500 * k, 2200 * k) * swell(0.26, 0.35), 0, 1), (band(noise(0.26), 150, 500) * swell(0.26, 0.4), 0, 0.9))


def swing_hit():
    k = rand(0.9, 1.1)
    thud = drive(sweep(0.3, 210 * k, 48) * decay(0.3, 0.001, 5), 3)
    smack = band(noise(0.1), 700, 3500) * decay(0.1, 0.0005, 6)
    bang = ring(0.35, (415 * k, 980 * k, 1730 * k, 2900 * k), 7, 0.02)
    return room(mix((thud, 0, 1.3), (smack, 0, 1.4), (bang, 0, 0.35)), 0.25, 0.2)


def dodge():
    k = rand(0.9, 1.12)
    return mix((band(noise(0.24), 700 * k, 3200 * k) * swell(0.24, 0.25), 0, 1), (sweep(0.16, 260, 520) * swell(0.16, 0.4), 0, 0.12))


def hit():
    k = rand(0.85, 1.18)
    return mix((ring(0.06, (820 * k, 1710 * k, 2950 * k), 6), 0, 0.8), (band(noise(0.04), 900, 5000) * decay(0.04, 0.0005), 0, 1.0))


def crit():
    k = rand(0.97, 1.03)
    return mix((hit(), 0, 0.9), (ring(0.35, (1976 * k, 2960 * k, 4430 * k), 7), 0.01, 0.9), (sweep(0.12, 240, 70) * decay(0.12), 0, 0.9))


def pop():
    """A toy bursting: a round pop, then a few plastic bits landing."""
    k = rand(0.8, 1.25)
    burst = sweep(0.09, 260 * k, 720 * k, 190 * k) * decay(0.09, 0.001, 4)
    parts = [(drive(burst, 2), 0, 1.2), (band(noise(0.05), 600, 4200) * decay(0.05, 0.0005), 0, 1.0)]
    for i in range(4):
        f = rand(900, 2600)
        parts.append((ring(0.045, (f, f * 2.3), 6), 0.07 + 0.05 * i + rand(0, 0.03), rand(0.08, 0.22)))
    return mix(*parts)


def groan():
    length, pitch = rand(0.6, 1.1), rand(68, 125)
    freq = line(length, pitch * 0.9, pitch * rand(1.05, 1.3), pitch * 0.75)
    start, end = (("uh", "oh"), ("oh", "uh"), ("uh", "ah"), ("oo", "uh"), ("ah", "oh"))[s.rng.integers(5)]
    return drive(voice(freq, start, end, 0.5, 0.25) * swell(length, rand(0.25, 0.5)) * 3, 1.6)


def hurt():
    k = rand(0.92, 1.08)
    return mix((drive(sweep(0.2, 240 * k, 65) * decay(0.2, 0.001, 5), 3), 0, 1.2), (band(noise(0.13), 300, 1800) * decay(0.13, 0.001, 5), 0, 1.4),
               (square(line(0.18, 220 * k, 110 * k)) * decay(0.18, 0.002, 4), 0, 0.14))


def heartbeat():
    beat = lambda f: low(sweep(0.16, f, 55) * decay(0.16, 0.006, 5), 400)
    return drive(mix((beat(190), 0, 1.0), (beat(150), 0.19, 0.75)), 4)


def player_down():
    slide = square(np.exp(line(1.0, np.log(330), np.log(60)))) * line(1.0, 0.8, 0.5, 0)
    return room(mix((drive(sweep(0.5, 160, 32) * decay(0.5, 0.001, 4), 3), 0, 1.3), (low(noise(0.5), 900) * decay(0.5), 0, 1.0), (low(slide, 1400), 0.05, 0.35)), 0.6, 0.25, 2000)


def cell_pickup():
    """Short and dry, because the game raises its pitch for a streak."""
    return mix((sweep(0.09, 620, 1080) * decay(0.09, 0.003, 4), 0, 1.0), (ring(0.08, (2160,), 6), 0.02, 0.25))


def heal():
    return room(mix(*[(ring(0.35, (f, f * 2), 5), 0.07 * i, 0.8) for i, f in enumerate((523, 659, 784, 1047))]), 0.4, 0.25)


def skill_blast():
    hit_ = drive(mix((sweep(0.7, 130, 30) * decay(0.7, 0.001, 4), 0, 1.5), (low(noise(0.6), 1100) * decay(0.6, 0.001, 5), 0, 1.8)), 3)
    rocks = [(ring(0.06, (rand(300, 900), rand(1000, 1900)), 6), 0.2 + 0.07 * i, rand(0.05, 0.14)) for i in range(6)]
    return room(mix((hit_, 0, 1.0), *rocks), 0.6, 0.3, 1800)


def skill_kick():
    return mix((swing_miss(), 0, 0.5), (drive(sweep(0.14, 260, 70) * decay(0.14), 3), 0.07, 1.2), (band(noise(0.07), 900, 4500) * decay(0.07, 0.0005), 0.07, 1.2))


def skill_freeze():
    power_down = saw(np.exp(line(0.9, np.log(880), np.log(45)))) * line(0.9, 0.7, 0.8, 0)
    return room(mix((low(power_down, 2200), 0.05, 0.9), (ring(0.1, (180, 420, 1900), 5), 0, 1.0), (sweep(0.3, 70, 38) * decay(0.3), 0.85, 0.9)), 0.3, 0.2)


def skill_buff():
    notes = [(square(np.full(size(0.16), f)) * decay(0.16, 0.003, 3), 0.075 * i, 0.3) for i, f in enumerate((392, 523, 659, 784))]
    return room(mix(*notes, (band(noise(0.5), 1500, 7000) * swell(0.5, 0.6), 0, 0.35)), 0.3, 0.2)


def skill_summon():
    """Two whistle blasts and boots arriving."""
    def whistle(length):
        trill = 2350 + 130 * np.sign(np.sin(2 * np.pi * 32 * np.arange(size(length)) / s.SR))
        return (np.sin(2 * np.pi * s.phase(trill)) + band(noise(length), 2000, 5000) * 0.5) * line(length, 0, 1, 1, 1, 0)
    boot = lambda: low(noise(0.08), 500) * decay(0.08, 0.001)
    return mix((whistle(0.12), 0, 0.45), (whistle(0.3), 0.17, 0.5), *[(boot(), 0.5 + 0.13 * i, 1.6) for i in range(4)])


def skill_ready():
    return room(mix((ring(0.2, (784, 1568), 5), 0, 0.8), (ring(0.35, (1175, 2350), 5), 0.09, 1.0)), 0.3, 0.2)


def robot_shot():
    k = rand(0.94, 1.06)
    return mix((square(np.exp(line(0.09, np.log(1500 * k), np.log(330)))) * decay(0.09, 0.001, 4), 0, 0.5), (high(noise(0.02), 3000) * decay(0.02), 0, 0.3))


def citizen_help():
    length, pitch = rand(0.26, 0.4), rand(210, 430)
    start, end = (("eh", "ee"), ("ah", "eh"), ("eh", "ah"))[s.rng.integers(3)]
    return voice(line(length, pitch, pitch * 1.45, pitch * 1.1), start, end, 0.0, 0.12) * swell(length, 0.3)


def citizen_saved():
    return room(mix(*[(ring(0.4, (f, f * 2, f * 3), 6), 0.09 * i, 0.8) for i, f in enumerate((659, 988, 1319))]), 0.35, 0.2)


def citizen_turned():
    length = 0.9
    throat = voice(np.exp(line(length, np.log(330), np.log(240), np.log(85))), "eh", "uh", 0.5, 0.2) * swell(length, 0.35)
    wobble = np.sin(2 * np.pi * s.phase(line(length, 420, 180) * (1 + 0.15 * np.sin(2 * np.pi * 9 * np.arange(size(length)) / s.SR))))
    return room(mix((drive(throat * 3, 1.5), 0, 1.0), (wobble * swell(length, 0.5), 0, 0.3)), 0.4, 0.25)


def cause_siren():
    """Three turns of a town siren through a cheap loudspeaker."""
    turn = np.exp(line(2.7, *np.log([330, 640, 380, 660, 380, 680, 300])))
    horn = saw(turn) + saw(turn * 1.007)
    return room(drive(band(horn, 380, 2600), 1.8) * line(2.7, 0, 1, 1, 1, 1, 1, 1, 1, 0), 0.5, 0.25, 2500)


def cause_start():
    return room(mix((ring(0.9, (196, 392, 587, 1175), 4, 0.004), 0, 1.0), (drive(sweep(0.5, 120, 38) * decay(0.5), 3), 0, 1.0)), 0.7, 0.3, 2500)


def objective_done():
    stamp = mix((low(noise(0.1), 900) * decay(0.1, 0.001), 0, 1.5), (sweep(0.1, 190, 70) * decay(0.1), 0, 1.0))
    return room(mix((stamp, 0, 1.0), (ring(0.3, (587, 1175), 5), 0.14, 0.6), (ring(0.5, (880, 1760), 5), 0.26, 0.7)), 0.4, 0.2)


def ui_hover():
    return ring(0.03, (1250, 2500), 5)


def ui_click():
    return mix((ring(0.06, (760, 1520, 3100), 6), 0, 1.0), (high(noise(0.015), 3000) * decay(0.015), 0, 0.6))


def card_deal():
    flick = lambda: band(noise(0.07), 1400, 7000) * swell(0.07, 0.25)
    return mix(*[(flick(), 0.085 * i, 1.0) for i in range(3)], *[(ring(0.05, (420, 900), 6), 0.05 + 0.085 * i, 0.4) for i in range(3)])


def card_pick():
    return room(mix((ui_click(), 0, 0.9), *[(ring(0.35, (f, f * 2), 5), 0.05 + 0.06 * i, 0.7) for i, f in enumerate((523, 784, 1047))]), 0.3, 0.2)


def card_reroll():
    return mix(*[(ring(0.05, (rand(700, 1700), rand(2000, 3500)), 6), 0.045 * i, 1 - 0.1 * i) for i in range(7)])


def hero_pick():
    return room(mix((drive(sweep(0.4, 150, 40) * decay(0.4), 3), 0, 1.0), *[(saw(np.full(size(0.5), f)) * decay(0.5, 0.004, 4), 0.02, 0.28) for f in (196, 294, 392)]), 0.5, 0.25, 3000)


# Name: (recipe, how many versions).
SOUNDS = {f.__name__: (f, n) for f, n in (
    (nail_shot, 4), (boom_shot, 3), (boom_pump, 1), (weapon_jam, 1), (weapon_ready, 1), (weapon_swap, 1), (swing_windup, 1),
    (swing_miss, 3), (swing_hit, 3), (dodge, 3), (hit, 4), (crit, 2), (pop, 6), (groan, 8), (hurt, 3), (heartbeat, 1),
    (player_down, 1), (cell_pickup, 1), (heal, 1), (skill_blast, 1), (skill_kick, 2), (skill_freeze, 1), (skill_buff, 1),
    (skill_summon, 1), (skill_ready, 1), (robot_shot, 2), (citizen_help, 5), (citizen_saved, 1), (citizen_turned, 2),
    (cause_siren, 1), (cause_start, 1), (objective_done, 1), (ui_hover, 1), (ui_click, 1), (card_deal, 1), (card_pick, 1),
    (card_reroll, 1), (hero_pick, 1))}
