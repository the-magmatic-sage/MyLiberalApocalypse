"""Recipes for the slot machine that shows the best upgrades."""
from synth import band, decay, high, low, mix, noise, rand, ring, room, sweep


def reel_tick():
    """A wooden peg past a leather flap."""
    return mix((band(noise(0.03), 900, 3200) * decay(0.03, 0.0005), 0, 1.0), (ring(0.03, (1250, 2100), 6), 0, 0.4))


def reel_stop():
    """A heavy till drawer hitting its end."""
    return mix((low(noise(0.1), 900) * decay(0.1, 0.001), 0, 1.5), (sweep(0.14, 190, 70) * decay(0.14, 0.001), 0, 1.1),
               (ring(0.18, (620, 1490, 2630), 6), 0.01, 0.4))


def jackpot():
    """A shop bell that will not stop, a rising run of bells, and nails poured into a tin."""
    run = [(ring(0.8, (f, f * 2, f * 3.01), 5), 0.09 * i, 0.8) for i, f in enumerate((587, 740, 880, 1175, 1480, 1760))]
    bell = [(ring(0.12, (2093, 3322, 4710), 5), 0.5 + 0.07 * i, 0.35 * (1 - i / 16)) for i in range(14)]
    nails = [(ring(0.07, (rand(2600, 5200), rand(5200, 8000)), 6), rand(0.25, 1.5), rand(0.08, 0.22)) for _ in range(45)]
    thump = [(low(noise(0.2), 500) * decay(0.2, 0.001), 0, 1.4), (high(noise(0.5), 5000) * decay(0.5), 0, 0.25)]
    return room(mix(*run, *bell, *nails, *thump), 0.6, 0.25)


SOUNDS = {"reel_tick": (reel_tick, 3), "reel_stop": (reel_stop, 1), "jackpot": (jackpot, 1)}
