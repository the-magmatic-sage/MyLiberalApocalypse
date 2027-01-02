"""The shots of the revolver, the flintlock and the rockets, layered from the recordings already cut by recorded.py,
and the ping of an empty clip, which is made here.

python3 tools/sound/more_guns.py
"""
import wave
from pathlib import Path

import numpy as np

import synth
from synth import SR, decay, drive, high, low, mix, noise, ring, size, swell

OUT = Path(__file__).resolve().parents[2] / "assets/audio/sfx"


def done(name, pitch=1.0, length=None):
    """A finished sound of the game, slower or faster."""
    with wave.open(str(OUT / f"{name}.wav")) as file:
        x = np.frombuffer(file.readframes(file.getnframes()), "<i2") / 32768
        x = np.interp(np.arange(0, len(x) - 1, file.getframerate() / SR * pitch), np.arange(len(x)), x)
    if length:
        x = x[:size(length)].copy()
        fade = len(x) // 3
        x[-fade:] *= np.linspace(1, 0, fade) ** 2
    return x / np.abs(x).max()


def magnum(i):
    """Sharper than a pistol, with the chest of a rifle."""
    return drive(mix((done(f"shot_pistol_{i + 1}", 0.8), 0, 1.0), (done(f"shot_sniper_{i % 2 + 1}", 1.15, 0.5), 0, 0.75)), 1.5)


def musket(i):
    """The pan goes first, then the barrel, and a lot of smoke comes out with it."""
    fizz = high(noise(0.12), 2500) * decay(0.12) * 0.25
    return drive(mix((fizz, 0, 1.0), (done(f"shot_shotgun_{i + 1}", 0.74, 0.9), 0.05, 1.0), (low(done(f"explosion_{i + 1}", 1.3, 0.7), 900), 0.05, 0.6)), 1.5)


def rocket(i):
    """The bang that throws it out of the tube, and the motor going away."""
    motor = low(high(noise(1.1), 350), 3200) * swell(1.1, 0.12)
    return drive(mix((done(f"shot_launcher_{i + 1}", 0.75), 0, 0.9), (done(f"explosion_{i + 1}", 1.6, 0.45), 0, 0.7), (motor, 0.03, 0.5)), 1.5)


def ping(i):
    """A spring steel clip thrown out of the top."""
    return mix((ring(0.9, [2710, 4120, 5930, 8240], 7.0), 0, 1.0), (done("dry_click_1", 1.4), 0, 0.4))


for name, recipe, versions in (("shot_magnum", magnum, 3), ("shot_musket", musket, 2), ("shot_rocket", rocket, 2), ("ping", ping, 1)):
    for i in range(versions):
        synth.save(OUT / (f"{name}.wav" if versions == 1 else f"{name}_{i + 1}.wav"), synth.level(recipe(i)))
