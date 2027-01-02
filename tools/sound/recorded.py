"""Cuts and layers real recordings into the gun, reload, casing and melee sounds.

python3 tools/sound/recorded.py FOLDER [sound ...]

FOLDER holds the recordings as mono 44.1 kHz WAV files named by their Freesound number, such as 522531.wav.
All of them are CC0 (no rights reserved). They stay out of the repository; only the finished sounds are in it.
CREDITS_AND_DISCLOSURES.md lists who recorded what.
"""
import sys
import wave
from pathlib import Path

import numpy as np

import synth
from synth import SR, drive, high, low, mix, size

OUT = Path(__file__).resolve().parents[2] / "assets/audio/sfx"
FOLDER = Path(sys.argv[1])


def cut(number, length, at=0.0, hold=0.35, pitch=1.0, search=0.0, hard=False):
    """One event out of a recording: from just before its attack, `length` seconds, fading after `hold` of it.
    With `at`, the attack is looked for from there on. `hard` skips the small noises before a bang. Loudest sample is 1."""
    with wave.open(str(FOLDER / f"{number}.wav")) as file:
        x = np.frombuffer(file.readframes(file.getnframes()), "<i2") / 32768
    x = x[int(at * SR):]
    near = np.abs(x[:int((search or (0.12 if at else len(x) / SR)) * SR)])
    if hard:
        near = np.sqrt(np.convolve(near ** 2, np.ones(132) / 132, "same"))
    start = max(0, int(np.argmax(near > near.max() * (0.45 if hard else 0.15))) - 90)
    if pitch != 1.0:
        x = np.interp(np.arange(start, min(len(x) - 1, start + length * pitch * SR * 1.01), pitch), np.arange(len(x)), x)
        start = 0
    x = x[start:start + size(length)].copy()
    steady = int(len(x) * hold)
    x[steady:] *= np.cos(np.linspace(0, np.pi / 2, len(x) - steady)) ** 2
    x[:45] *= np.linspace(0, 1, 45)
    return x / np.abs(x).max()


def bang(number, length, **more):
    return cut(number, length, hard=True, **more)


def shot(crack, body, length, push=1.4, room=None):
    """crack: close to the muzzle. body: from a few metres, with the boom in it. room: what comes back, or None."""
    parts = [(crack, 0, 0.9), (body, 0, 1.0)]
    if room is not None:
        parts.append((room, 0.02, 0.3))
    return drive(mix(*parts), push)[:size(length)]


PISTOL, UZI, M249 = (522531, 522532, 522533, 522535), (522433, 522435, 522432), (522529, 522358, 522357)
AR_CLOSE, AK_CLOSE = (492712, 492672, 492718, 492267), (493805, 493616, 493805, 493616)
PUMP_GUN, SNIPER = (522282, 522284, 522285), (522259, 522260, 522429)
SHELLS = (522482, 522443, 522447, 522497, 522439, 522486)
BODY = (522501, 522502, 522503)


def pistol(i):
    return shot(bang(PISTOL[i], 0.3), bang(M249[i % 3], 0.22, pitch=1.25) * 0.55, 0.34, 1.5)


def smg(i):
    return shot(bang(UZI[i % 3], 0.16), bang(M249[(i + 1) % 3], 0.13, pitch=1.35) * 0.45, 0.17, 1.4)


def carbine(i):
    return shot(bang(AR_CLOSE[i], 0.12) * 0.7, mix((bang(M249[i % 3], 0.2, pitch=1.12), 0, 0.8), (bang(PISTOL[i], 0.2), 0, 0.55)), 0.22, 1.6)


def rifle(i):
    return shot(bang(AK_CLOSE[i], 0.12, pitch=1 - 0.03 * (i % 2)) * 0.7,
        mix((bang(M249[i % 3], 0.3, pitch=0.92), 0, 0.9), (bang(SNIPER[i % 3], 0.3, pitch=1.1), 0, 0.6)), 0.32, 1.7)


def lmg(i):
    return shot(bang(AR_CLOSE[3 - i], 0.1, pitch=0.9) * 0.5, bang(M249[i % 3], 0.24, pitch=(1.0, 1.0, 1.0, 0.96)[i]), 0.25, 1.7)


