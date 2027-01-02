"""Writes every sound effect to assets/audio/sfx. Needs numpy and scipy.

python3 tools/sound/make_sounds.py              all of them
python3 tools/sound/make_sounds.py pop groan    only these
"""
import sys
from pathlib import Path

import numpy as np

import fight
import guns
import jackpot
import later
import mall
import synth

OUT = Path(__file__).resolve().parents[2] / "assets/audio/sfx"
SOUNDS = fight.SOUNDS | later.SOUNDS | guns.SOUNDS | mall.SOUNDS | jackpot.SOUNDS

for name in sys.argv[1:] or SOUNDS:
    recipe, versions = SOUNDS[name]
    loop = name in (*later.LOOPS, *guns.LOOPS)
    for number in range(1, versions + 1):
        file = name if versions == 1 else f"{name}_{number}"
        synth.seed(file)
        sound = synth.level(recipe(), loop)
        synth.save(OUT / f"{file}.wav", sound, loop)
        spectrum = np.abs(np.fft.rfft(sound)) ** 2
        centre = (spectrum * np.fft.rfftfreq(len(sound), 1 / synth.SR)).sum() / spectrum.sum()
        rms = 20 * np.log10(np.sqrt((sound ** 2).mean()))
        print(f"{file:18} {len(sound) / synth.SR:5.2f}s  peak {20 * np.log10(np.abs(sound).max()):5.1f} dB  average {rms:5.1f} dB  centre {centre:5.0f} Hz")
