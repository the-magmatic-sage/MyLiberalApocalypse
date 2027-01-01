"""Recipes for things in docs/DESIGN.md that are not built yet: loot, call-ins, new enemies, bosses."""
import numpy as np

import synth as s
from fight import hit, swing_miss
from synth import band, decay, drive, high, line, looped, low, mix, noise, rand, ring, room, saw, size, square, sweep, swell, voice


def propane_launch():
    return mix((drive(sweep(0.16, 95, 330, 120) * decay(0.16, 0.002, 4), 2), 0, 1.2), (band(noise(0.2), 400, 2500) * decay(0.2, 0.002), 0, 0.9), (ring(0.3, (640, 1390, 2450), 6), 0, 0.3))


def explosion():
    k = rand(0.9, 1.1)
    blast = mix((noise(0.06) * decay(0.06, 0.0005), 0, 1.5), (low(noise(1.0), 900 * k) * decay(1.0, 0.002, 5), 0, 2.4), (sweep(0.8, 110 * k, 27) * decay(0.8, 0.001, 4), 0, 1.5))
    return room(drive(blast, 3), 0.9, 0.3, 1500)


def flame_loop():
    n = 1.4
    roar = low(noise(n), 700) * (1 + 0.4 * low(noise(n), 14) * 8) + band(noise(n), 1200, 4500) * 0.5
    return looped(roar + saw(np.full(size(n), 95.0)) * 0.08, 1.2)


def loot_drop():
    """A sealed toy pack landing."""
    return mix((low(noise(0.08), 1200) * decay(0.08, 0.001), 0, 1.3), (ring(0.08, (480, 1130), 6), 0, 0.6), (high(noise(0.14), 4000) * decay(0.14), 0.04, 0.35))


def _shine(notes, step):
    return room(mix((loot_drop(), 0, 0.7), *[(ring(0.7, (f, f * 2, f * 3.01), 5), 0.06 + step * i, 0.7) for i, f in enumerate(notes)]), 0.6, 0.3)


def loot_solid():
    return _shine((784, 1175), 0.08)


def loot_goated():
    """Top rarity, plus the goat."""
    bleat = voice(430 * (1 + 0.09 * np.sign(np.sin(2 * np.pi * 9 * np.arange(size(0.5)) / s.SR))), "eh", "ah", 0.2, 0.1) * swell(0.5, 0.2)
    return mix((_shine((523, 784, 1047, 1568), 0.08), 0, 1.0), (bleat, 0.45, 1.3))


def loot_cursed():
    return room(mix((_shine((466, 659, 622), 0.11), 0, 1.0), (voice(line(0.9, 75, 60), "oh", "uh", 0.6, 0.3) * swell(0.9), 0.1, 1.4)), 0.7, 0.3, 2000)


def pack_open():
    rip = high(noise(0.35), 2200) * np.abs(low(noise(0.35), 45)) * 12 * line(0.35, 0.3, 1, 0.6)
    return mix((rip, 0, 1.0), (sweep(0.09, 300, 900) * decay(0.09), 0.34, 1.2), (ring(0.3, (1319, 2637), 5), 0.36, 0.5))


def equip():
    return mix((ring(0.07, (540, 1280, 2700), 6), 0, 1.0), (band(noise(0.12), 800, 4000) * swell(0.12, 0.3), 0.03, 0.5), (ring(0.14, (1080, 2160), 5), 0.1, 0.7))


def callin_key():
    """The game raises its pitch for each right arrow."""
    return mix((square(np.full(size(0.07), 660.0)) * decay(0.07, 0.001, 3), 0, 0.5), (ring(0.03, (2640,), 5), 0, 0.3))


def callin_ready():
    return mix(*[(square(np.full(size(0.1), f)) * decay(0.1, 0.001, 3), 0.085 * i, 0.5) for i, f in enumerate((660, 880, 1320, 1320))])


def callin_wrong():
    return low(square(line(0.28, 165, 140)) + square(line(0.28, 175, 148)), 1800) * line(0.28, 1, 1, 0)


def beacon_beep():
    return ring(0.12, (1760, 3520), 4)


def drop_falling():
    return sweep(1.2, 2100, 420) * line(1.2, 0.1, 0.6, 1) + band(noise(1.2), 300, 1800) * line(1.2, 0, 0.3, 1.2)


def forklift_crash():
    return room(mix((explosion(), 0, 0.8), *[(ring(0.6, (rand(180, 420), rand(600, 1300), rand(1500, 3200)), 5), 0.05 * i, 0.5) for i in range(5)]), 0.5, 0.2)


def forklift_horn():
    return low(saw(np.full(size(0.35), 415.0)) + saw(np.full(size(0.35), 523.0)), 3200) * line(0.35, 0, 1, 1, 1, 1, 0)