def shotgun(i):
    return shot(bang(PUMP_GUN[i], 0.8, hold=0.2), bang(SNIPER[i], 0.4, pitch=0.85) * 0.5, 0.8, 1.8)


def sniper(i):
    return shot(bang(AK_CLOSE[i], 0.12, pitch=0.85) * 0.6, bang(SNIPER[1 + i], 1.3, hold=0.15), 1.3, 1.8)


def launcher(i):
    """The hollow thump of a 40 mm round, with a little more chest than the microphone caught."""
    tube = cut((162401, 162402)[i], 0.42)
    return drive(mix((tube, 0, 1.0), (low(bang(PUMP_GUN[i], 0.35, pitch=0.8), 260), 0, 0.9)), 1.4)


def quiet(i):
    """One round out of a burst from a silenced submachine gun, and the action that it lets you hear."""
    hush = high(cut(257364, 0.1, (0.11, 0.37, 0.55, 0.98)[i], search=0.05), 120)
    return mix((hush, 0, 0.8), (cut(627087, 0.17, pitch=1 + 0.04 * i), 0, 0.8), (cut(522489, 0.1, 0.45), 0.012, 0.16))


def quiet_heavy(i):
    return mix((cut(182815, 0.24, (1.0, 3.0, 1.0)[i], search=0.06, pitch=(1, 1, 0.93)[i]), 0, 0.8), (cut(627087, 0.26, pitch=0.8), 0, 0.9))


def tail(number, length, pitch=1.0):
    """Only what comes back from the far houses: the shot itself is cut off."""
    x = bang(number, length + 0.07, hold=0.1, pitch=pitch)[size(0.07):]
    x[:size(0.05)] *= np.linspace(0, 1, size(0.05))
    return x


def boom(i):
    """Both barrels: a side-by-side on a clay range over a 12 gauge up close."""
    return drive(mix((bang(PUMP_GUN[(i + 1) % 3], 0.95, hold=0.2, pitch=0.86), 0, 1.0),
        (bang(PUMP_GUN[i], 0.5, pitch=0.92), 0.011, 0.7), (cut((387337, 381526, 387337)[i], 0.7), 0, 0.5)), 2.0)


def explosion(i):
    return drive(mix((cut(609587, 2.2, hold=0.1, pitch=(1.0, 0.88, 1.1)[i]), 0, 1.0), (low(bang(PUMP_GUN[i], 0.6, pitch=0.6), 400), 0, 0.7)), 1.5)


def rack(i):
    return cut((522490, 522536)[i], 0.45, 0.4, 0.7, search=0.2)


def bolt(i):
    """Back and forward again."""
    return mix((cut((522251, 522252)[i], 0.22, 0.12, 0.7, search=0.2), 0, 0.9), (cut((522253, 522248)[i], 0.25, 0.26, 0.7, search=0.2), 0.16, 1.0))


def chop(i):
    return mix((cut(BODY[i], 0.35), 0, 1.0), (high(cut(151472, 0.3, (4.1, 6.6, 12.65)[i]), 900), 0, 0.3))


def crack(i):
    return drive(mix((cut((522547, 522550, 522548)[i], 0.25), 0, 1.0), (cut(560258, 0.2, 3.1, pitch=1 + 0.08 * i), 0, 0.8), (cut(BODY[i], 0.2), 0.006, 0.6)), 1.5)


def clang(i):
    return mix((cut(151456, 0.6, (3.75, 8.5, 14.43)[i], 0.15, pitch=0.8), 0, 0.8), (cut(BODY[2 - i], 0.3), 0, 0.8))


def nail(i):
    """A pneumatic nailer: the driver's bang and its puff of air."""
    return drive(bang(535621, 0.19, at=(0.84, 2.86, 5.73, 7.15)[i]), 1.3)


def heavy_hit(i):
    """Under every melee weapon: weight landing on a body."""
    return drive(mix((cut((522505, 522316, 522313)[i], 0.4, pitch=0.85), 0, 1.0), (cut(BODY[i], 0.3, pitch=0.9), 0.004, 0.7)), 1.5)


def crate_land(i):
    """A heavy wooden box hitting the street: wood, the thump under it, and its metal straps."""
    return drive(mix((cut(522505, 0.5, pitch=0.62), 0, 1.0), (low(bang(609587, 0.5, hold=0.1), 220), 0, 0.8), (cut(52202, 0.3, 5.37, 0.4, pitch=0.7), 0.01, 0.4)), 1.6)


