"""Sounds for Aura Coins and the mall."""
from synth import band, decay, mix, noise, rand, ring, room


def coin_pickup():
    """Two bright taps of metal, clearly not a Brain Cell."""
    return room(mix((ring(0.07, (1976, 3960, 5340), 7), 0, 0.8), (ring(0.3, (2637, 5290, 7100), 6), 0.055, 0.7)), 0.25, 0.15)


def coins_spent():
    """A till: the drawer, the bell, and coins that settle."""
    drawer = band(noise(0.07), 500, 3200) * decay(0.07, 0.002, 5)
    bell = ring(0.7, (2093, 4200, 5600, 8350), 5)
    settle = [(ring(0.06, (rand(2600, 4200), rand(5200, 7000)), 7), 0.16 + 0.05 * i + rand(0, 0.02), rand(0.1, 0.25)) for i in range(7)]
    return room(mix((drawer, 0, 0.9), (drawer, 0.07, 0.7), (bell, 0.09, 0.8), *settle), 0.35, 0.2)


def too_poor():
    """Two flat, empty pockets."""
    return mix((ring(0.1, (196, 311), 6), 0, 0.9), (ring(0.16, (165, 262), 6), 0.11, 0.9))


SOUNDS = {f.__name__: (f, n) for f, n in ((coin_pickup, 1), (coins_spent, 1), (too_poor, 1))}
