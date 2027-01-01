"""Gunshots, silencers, reloads and the laser sight. Like the rest, all maths and no recordings.

A shot is built the way a real one reaches the ear: the crack of the round, the blast out of the
muzzle, a thump in the chest, the action slamming, and the sound coming back off the houses.
"""
import numpy as np

from synth import SR, band, decay, drive, high, looped, low, mix, noise, rand, ring, size, sweep


def clack(pitch=1.0, seconds=0.06, weight=0.6):
    """Two steel parts meeting: a tick, a short ring and a dull knock."""
    steel = ring(seconds, [1900 * pitch, 2870 * pitch, 4300 * pitch, 6100 * pitch], 9, 0.05)
    knock = sweep(seconds, 420 * pitch, 190 * pitch) * decay(seconds, 0.0005, 9)
    tick = high(noise(0.012), 2500) * decay(0.012, 0.0003, 6)
    return mix((steel, 0, 0.35), (knock, 0, weight), (tick, 0, 1.4))


def scrape(seconds, a=1200, b=5200):
    """Something sliding along steel, with the grit of a spring in it."""
    grit = 0.55 + 0.45 * np.sin(np.cumsum(np.linspace(0.02, 0.05, size(seconds))) * rand(0.9, 1.1))
    return band(noise(seconds), a, b) * np.sin(np.linspace(0, np.pi, size(seconds))) * grit


def pressure(seconds, width):
    """The pressure wave of a blast: an instant push, then a longer, weaker pull."""
    t = np.arange(size(seconds)) / SR
    return (1 - t / width) * np.exp(-1.6 * t / width)


def outdoors(seconds, bright=2600, slaps=3):
    """What comes back: a few walls, then a long dark roll that loses its top end."""
    roll = low(noise(seconds), bright * 0.35) * decay(seconds, 0.03, 5.5) * 1.6
    air = band(noise(seconds), 400, bright) * decay(seconds, 0.02, 10)
    parts = [(roll, 0, 1.0), (air, 0, 0.5)]
    for i in range(slaps):
        slap = band(noise(0.07), 250, bright / (1 + 0.4 * i)) * decay(0.07, 0.004, 5)
        parts.append((slap, rand(0.05, 0.08) * (i + 1) * 1.3, 0.9 / (1 + i)))
    return mix(*parts)


def shot(crack, blast, thump, pitch, length, action=0.0, tail=0.2, tail_length=0.35, hard=2.6):
    """crack, blast, thump, action and tail are loudnesses. pitch moves the blast up or down."""
    top = high(noise(0.03), 2400) * decay(0.03, 0.0002, 7) + 1.3 * np.pad(pressure(0.004, 0.0004), (0, size(0.03) - size(0.004)))
    push = low(noise(length), 1900 * pitch, 1) * decay(length, 0.0006, 7) * 2.2 + pressure(length, 0.0045 / pitch) * 1.2
    grit = band(noise(length), 300 * pitch, 3200 * pitch) * decay(length, 0.0005, 10)
    chest = sweep(length * 1.3, 190 * pitch, 75 * pitch, 42 * pitch) * decay(length * 1.3, 0.001, 5.5)
    front = drive(mix((top, 0, crack), (push, 0, blast), (grit, 0, blast * 2.1), (chest, 0.001, thump)), hard)
    parts = [(front, 0, 1.0), (outdoors(tail_length), 0.018, tail)]
    if action:
        parts += [(clack(rand(0.9, 1.05)), rand(0.03, 0.036), action), (clack(rand(1.1, 1.25), 0.04), rand(0.062, 0.07), action * 0.8)]
    return mix(*parts)


def shot_pistol():
    return shot(1.1, 0.9, 0.8, 1.15, 0.11, 0.16, 0.24, 0.45)


def shot_smg():
    return shot(0.8, 0.8, 0.75, 1.3, 0.07, 0.2, 0.12, 0.16)


def shot_carbine():
    return shot(1.5, 0.95, 0.85, 1.05, 0.09, 0.15, 0.17, 0.22, 3.2)


def shot_rifle():
    return shot(1.2, 1.15, 1.15, 0.8, 0.13, 0.2, 0.22, 0.3, 3.2)


def shot_lmg():
    return shot(1.2, 1.1, 1.0, 0.88, 0.1, 0.28, 0.15, 0.2, 3.2)


def shot_shotgun():
    return shot(0.7, 1.5, 1.5, 0.62, 0.24, 0, 0.34, 0.8, 3.6)


def shot_sniper():
    return shot(1.9, 1.5, 1.6, 0.55, 0.28, 0.1, 0.5, 1.7, 4.2)