def crate_open(i):
    """Two latches, then the lid cracks open."""
    return mix((cut(522464, 0.2, hold=0.5), 0, 0.6), (cut(522366, 0.2, 1.5, 0.5), 0.09, 0.7), (cut(560258, 0.35, 3.1, 0.5, pitch=0.75), 0.17, 0.9), (cut(522547, 0.3, pitch=0.7), 0.17, 0.6))


SOUNDS = {
    "crate_land": (crate_land, 1), "crate_open": (crate_open, 1),
    "nail_shot": (nail, 4), "hit": (lambda i: cut((522501, 522502, 522504, 522503)[i], 0.13), 4), "swing_hit": (heavy_hit, 3),
    "weapon_swap": (lambda i: cut(613703, 0.45, hold=0.6), 1),
    "shot_pistol": (pistol, 4), "shot_smg": (smg, 4), "shot_carbine": (carbine, 4), "shot_rifle": (rifle, 4), "shot_lmg": (lmg, 4),
    "shot_shotgun": (shotgun, 3), "shot_sniper": (sniper, 2), "shot_launcher": (launcher, 2), "boom_shot": (boom, 3),
    "shot_quiet": (quiet, 4), "shot_quiet_heavy": (quiet_heavy, 3), "explosion": (explosion, 3),
    "tail_light": (lambda i: tail((522270, 522272)[i], 0.8, 1.1), 2), "tail_heavy": (lambda i: tail((522271, 522273)[i], 1.3), 2),
    "mag_out": (lambda i: cut((171208, 379982)[i], 0.3, (0.48, 0.28)[i], 0.6), 2),
    "mag_in": (lambda i: high(cut((171209, 588734)[i], 0.3, (1.18, 1.32)[i], 0.6), 90), 2),
    "rack": (rack, 2), "rack_bolt": (bolt, 2), "boom_pump": (lambda i: cut((522485, 522492, 522493)[i], 0.6, 0.15, 0.7, search=0.3), 3),
    "belt": (lambda i: cut(522367, 0.7, 2.0, 0.7), 1),
    "cover_open": (lambda i: cut(522464, 0.3, hold=0.6), 1), "cover_close": (lambda i: cut(522366, 0.35, 1.5, 0.6), 1),
    "shell_in": (lambda i: cut((522283, 522494, 522487)[i], 0.35, (1.78, 0.3, 0.5)[i], 0.6), 3),
    "grenade_in": (lambda i: cut((522288, 522286)[i], 0.35, (0.9, 2.32)[i], 0.6, pitch=0.8), 2),
    "cylinder_open": (lambda i: cut(177863, 0.3, 0.72, 0.6, pitch=0.85), 1), "cylinder_close": (lambda i: cut(177863, 0.4, 2.86, 0.5, pitch=0.85), 1),
    "break_open": (lambda i: cut(52202, 0.4, 0.34, 0.6), 1), "break_close": (lambda i: cut(52202, 0.4, 5.37, 0.6), 1),
    "dry_click": (lambda i: cut((522449, 522416)[i], 0.16, hold=0.6), 2),
    "case_brass": (lambda i: cut(SHELLS[i], 0.9, hold=0.75), 6),
    "case_shell": (lambda i: cut((436070, 147261, 147261)[i], 0.95, (1.55, 2.69, 6.5)[i], 0.7), 3),
    "mag_drop": (lambda i: cut(123010, 0.45, (5.15, 14.45)[i], 0.6), 2),
    "melee_chop": (chop, 3), "melee_crack": (crack, 3), "melee_clang": (clang, 3),
}

for name in sys.argv[2:] or SOUNDS:
    recipe, versions = SOUNDS[name]
    for i in range(versions):
        file = name if versions == 1 else f"{name}_{i + 1}"
        sound = synth.level(recipe(i))
        synth.save(OUT / f"{file}.wav", sound)
        power = np.abs(np.fft.rfft(sound)) ** 2
        centre = (power * np.fft.rfftfreq(len(sound), 1 / SR)).sum() / power.sum()
        print(f"{file:18} {len(sound) / SR:5.2f}s  average {20 * np.log10(np.sqrt((sound ** 2).mean())):5.1f} dB  centre {centre:5.0f} Hz")