def scoop_shot():
    return mix((sweep(0.1, 180, 620) * decay(0.1, 0.002, 3), 0, 1.0), (low(noise(0.08), 1500) * decay(0.08), 0, 0.5), (ring(0.2, (2093, 3136), 6), 0.03, 0.25))


def freeze_hit():
    return mix(*[(ring(0.25, (rand(2200, 5200), rand(5300, 8000)), 6), 0.025 * i, rand(0.3, 0.8)) for i in range(7)], (high(noise(0.25), 3500) * decay(0.25), 0, 0.5))


def toilet_door():
    return mix((ring(0.12, (230, 480, 1100), 5), 0, 1.0), (low(noise(0.1), 900) * decay(0.1), 0, 1.2), (ring(0.05, (1900, 3400), 6), 0.16, 0.8))


def screech_breath():
    """The 1.2 second warning before the Screecher screams."""
    return band(noise(1.2), 900, 4200) * line(1.2, 0, 0.2, 0.5, 1) + sweep(1.2, 300, 900) * line(1.2, 0, 0.1, 0.25)


def screech():
    n = 1.1
    t = np.arange(size(n)) / s.SR
    freq = line(n, 700, 1250, 1180, 1050, 600) * (1 + 0.035 * np.sin(2 * np.pi * 17 * t))
    throat = voice(freq, "eh", "ee", 0.4, 0.4) * 4 + saw(freq) * 0.3
    return room(drive(high(throat, 500), 2) * line(n, 0, 1, 1, 0.9, 0.7, 0), 0.5, 0.25)


def megaphone():
    shout = voice(line(0.9, 150, 210, 190, 130), "ah", "oh", 0.5, 0.2) * line(0.9, 0, 1, 1, 0.8, 0) * 4
    return room(mix((drive(band(shout, 500, 3000), 5), 0.08, 1.0), (ring(0.1, (2900,), 2), 0, 0.3)), 0.6, 0.35, 3000)


def sign_slam():
    wood = ring(0.25, (165, 390, 720, 1500), 6, 0.05)
    return room(mix((drive(sweep(0.6, 120, 28) * decay(0.6), 3), 0, 1.5), (low(noise(0.5), 1300) * decay(0.5), 0, 1.6), (wood, 0, 0.8)), 0.6, 0.3, 1800)


def barricade_land():
    return room(mix(*[(ring(0.3, (rand(240, 500), rand(700, 1400), rand(1800, 2600)), 6), 0.09 * i, 0.9 - 0.18 * i) for i in range(4)], (low(noise(0.2), 900) * decay(0.2), 0, 1.3)), 0.3, 0.2)


def shield_block():
    return ring(0.3, (720, 1610, 2870, 4300), 7, 0.02) + np.pad(hit(), (0, size(0.3)))[:size(0.3)] * 0.8


def ticket():
    return mix(*[(high(noise(0.03), 2500) * decay(0.03), 0.045 * i, 0.9) for i in range(5)], (ring(0.2, (1568, 3136), 5), 0.26, 0.6))


def grab():
    return mix((ring(0.05, (900, 2100), 6), 0, 1.0), (band(noise(0.15), 300, 1500) * decay(0.15, 0.003), 0.02, 1.0))


def puddle():
    return mix(*[(sweep(0.09, rand(160, 260), rand(420, 700)) * decay(0.09, 0.004, 4), rand(0, 0.25), rand(0.4, 1)) for _ in range(6)], (low(noise(0.25), 1100) * decay(0.25), 0, 1.2))


def boss_windup():
    """Shared warning under every boss attack, so players learn it once."""
    return mix((saw(np.exp(line(0.7, np.log(90), np.log(360)))) * line(0.7, 0.1, 0.5, 1), 0, 0.5), (band(noise(0.7), 400, 2400) * line(0.7, 0, 0.3, 1), 0, 0.5))


def boss_hurt():
    return mix((hit(), 0, 1.0), (drive(sweep(0.16, 190, 60) * decay(0.16), 3), 0, 1.1))


def boss_phase():
    crack = [(ring(0.5, (rand(300, 700), rand(900, 1900), rand(2100, 4200)), 5), 0.03 * i, 0.5) for i in range(5)]
    return room(mix((explosion(), 0, 0.9), *crack, (sweep(0.9, 60, 240) * line(0.9, 0, 0.4, 0), 0.2, 0.8)), 0.8, 0.3, 2500)


def boss_down():
    pops = [(sweep(0.09, 260, 720, 190) * decay(0.09), 0.14 * i, 0.8) for i in range(6)]
    return mix(*pops, (explosion(), 0.9, 1.3), *[(ring(0.06, (rand(900, 2600),), 6), 1.2 + rand(0, 0.7), 0.2) for _ in range(12)])