def shot_launcher():
    tube = ring(0.22, [165, 330, 520], 7, 0.03)
    cough = low(noise(0.16), 900) * decay(0.16, 0.003, 6) * 2
    drop = sweep(0.2, 230, 70) * decay(0.2, 0.002, 5)
    return mix((drive(mix((cough, 0, 1.0), (drop, 0, 1.3), (tube, 0.004, 0.5)), 2.0), 0, 1.0), (outdoors(0.5, 1500), 0.02, 0.16),
        (clack(0.7), 0.09, 0.2))


def shot_quiet():
    """Most of the blast is trapped in the can, so the action is what you hear."""
    puff = band(noise(0.09), 260, 2400) * decay(0.09, 0.002, 7)
    thud = sweep(0.07, 210, 90) * decay(0.07, 0.001, 6)
    return mix((puff, 0, 1.0), (thud, 0, 0.55), (clack(1.0), 0.016, 0.38), (clack(1.25, 0.04), 0.05, 0.3))


def shot_quiet_heavy():
    """A rifle still cracks past the sound barrier, but only a little."""
    puff = band(noise(0.16), 180, 1900) * decay(0.16, 0.002, 6)
    snap = high(noise(0.02), 3000) * decay(0.02, 0.0003, 7)
    thud = sweep(0.13, 170, 62) * decay(0.13, 0.001, 5)
    return mix((drive(mix((puff, 0, 1.2), (thud, 0, 1.0)), 1.6), 0, 1.0), (snap, 0, 0.35), (clack(0.85), 0.03, 0.25), (outdoors(0.4, 1500), 0.03, 0.1))


def tail_light():
    return outdoors(0.9, 3200, 4)


def tail_heavy():
    return outdoors(1.6, 2200, 5)


def mag_out():
    return mix((clack(1.2, 0.04), 0, 0.9), (scrape(0.11, 900, 3800), 0.025, 0.8), (clack(0.6, 0.05, 0.9), 0.12, 0.35))


def mag_in():
    return mix((scrape(0.08, 800, 3400), 0, 0.6), (clack(0.75, 0.08, 1.1), 0.08, 1.2), (clack(1.5, 0.04), 0.105, 0.7))


def rack():
    back = mix((scrape(0.09, 1300, 6000), 0, 0.9), (clack(0.95, 0.06), 0.085, 0.8))
    home = mix((scrape(0.05, 1800, 7000), 0, 0.7), (clack(0.8, 0.09, 1.0), 0.045, 1.3))
    return mix((back, 0, 1.0), (home, 0.15, 1.0))


def belt():
    links = [(ring(0.05, [3100 * rand(0.9, 1.1), 4700, 6900], 9, 0.06), i * 0.032 + rand(0, 0.01), rand(0.3, 0.6)) for i in range(8)]
    return mix(*links, (scrape(0.25, 1800, 6500), 0, 0.3))


def cover_open():
    return mix((clack(1.3, 0.04), 0, 0.8), (scrape(0.12, 600, 2600), 0.03, 0.7), (clack(0.6, 0.09, 0.9), 0.15, 0.6))


def cover_close():
    return mix((scrape(0.07, 600, 2600), 0, 0.5), (clack(0.5, 0.14, 1.4), 0.07, 1.4), (clack(1.1, 0.05), 0.1, 0.6))


def shell_in():
    plastic = band(noise(0.05), 500, 2200) * decay(0.05, 0.002, 6)
    return mix((plastic, 0, 0.9), (scrape(0.08, 700, 2800), 0.01, 0.6), (clack(1.1, 0.06), 0.085, 1.0))


def grenade_in():
    hollow = ring(0.12, [310, 590, 980], 6, 0.04)
    return mix((scrape(0.09, 400, 1800), 0, 0.8), (hollow, 0.08, 0.7), (clack(0.55, 0.08, 1.2), 0.085, 0.9))


def cylinder_open():
    return mix((clack(0.9, 0.06), 0, 1.0), (scrape(0.14, 500, 2200), 0.04, 0.6), (clack(0.5, 0.1, 1.1), 0.17, 0.7))


def cylinder_close():
    ticks = [(clack(1.6, 0.03, 0.2), i * 0.035, 0.35) for i in range(5)]
    return mix(*ticks, (clack(0.5, 0.13, 1.4), 0.19, 1.4))


def break_open():
    return mix((clack(1.1, 0.05), 0, 1.0), (scrape(0.13, 500, 2400), 0.03, 0.6), (clack(0.55, 0.12, 1.2), 0.15, 0.9))


