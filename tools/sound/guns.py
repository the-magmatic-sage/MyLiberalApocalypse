"""The laser sight, made in code. The guns themselves are recordings: see recorded.py."""
import numpy as np

from synth import SR, band, decay, high, looped, mix, noise, ring, size, sweep


def clack(pitch=1.0, seconds=0.06, weight=0.6):
    """Two steel parts meeting: a tick, a short ring and a dull knock."""
    steel = ring(seconds, [1900 * pitch, 2870 * pitch, 4300 * pitch, 6100 * pitch], 9, 0.05)
    knock = sweep(seconds, 420 * pitch, 190 * pitch) * decay(seconds, 0.0005, 9)
    tick = high(noise(0.012), 2500) * decay(0.012, 0.0003, 6)
    return mix((steel, 0, 0.35), (knock, 0, weight), (tick, 0, 1.4))


def laser_on():
    """A switch, then the diode winding up."""
    whine = sweep(0.22, 1800, 5200, 5600) * np.sin(np.linspace(0, np.pi, size(0.22))) ** 0.7
    return mix((clack(1.8, 0.03, 0.2), 0, 0.9), (whine, 0.015, 0.22), (sweep(0.22, 240, 480) * decay(0.22, 0.02, 4), 0.015, 0.25))


def laser_loop():
    """Barely there: mains hum and a thin electric edge."""
    t = np.arange(size(1.7)) / SR
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((120, 0.5), (240, 0.4), (360, 0.25), (2400, 0.06), (4800, 0.05)))
    return looped(hum * (1 + 0.15 * np.sin(2 * np.pi * 7 * t)) + band(noise(1.7), 3000, 7000) * 0.05, 1.5)


SOUNDS = {"laser_on": (laser_on, 1), "laser_loop": (laser_loop, 1)}
LOOPS = ("laser_loop",)