def mascot_pop():
    """An inflatable lawn mascot letting go of its air."""
    t = np.arange(size(1.3)) / s.SR
    flap = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * s.phase(line(1.3, 46, 14))))
    return mix((noise(0.05) * decay(0.05, 0.0005), 0, 1.5), (band(noise(1.3), 300, 2600) * flap * line(1.3, 1, 0.8, 0), 0.03, 0.9), (sweep(1.3, 700, 160) * flap * np.exp(-2 * t), 0.03, 0.3))


def board_smash():
    return mix((ring(0.2, (260, 610, 1240), 6), 0, 1.0), (low(noise(0.12), 1600) * decay(0.12, 0.001), 0, 1.3), *[(ring(0.07, (rand(1800, 4500),), 6), 0.05 + rand(0, 0.35), 0.25) for _ in range(10)])


def van_horn():
    return room(low(saw(np.full(size(0.55), 349.0)) + saw(np.full(size(0.55), 440.0)), 2600) * line(0.55, *([0] + [1] * 14 + [0])), 0.3, 0.2)


def van_loop():
    n = 1.15
    t = np.arange(size(n)) / s.SR
    chug = np.maximum(0, np.sin(2 * np.pi * 14 * t)) ** 3
    return looped(low(saw(np.full(size(n), 56.0)), 500) * (0.5 + chug) + low(noise(n), 800) * chug * 0.8, 1.0)


def dog_bark():
    k = rand(0.9, 1.15)
    bark = lambda: drive(voice(np.exp(line(0.14, *np.log([260 * k, 480 * k, 210 * k]))), "ah", "oh", 0.5, 0.5) * swell(0.14, 0.25) * 4, 2)
    return mix((bark(), 0, 1.0), (bark(), 0.2, 0.9))


def goose_honk():
    k = rand(0.92, 1.1)
    return band(saw(line(0.24, 330 * k, 440 * k, 370 * k)), 700, 2100) * swell(0.24, 0.3) + band(noise(0.24), 900, 2500) * swell(0.24, 0.3) * 0.2


def zap():
    gate = (low(noise(0.28), 90) > 0) * 1.0
    return mix((square(line(0.28, 120, 90)) * gate * decay(0.28, 0.001, 3), 0, 0.5), (high(noise(0.28), 2500) * gate * decay(0.28, 0.001, 3), 0, 1.2))


def strike():
    """Bowling pins, for the Bowling League card."""
    return room(mix(*[(ring(0.12, (rand(650, 1100), rand(1500, 2400)), 6), 0.012 * i + rand(0, 0.12), rand(0.4, 1)) for i in range(10)], (low(noise(0.15), 700) * decay(0.15), 0, 1.0)), 0.3, 0.25)


def boing():
    t = np.arange(size(0.5)) / s.SR
    return np.sin(2 * np.pi * s.phase(line(0.5, 140, 330, 260) * (1 + 0.22 * np.sin(2 * np.pi * 21 * t) * np.exp(-5 * t)))) * decay(0.5, 0.002, 4)


def roomba_loop():
    n = 1.15
    return looped(low(saw(np.full(size(n), 180.0)), 1500) * 0.4 + band(saw(np.full(size(n), 723.0)), 600, 2000) * 0.15 + band(noise(n), 800, 3000) * 0.3, 1.0)


def dart_land():
    return mix((swing_miss()[:size(0.1)] * line(0.1, 0, 1), 0, 0.3), (ring(0.14, (310, 870, 1900), 6), 0.1, 1.0), (low(noise(0.05), 900) * decay(0.05), 0.1, 1.2))


LOOPS = {"flame_loop", "van_loop", "roomba_loop"}
SOUNDS = {f.__name__: (f, n) for f, n in (
    (propane_launch, 1), (explosion, 3), (flame_loop, 1), (loot_drop, 1), (loot_solid, 1), (loot_goated, 1), (loot_cursed, 1),
    (pack_open, 1), (equip, 1), (callin_key, 1), (callin_ready, 1), (callin_wrong, 1), (beacon_beep, 1), (drop_falling, 1),
    (forklift_crash, 1), (forklift_horn, 1), (scoop_shot, 1), (freeze_hit, 2), (toilet_door, 1), (screech_breath, 1),
    (screech, 3), (megaphone, 2), (sign_slam, 2), (barricade_land, 1), (shield_block, 2), (ticket, 1), (grab, 1), (puddle, 2),
    (boss_windup, 1), (boss_hurt, 3), (boss_phase, 1), (boss_down, 1), (mascot_pop, 1), (board_smash, 2), (van_horn, 1),
    (van_loop, 1), (dog_bark, 2), (goose_honk, 3), (zap, 2), (strike, 2), (boing, 1), (roomba_loop, 1), (dart_land, 1))}