def break_close():
    return mix((clack(0.45, 0.16, 1.6), 0.0, 1.5), (clack(1.2, 0.05), 0.02, 0.8))


def dry_click():
    return mix((clack(1.5, 0.035, 0.3), 0, 1.0), (clack(0.9, 0.04, 0.4), 0.02, 0.4))


def bounces(hit, first, count):
    """Smaller and quicker each time."""
    parts, at, loud = [], 0.0, 1.0
    for _ in range(count):
        parts.append((hit(), at, loud))
        at, first, loud = at + first, first * 0.6, loud * 0.55
    return mix(*parts)


def case_brass():
    pitch = rand(0.9, 1.15)
    return bounces(lambda: ring(0.16, [3900 * pitch, 6300 * pitch, 8900 * pitch], 8, 0.02), rand(0.07, 0.1), 4)


def case_shell():
    return bounces(lambda: mix((band(noise(0.04), 700, 2600) * decay(0.04, 0.001, 7), 0, 1.0),
        (ring(0.06, [2300, 3900], 9, 0.05), 0, 0.3)), rand(0.08, 0.11), 3)


def mag_drop():
    return bounces(lambda: mix((clack(0.5, 0.08, 1.2), 0, 1.0), (band(noise(0.06), 200, 1200) * decay(0.06, 0.001, 6), 0, 0.8)), 0.12, 3)


def laser_on():
    """A switch, then the diode winding up."""
    whine = sweep(0.22, 1800, 5200, 5600) * np.sin(np.linspace(0, np.pi, size(0.22))) ** 0.7
    return mix((clack(1.8, 0.03, 0.2), 0, 0.9), (whine, 0.015, 0.22), (sweep(0.22, 240, 480) * decay(0.22, 0.02, 4), 0.015, 0.25))


def laser_loop():
    """Barely there: mains hum and a thin electric edge."""
    t = np.arange(size(1.7)) / SR
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((120, 0.5), (240, 0.4), (360, 0.25), (2400, 0.06), (4800, 0.05)))
    return looped(hum * (1 + 0.15 * np.sin(2 * np.pi * 7 * t)) + band(noise(1.7), 3000, 7000) * 0.05, 1.5)


def melee_clang():
    """A hammer head: a bell with a short temper."""
    pitch = rand(0.92, 1.08)
    return mix((ring(0.5, [640 * pitch, 1510 * pitch, 2480 * pitch, 3870 * pitch], 7, 0.03), 0, 0.9), (clack(0.5, 0.1, 1.4), 0, 1.2))


def melee_crack():
    """Hard wood on a hard head."""
    pitch = rand(0.9, 1.1)
    wood = ring(0.12, [520 * pitch, 1180 * pitch, 1730 * pitch], 12, 0.15)
    return drive(mix((wood, 0, 1.2), (high(noise(0.015), 1800) * decay(0.015, 0.0002, 6), 0, 1.3), (sweep(0.1, 300, 90) * decay(0.1, 0.001, 7), 0, 0.9)), 2.2)


def melee_chop():
    """A blade: a thin ring of steel, then something like a cabbage."""
    pitch = rand(0.93, 1.07)
    steel = ring(0.3, [2950 * pitch, 4480 * pitch, 7100 * pitch], 8, 0.02)
    wet = band(noise(0.13), 300, 2200) * decay(0.13, 0.004, 5) * (0.6 + 0.4 * np.sin(np.arange(size(0.13)) * 0.011))
    return mix((steel, 0, 0.35), (drive(wet, 2.5), 0.012, 1.2), (sweep(0.1, 210, 70) * decay(0.1, 0.001, 6), 0.01, 0.9))


SOUNDS = {recipe.__name__: (recipe, versions) for recipe, versions in (
    (shot_pistol, 4), (shot_smg, 4), (shot_carbine, 4), (shot_rifle, 4), (shot_lmg, 4), (shot_shotgun, 3), (shot_sniper, 2),
    (shot_launcher, 2), (shot_quiet, 4), (shot_quiet_heavy, 3), (tail_light, 2), (tail_heavy, 2), (mag_out, 2), (mag_in, 2),
    (rack, 2), (belt, 1), (cover_open, 1), (cover_close, 1), (shell_in, 3), (grenade_in, 2), (cylinder_open, 1), (cylinder_close, 1),
    (break_open, 1), (break_close, 1), (dry_click, 1), (case_brass, 4), (case_shell, 2), (mag_drop, 2), (laser_on, 1), (laser_loop, 1),
    (melee_clang, 3), (melee_crack, 3), (melee_chop, 3),
)}
LOOPS = ("laser_loop",)
