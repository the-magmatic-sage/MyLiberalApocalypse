"""The soundtrack, written note by note. Run: python3 tools/music/songs.py [names]

One tune ties it together: THEME. It is a march on the title, a battle hymn in the last stand,
and turns major at sunrise. See README.md in this folder.
"""
import multiprocessing
import pathlib
import subprocess
import sys
import tempfile

import numpy as np
import soundfile

from studio import (SR, Desk, amp, band, bump, crack, each_bar, fold, hits, kick, line, loudness, pitch, plucked, riser, rng, room,
                    root, saw_bass, shake, struck, tremolo, voiced)

OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "audio"

# General MIDI instrument numbers in the FluidR3 library
STEEL, MUTED, UPRIGHT, PICKED = 25, 28, 32, 34
TREMOLO, PIZZ, TIMPANI, STRINGS = 44, 45, 47, 48
CHOIR, TRUMPET, TROMBONE, TUBA, HORNS, BRASS = 52, 56, 57, 58, 60, 61
BELLS, GLOCK, HARMONICA, ORGAN, TAIKO = 14, 9, 22, 19, 116
ROOM_KIT, POWER_KIT, MARCH_KIT = 8, 16, 48
KICK, SNARE, CLAP, HAT, RIDE, CRASH, TOM_LOW, TOM_MID, TOM_HIGH = 36, 38, 39, 42, 51, 49, 41, 45, 48

THEME = """D4:1.5 E4:.5 F4:1 A4:1 | Bb4:1.5 A4:.5 F4:2 | C5:1.5 A4:.5 F4:1 A4:1 | G4:3 E4:1 |
           D4:1.5 E4:.5 F4:1 A4:1 | D5:1.5 C5:.5 Bb4:1 F4:1 | G4:1 Bb4:1 A4:1 G4:1 | A4:2 C#5:1 E5:1"""
THEME_CHORDS = "Dm Bb F C Dm Bb Gm A"
ANSWER = """Bb4:2 D5:2 | A4:3 F4:1 | G4:1 A4:1 C#5:1 E5:1 | D5:4 |
            F5:2 D5:1 Bb4:1 | C5:2 A4:2 | Bb4:1 A4:1 G4:1 Bb4:1 | A4:4"""
ANSWER_CHORDS = "Gm Dm A Dm Bb F Gm A"


def up(notes, shift):
    return [(a, l, p + shift, v) for a, l, p, v in notes]


def soft(notes, scale):
    return [(a, l, p, v * scale) for a, l, p, v in notes]


def held(chords, low, bar=0, vel=84, shift=0):
    """Whole-bar chords."""
    return [(at, 4.0, p + shift, vel) for at, name in each_bar(chords, bar) for p in voiced(name, low)]


def driven(chords, pattern, low, bar=0, vel=100, shift=0, shape="5", length=None, per_beat=4):
    """A repeated rhythm on each bar's chord. shape: 5 = root and fifth, 1 = root, full = whole chord."""
    notes = []
    for at, name in each_bar(chords, bar):
        base = root(name, low)
        keys = {"1": [base], "5": [base, base + 7, base + 12], "full": voiced(name, low)}[shape]
        for beat, level in hits(pattern, at, 4, per_beat):
            notes += [(beat, length or 1 / per_beat, k + shift, vel * level) for k in keys]
    return notes


def climb(chords, steps, low, bar=0, vel=88, shift=0, per_beat=4):
    """Fast broken chords. steps index into the stacked chord."""
    notes = []
    for at, name in each_bar(chords, bar):
        stack = voiced(name, low) + [p + 12 for p in voiced(name, low)]
        for i in range(4 * per_beat):
            accent = 1.0 if i % per_beat == 0 else 0.78
            notes.append((at + i / per_beat, 1 / per_beat, stack[steps[i % len(steps)]] + shift, vel * accent))
    return notes


def beat(bar, bars, **patterns):
    """Drum patterns by name, four hits to a beat."""
    names = dict(kick=KICK, snare=SNARE, clap=CLAP, hat=HAT, ride=RIDE, crash=CRASH, low=TOM_LOW, mid=TOM_MID, high=TOM_HIGH)
    return [(at, 0.2, names[name], 112 * level) for name, pattern in patterns.items() for at, level in hits(pattern, bar * 4.0, bars * 4.0)]


def crashes(*bars):
    return [(bar * 4.0, 2.0, CRASH, 104) for bar in bars]


def fill(bar):
    """One bar of toms and snare that leads into the next section."""
    return ([(bar * 4 + i / 4, 0.2, key, 88 + 2 * i) for i, key in
             enumerate([SNARE] * 4 + [TOM_HIGH] * 4 + [TOM_MID] * 4 + [TOM_LOW] * 4)])


def only(drums, *names):
    return [n for n in drums if n[2] in names]


def without(drums, *names):
    return [n for n in drums if n[2] not in names]


def drum_bus(desk, drums, level, layer="calm", program=POWER_KIT):
    """A sampled kit with our own kick and snare underneath for weight."""
    desk.play(drums, program, level, drums=True, wet=0.1, layer=layer, loose=0.002)
    for key, sound, under in ((KICK, kick(), 2), (SNARE, crack(), 6)):
        times = [(at, vel / 127) for at, _, k, vel in drums if k == key]
        if times:
            desk.add(struck(times, desk.bpm, desk.beats, sound), level - under, wet=0.05, layer=layer)


def wall_of_guitars(desk, notes, level, layer="calm", **tone):
    """The same part played twice and spread left and right."""
    for side in (-1, 1):
        take = plucked(notes, desk.bpm, desk.beats, loose=0.008, **{"bright": 0.75, "sustain": 0.998, **tone})
        desk.add(amp(fold(take, desk.n)), level, pan=0.8 * side, wet=0.06, layer=layer, width=0)


def lead_amp(desk, notes, level, layer="calm", bend=1.0, **mix):
    take = plucked(notes, desk.bpm, desk.beats, bend=bend, bright=0.85, sustain=0.9988, pick=0.22, ring=0.15)
    desk.add(bump(amp(fold(take, desk.n), 9), 1100, 3), level, layer=layer, **{"wet": 0.35, "width": 0, **mix})


def twang(desk, notes, level, layer="calm", bend=0.6, **mix):
    """Lonely desert guitar: bright strings, tremolo and a lot of reverb."""
    take = plucked(notes, desk.bpm, desk.beats, bend=bend, bright=0.8, sustain=0.9985, pick=0.09, ring=0.9)
    sound = bump(band(fold(take, desk.n), 90, 6500), 2400, 4, 0.7)
    desk.add(tremolo(np.tanh(sound * 1.5), desk.bpm / 60 * 3, 0.35), level, layer=layer, **{"wet": 0.45, "width": 0, **mix})


# ---------- the tracks ----------

def title():
    """Press start: a lonely guitar states the theme, then a far too proud army joins in."""
    desk = Desk(bpm=96, beats=128, hall=2.6)
    theme, answer = line(THEME), line(ANSWER)
    whole = " ".join([THEME_CHORDS, THEME_CHORDS, ANSWER_CHORDS, THEME_CHORDS])
    twang(desk, theme, -22, pan=-0.1)
    twang(desk, line(THEME, 96, 0) + line(ANSWER, 64, -12), -25, pan=-0.35)
    desk.play(held(whole, 45, vel=66), STRINGS, -29, wet=0.35, high=5000)
    desk.play([(at, 4, root(c, 33), 92) for at, c in each_bar(whole)], UPRIGHT, -26, wet=0.1, high=3000)
    desk.play(up(line(THEME, 32), 0) + line(THEME, 96), HORNS, -23, pan=-0.2, wet=0.35)
    desk.play(up(line(THEME, 32), -12) + up(line(THEME, 96), -12), TROMBONE, -25, pan=0.25, wet=0.3)
    desk.play(up(line(THEME, 96), 12), TRUMPET, -26, pan=0.1, wet=0.35)
    desk.play(answer and up(line(ANSWER, 64), 0), STRINGS, -23, pan=0.1, wet=0.35)
    desk.play(held(ANSWER_CHORDS, 57, 16, 78) + held(THEME_CHORDS, 57, 24, 84), CHOIR, -27, wet=0.5)
    desk.play(driven(THEME_CHORDS, "X..x X.xx X..x X.x.", 38, 8, shape="1", length=0.3)
              + driven(THEME_CHORDS, "X..x X.xx X..x X.x.", 38, 24, shape="1", length=0.3), TUBA, -25, wet=0.15)
    march = "X.oo x.oo X.oo xooo | X.oo x.oo X.ox xxxx"
    desk.play(beat(8, 16, snare=march) + beat(24, 8, snare="Xoox xoox Xoox xxxx") + beat(4, 4, snare="oooo oooo oooo ooox"),
              MARCH_KIT, -27, drums=True, wet=0.25, pan=0.15)
    desk.play(crashes(8, 16, 24) + beat(24, 8, kick="X... X... X... X.x."), MARCH_KIT, -27, drums=True, wet=0.3)
    desk.play([(b * 4.0, 1, 38 if b % 2 == 0 else 45, 100) for b in range(8, 32)] + [(124 + i / 4, .25, 45, 60 + 3 * i) for i in range(16)],
              TIMPANI, -27, wet=0.3)
    wall_of_guitars(desk, driven(THEME_CHORDS, "X... ..x. X... x.x.", 38, 24, length=0.9), -28)
    return desk


def texas():
    """Mission 1. Calm: porch guitar and harmonica. Fight: the same song with the amps on."""
    desk = Desk(bpm=120, beats=160, hall=1.8)
    a, b, c = "Em Em G D Em Em C D", "C G D Em C G Am B", "Em C Em C Am C B B"
    whole = " ".join([a, a, b, a, c])
    tune = """E4:1.5 G4:.5 A4:1 B4:1 | D5:.5 B4:1.5 r:1 A4:.5 B4:.5 | G4:2 A4:.5 G4:.5 D4:1 | F#4:3 r:1 |
              E4:1.5 G4:.5 A4:1 B4:1 | E5:1.5 D5:.5 B4:2 | C5:1 B4:.5 G4:.5 E4:2 | F#4:1 A4:1 D4:2"""
    chorus = """G4:1 C5:1 E5:2 | D5:1.5 C5:.5 B4:2 | A4:1 D5:1 F#5:2 | E5:3 r:1 |
                G5:1.5 F#5:.5 E5:2 | D5:1 B4:1 G4:2 | A4:1 C5:1 E5:1 D5:1 | D#5:2 B4:2"""
    low_riff = "E3:.75 E3:.25 G3:.5 A3:.5 r:.5 B3:.5 A3:.5 G3:.5"
    # calm
    porch = []
    for at, name in each_bar(whole):
        base = root(name, 40)
        porch += [(at, 1.5, base, 104), (at + 2, 1.5, base + 7 if base < 46 else base - 5, 94)]
        for beat_at, level in hits("..x. ..xo ..x. ..xx", at, 4):
            porch += [(beat_at + i * 0.012, 0.45, p, 84 * level) for i, p in enumerate(voiced(name, 55))]
    desk.play(porch, STEEL, -24, pan=-0.3, wet=0.12, low=90)
    desk.add(band(fold(plucked(porch, 120, 160, bright=0.6, sustain=0.996), desk.n), 90, 7000), -28, pan=0.35, wet=0.1, width=0)
    twang(desk, line(tune, 32) + line(chorus, 64) + line(tune, 96), -23, pan=0.1)
    desk.play(line("B4:3 A4:1 | G4:4 | r:4 | A4:2 F#4:2 | B4:3 D5:1 | B4:4 | G4:2 E4:2 | F#4:4", 0, 0, 80)
              + line("E5:3 D5:1 | C5:4 | B4:3 D5:1 | C5:4 | A4:2 C5:2 | E5:3 C5:1 | B4:4 | D#5:4", 128, 0, 84), HARMONICA, -27, pan=-0.2, wet=0.4)
    desk.play([n for at, name in each_bar(whole) for n in ((at, 1.8, root(name, 28), 100), (at + 2, 1.3, root(name, 28) + 7, 88),
                                                             (at + 3.5, 0.5, root(name, 28), 80))], UPRIGHT, -24, wet=0.05, high=3500)
    desk.add(struck(hits("x.oo x.oo x.oo x.ox", 0, 160), 120, 160, shake()), -33, pan=0.45, wet=0.1)
    desk.add(struck(hits("X... .... X... ....", 0, 160), 120, 160, kick(50, 0.25)), -28, wet=0.15)
    # fight
    fight = (beat(0, 16, kick="X..x ..x. X.x. ..x.", snare=".... X... .... X..o", hat="x.x. x.x. x.x. x.xx")
             + beat(16, 8, kick="X.x. ..x. X.x. ..xx", snare=".... X..o .... X..o", ride="x.x. x.x. x.x. x.x.")
             + beat(24, 8, kick="X..x ..xx X.x. ..x.", snare=".... X... .... X..o", hat="x.xx x.xx x.xx x.xx")
             + beat(32, 7, kick="X... X... X... X...", low="..xo ..xo ..xo ..xo", mid="...x .... ...x ..x."))
    fight = [n for n in fight if not (60 <= n[0] < 64)] + fill(15) + fill(39) + crashes(0, 8, 16, 20, 24, 32)
    drum_bus(desk, fight, -20, "fight")
    chug = driven(" ".join([a, a]), "X.xx X.xx X.xx x.X.", 40, 0, length=0.24) + driven(a, "X.xx X.xx X.xx x.X.", 40, 24, length=0.24)
    wall_of_guitars(desk, chug, -20, "fight", mute=0.35)
    wall_of_guitars(desk, driven(b, "X... ..x. X... x...", 40, 16, length=1.0)
                    + driven(c, "X... .... .... ....", 40, 32, length=3.9), -21, "fight")
    desk.add(saw_bass(driven(" ".join([a, a, b, a]), "X.xx X.x. X.xx x.x.", 28, shape="1", length=0.22)
                      + driven(c, "x.x. x.x. x.x. x.x.", 28, 32, shape="1", length=0.4), 120, 160), -24, layer="fight", wet=0.02, width=0)
    riff = [n for bar in list(range(0, 2)) + [4, 5, 8, 9, 12, 13] for n in line(low_riff, bar * 4)]
    lead_amp(desk, riff + line(chorus, 64, 0), -21, "fight", bend=0.8, pan=-0.15)
    desk.play(climb(b, [0, 1, 2, 3, 2, 1, 2, 1], 64, 16) + climb(c, [0, 2, 1, 2, 3, 2, 1, 2], 52, 32, 92), STRINGS, -26, layer="fight", pan=0.25, wet=0.2)
    stabs = [(bar * 4 + at, l, p, 112) for bar, name in ((3, "D"), (7, "D"), (11, "D"), (15, "D"), (27, "D"), (31, "D"))
             for at, l in ((1.5, .4), (2, .4), (3, .8)) for p in voiced(name, 55)]
    desk.play(stabs + driven(c, ".... .... .... X...", 52, 32, shape="full", length=0.9, vel=112), BRASS, -25, layer="fight", wet=0.25)
    return desk


def boss():
    """Board meeting: a stomping low riff, an organ that takes itself seriously, and the gavel."""
    desk = Desk(bpm=150, beats=192, hall=2.0)
    riff = "D2:.5 D2:.25 D2:.25 Eb2:.5 D2:.5 r:.25 D2:.25 F2:.5 Eb2:.5 C2:.5"
    turn = "D2:.5 D2:.25 D2:.25 Eb2:.5 D2:.5 G#2:.5 G2:.5 F2:.5 Eb2:.5"
    riff_bars = [bar for s in (0, 8) for bar in range(s, s + 8)]
    low = [n for bar in riff_bars for n in line(turn if bar % 4 == 3 else riff, bar * 4)]
    power = [(a, l, p + add, 108) for a, l, p, _ in low for add in (0, 7, 12)]
    c = "Dm Dm Bb C Dm Dm Eb A"
    d = "Gm Gm Dm Dm Eb Eb A A"
    wall_of_guitars(desk, power + driven(c, "X.xx X..X ..X. X.x.", 38, 40, length=0.3), -19, mute=0.15)
    wall_of_guitars(desk, driven(c, "X..X ..X. X..X ..x.", 38, 16, length=0.6) + driven(d, "X... .... .... ....", 38, 24, length=3.9)
                    + driven("Dm Eb Dm Eb Dm Eb F A", "X.xx X.xx X.xx X.xx", 38, 32, length=0.24), -20, mute=0.1)
    desk.add(saw_bass([(a, l, p, 110) for a, l, p, _ in low] + driven(c, "X.xx X.x. X.xx X.x.", 26, 16, shape="1", length=0.22)
                      + driven(d, "X... x... X... x...", 26, 24, shape="1", length=0.8)
                      + driven("Dm Eb Dm Eb Dm Eb F A", "xxxx xxxx xxxx xxxx", 26, 32, shape="1", length=0.22)
                      + driven(c, "X.xx X..X ..X. X.x.", 26, 40, shape="1", length=0.24), 150, 192, 1100), -24, wet=0.02, width=0)
    desk.play([(a, l, p + 12, 112) for a, l, p, _ in low if a >= 32] + driven(c, "X... ...X ..X. ....", 50, 40, shape="1", length=0.8), TROMBONE, -24, pan=0.3, wet=0.2)
    desk.play([(a, l, p, 112) for a, l, p, _ in low if a >= 32], TUBA, -26, wet=0.15)
    # the theme, turned sour
    sour = """D5:1.5 E5:.5 F5:1 A5:1 | F5:1 E5:1 D5:2 | D5:1.5 C5:.5 Bb4:1 D5:1 | E5:3 C5:1 |
              D5:1.5 E5:.5 F5:1 A5:1 | Bb5:1.5 A5:.5 F5:2 | G5:1 F5:1 Eb5:1 Bb4:1 | C#5:2 E5:2"""
    desk.play(line(sour, 64, -12, 110) + line(sour, 160, -12, 112), HORNS, -21, pan=-0.2, wet=0.3)
    desk.play(line(sour, 64, 0, 104) + line(sour, 160, 0, 110), TRUMPET, -24, pan=0.1, wet=0.3)
    desk.play(held("Dm Eb Dm Eb Dm Eb Dm Eb", 57, 8, 96) + held(c, 57, 16, 90) + held(c, 62, 40, 110), CHOIR, -25, wet=0.45)
    # the meeting comes to order
    minutes = """G4:1 Bb4:1 D5:1 G5:1 | F#5:2 G5:2 | F5:1 D5:1 A4:1 F4:1 | E4:2 F4:2 |
                 G4:1 Bb4:1 Eb5:1 G5:1 | F5:2 Eb5:2 | E5:1 C#5:1 A4:1 G4:1 | C#4:4"""
    desk.play(line(minutes, 96, 0, 104) + held(d, 50, 24, 92), ORGAN, -23, wet=0.35, pan=-0.1)
    desk.play([(96 + 8 * i, 4, p, 106) for i, p in enumerate([67, 62, 63, 61])], BELLS, -27, wet=0.5, pan=0.3)
    knock = struck([(96 + 16 * i + k, 1.0) for i in range(2) for k in (4, 5, 6)] + [(0, 1.0), (1, 1.0)], 150, 192,
                   band(np.pad(crack(0.12, 420), (0, 4000)), 250, 3800))
    desk.add(knock, -33, wet=0.5)
    desk.play(climb("Dm Eb Dm Eb Dm Eb F A", [0, 1, 0, 2, 0, 1, 0, 3], 50, 32, 96) + climb(c, [3, 2, 1, 2], 57, 16, 80), STRINGS, -25, pan=0.25, wet=0.2)
    drums = (beat(0, 16, kick="X.xx ..x. ..x. x.x.", snare=".... X... .... X...", hat="x.x. x.x. x.x. x.x.")
             + beat(16, 8, kick="X..X ..X. X..X ..X.", snare=".... X... .... X..o", ride="x.x. x.x. x.x. x.x.")
             + beat(24, 7, kick="X... .... ..x. ....", snare=".... .... X... ....")
             + beat(32, 7, kick="X.X. X.X. X.X. X.X.", snare="oooo oooo xxxx xxxx", low="X... X... X... X...")
             + beat(40, 8, kick="X.xx ..xx X.xx ..xx", snare=".... X... .... X..o", ride="x.x. x.x. x.x. x.x."))
    drum_bus(desk, drums + fill(31) + fill(39) + crashes(0, 8, 16, 20, 24, 28, 40, 44), -19)
    desk.play([(b * 4.0 + k, 1, 38, 110) for b in range(0, 24, 2) for k in (0, 1)] + [(128 + i / 2, .5, 38, 70 + i) for i in range(56)], TIMPANI, -27, wet=0.25)
    return desk


def last_stand():
    """The 90 seconds before the van arrives. It never stops adding people, then changes key."""
    desk = Desk(bpm=140, beats=208, hall=2.0)
    theme2, answer2 = line(THEME, 0, 2), line(ANSWER, 0, 2)
    t, a = "Em C G D Em C Am B", "Am Em B Em C G Am B"
    th, ah = "F#m D A E F#m D Bm C#", "Bm F#m C# F#m D A Bm B"
    answer3 = up(answer2[:-1], 2) + [(28.0, 2.0, pitch("B4"), 96), (30.0, 2.0, pitch("D#5"), 96)]  # leads back to the start
    pulse = "Em Em C D"
    at = lambda notes, bar: [(x + bar * 4, l, p, v) for x, l, p, v in notes]
    whole = " ".join([pulse, t, t, a, "Em Em C D Em C B C#", th, ah])
    bars = whole.split()
    desk.add(saw_bass(driven(" ".join(bars[:28]), "X.xx x.xx X.xx x.xx", 28, shape="1", length=0.22)
                      + driven(" ".join(bars[28:36]), "X... .... ..x. ....", 28, 28, shape="1", length=1.4)
                      + driven(" ".join(bars[36:]), "X.xx X.xx X.xx X.xx", 28, 36, shape="1", length=0.22), 140, 208, 800), -24, wet=0.02, width=0)
    wall_of_guitars(desk, driven(" ".join(bars[4:12]), "X.xx ..x. X.xx ..x.", 40, 4, length=0.24)
                    + driven(" ".join(bars[12:28]), "X.xx X.xx X.xx X.xx", 40, 12, length=0.24)
                    + driven(" ".join(bars[36:]), "X... x.x. X... x.x.", 40, 36, length=0.7), -19, mute=0.15)
    desk.play(climb(" ".join(bars[4:28]), [0, 1, 2, 1, 3, 1, 2, 1], 52, 4, 88) + climb(" ".join(bars[36:]), [3, 2, 1, 2, 4, 2, 1, 2], 54, 36, 98), STRINGS, -25, pan=0.3, wet=0.2)
    desk.play(at(theme2, 12) + at(up(theme2, 2), 36), HORNS, -21, pan=-0.2, wet=0.3)
    desk.play(at(up(theme2, -12), 12) + at(up(theme2, -10), 36) + at(up(answer3, -12), 44), TROMBONE, -24, pan=0.2, wet=0.25)
    desk.play(at(up(theme2, 14), 36) + at(answer2, 20) + at(answer3, 44), TRUMPET, -23, pan=0.1, wet=0.3)
    twang(desk, line("E4:3 G4:1 | B4:4 | C5:2 B4:1 G4:1 | A4:4 | E5:3 D5:1 | C5:2 G4:2 | B4:2 D#5:2 | F5:2 G#5:2", 112), -23, pan=-0.1)
    desk.play(held(" ".join(bars[20:36]), 52, 20, 86) + held(" ".join(bars[36:]), 57, 36, 108), CHOIR, -25, wet=0.45)
    desk.play(held(" ".join(bars[28:36]), 52, 28, 76), TREMOLO, -27, wet=0.35)
    lead_amp(desk, at(up(answer3, 12), 44), -23, pan=-0.3)
    drums = (beat(0, 4, kick="X... X... X... X...", low="..x. ..xo ..x. ..xx")
             + beat(4, 8, kick="X... X... X... X...", snare=".... X... .... X...", hat="..x. ..x. ..x. ..x.")
             + beat(12, 15, kick="X.x. X... X.x. X...", snare=".... X..o .... X..o", ride="x.x. x.x. x.x. x.x.")
             + beat(28, 4, kick="X... .... .... ....", low=".... ..x. .... x.x.")
             + beat(32, 3, kick="X... X... X... X...", snare="o.o. o.o. o.o. o.o.")
             + beat(36, 15, kick="X.xx X.xx X.xx X.xx", snare=".... X..o .... X..x", ride="x.x. x.x. x.x. x.x."))
    drum_bus(desk, drums + fill(27) + fill(35) + fill(51) + crashes(4, 12, 16, 20, 24, 28, 36, 40, 44, 48), -19)
    desk.play([(x, .5, 40, 100 * v) for x, v in hits("X... ..x. X... x.x.", 0, 48)] + [(x + 144, .5, 42, 110 * v) for x, v in hits("X... ..x. X... x.x.", 0, 64)],
              TAIKO, -25, wet=0.25)
    rise = np.zeros(desk.n)
    for bar, length in ((12, 2), (36, 4)):
        sweep = riser(length * 4 * 60 / 140)
        end = int(bar * 4 * 60 / 140 * SR)
        rise[end - len(sweep):end] += sweep
    desk.add(rise, -30, wet=0.2)
    return desk


def ending():
    """Sunrise. The theme in a major key. The horde asks where its shoes are."""
    desk = Desk(bpm=80, beats=96, hall=2.8)
    chords = "D A Bm G D Bm G A"
    tune = """D4:1.5 E4:.5 F#4:1 A4:1 | C#5:1.5 A4:.5 E4:2 | D5:1.5 C#5:.5 B4:1 F#4:1 | B4:3 G4:1 |
              D4:1.5 E4:.5 F#4:1 A4:1 | D5:1.5 E5:.5 F#5:2 | E5:1 D5:1 B4:1 G4:1 | A4:3 r:1"""
    last = tune.replace("E5:1 D5:1 B4:1 G4:1 | A4:3 r:1", "G5:1 F#5:1 E5:1 B4:1 | C#5:2 E5:2")
    picking = climb(" ".join([chords] * 3), [0, 2, 3, 2, 4, 2, 3, 2], 50, 0, 84, per_beat=2)
    desk.play(picking, STEEL, -24, pan=-0.25, wet=0.2)
    desk.add(band(fold(plucked(picking, 80, 96, bright=0.55, sustain=0.9975, ring=0.6), desk.n), 90, 6500), -29, pan=0.35, wet=0.2, width=0)
    twang(desk, line(tune) + line(tune, 64, -12), -23)
    desk.play([(at, 3.8, root(c, 33), 88) for at, c in each_bar(" ".join([chords] * 2), 8)], UPRIGHT, -25, wet=0.1, high=3000)
    desk.play(held(" ".join([chords] * 2), 50, 8, 76), STRINGS, -26, wet=0.4, high=6000)
    desk.play(line(tune, 32, 0, 86), HARMONICA, -25, pan=0.15, wet=0.4)
    desk.play(line(last, 64, 0, 92), HORNS, -23, pan=-0.15, wet=0.4)
    desk.play(line(last, 64, 12, 84), STRINGS, -25, pan=0.2, wet=0.4)
    desk.play(held(chords, 57, 16, 74), CHOIR, -28, wet=0.5)
    desk.add(struck(hits("o.o. x.o. o.o. x.oo", 32, 64), 80, 96, shake()), -35, pan=0.4)
    desk.play(beat(16, 8, kick="X... ..x. X... ....", snare=".... x... .... x...", ride="x.x. x.x. x.x. x.x."), ROOM_KIT, -27, drums=True, wet=0.25)
    return desk


# ---------- short stings (not looped) ----------

def level_up():
    desk = Desk(bpm=120, beats=3, hall=1.2, tail=1.2)
    notes = line("A4:.25 D5:.25 E5:.25 A5:1.25", 0, 0, 104)
    twang(desk, notes, -18, bend=0, wet=0.2)
    desk.play(up(notes, 12), GLOCK, -22, wet=0.25, loose=0)
    return desk


def boss_arrives():
    desk = Desk(bpm=120, beats=5, hall=2.6, tail=1.8)
    keys = [26, 38, 45, 50, 53, 57]
    desk.play([(0, .4, k, 118) for k in keys] + [(.5, 3, k + (1 if k != 45 else 0), 122) for k in keys], BRASS, -17, wet=0.35, loose=0)
    desk.play([(.5, 3.5, k, 116) for k in (50, 57, 63, 69)], CHOIR, -21, wet=0.5, loose=0)
    desk.play([(0, 1, 38, 120), (.5, 2, 38, 126)], TIMPANI, -19, wet=0.3, loose=0)
    desk.add(struck([(0, .8), (.5, 1)], 120, 5, kick(40, 0.6)), -21, wet=0.1)
    return desk


def victory():
    desk = Desk(bpm=120, beats=8, hall=2.4, tail=1.5)
    tune = line("D5:.75 E5:.25 F#5:.5 A5:.5 B5:.5 A5:.5 D6:3.5", 0, -12, 114)
    desk.play(tune, TRUMPET, -19, wet=0.3, loose=0)
    desk.play(up(tune, -12), HORNS, -21, wet=0.3, loose=0)
    under = [(0, 2, k, 104) for k in (38, 50, 57, 62)] + [(2, 1, k, 108) for k in (43, 50, 59, 62)] + [(3, 4, k, 118) for k in (38, 50, 57, 62, 66)]
    desk.play(under, BRASS, -22, wet=0.3, loose=0)
    desk.play([(i / 4, .25, 38, 70 + 4 * i) for i in range(12)] + [(3, 1, 38, 125)], TIMPANI, -23, wet=0.3, loose=0)
    desk.play([(3, 3, CRASH, 110)] + [(1 + i / 8, .1, SNARE, 50 + 4 * i) for i in range(16)], MARCH_KIT, -23, drums=True, wet=0.3, loose=0)
    return desk


def defeat():
    """A hero falls. The guitar shrugs."""
    desk = Desk(bpm=90, beats=6, hall=2.6, tail=1.5)
    twang(desk, line("A4:.5 F4:.5 E4:.5 C#4:.5 D3:3.5", 0, 0, 108), -18, bend=1.5)
    desk.play([(2, 3.5, k, 84) for k in (38, 45, 53)], TREMOLO, -24, wet=0.4, loose=0)
    desk.play([(2, 2, 38, 104)], TIMPANI, -23, wet=0.3, loose=0)
    return desk


# ---------- background ambience ----------

def texas_dusk():
    """A hot suburb at sundown: crickets, cicadas that swell and stop, wind, one faithful lawn sprinkler."""
    seconds = 48
    n = seconds * SR
    t = np.arange(n) / SR
    wave = lambda cycles, phase=0.0: np.sin(2 * np.pi * cycles * t / seconds + phase)
    noise = lambda: rng.normal(0, 1, (2, n))
    wind = band(noise(), 120, 700) * (0.45 + 0.3 * wave(3) + 0.2 * wave(7, 1.0)) + 0.25 * band(noise(), 1500, 4500) * (0.4 + 0.4 * wave(3)) ** 2
    parts = [(wind, -40)]
    for k in range(7):
        rate, freq, pan = rng.uniform(1.1, 2.1), rng.uniform(3900, 4900), rng.uniform(-0.9, 0.9)
        chirp_t = np.arange(int(0.16 * SR)) / SR
        chirp = np.sin(2 * np.pi * freq * chirp_t) * np.clip(np.sin(2 * np.pi * 21 * chirp_t), 0, 1) ** 1.5
        track = np.zeros(n + len(chirp))
        for i in range(round(seconds * rate)):
            at = int((i / rate + rng.uniform(0, 0.04)) * SR) % n
            track[at:at + len(chirp)] += chirp * rng.uniform(0.6, 1)
        side = fold(track, n) * np.array([[1 - pan], [1 + pan]])
        parts.append((side, rng.uniform(-52, -46)))
    for start, length, pan in ((4, 11, -0.6), (19, 9, 0.7), (33, 12, 0.1)):
        envelope = np.clip(np.sin(np.pi * (t - start) / length), 0, 1) * ((t > start) & (t < start + length))
        buzz = band(noise()[0], 5200, 7800) * (0.55 + 0.45 * np.sin(2 * np.pi * 88 * t)) * envelope ** 2
        parts.append((np.stack([buzz * (1 - pan), buzz * (1 + pan)]), -46))
    tick = band(np.pad(rng.normal(0, 1, int(0.03 * SR)) * np.exp(-np.arange(int(0.03 * SR)) / SR * 110), (0, 2000)), 1800, 8000)
    spray = np.zeros(n + len(tick))
    for start in (0.5, 12.5, 24.5, 36.5):
        for i in range(26):
            at = int((start + i * 0.29) * SR)
            spray[at:at + len(tick)] += tick * (0.5 + 0.5 * np.sin(np.pi * i / 26))
    parts.append((fold(spray, n) * np.array([[0.5], [1.2]]), -52))
    total = sum(sound * 10 ** ((level - loudness(sound)) / 20) for sound, level in parts)
    air = np.fft.irfft(np.fft.rfft(total, axis=-1) * room(n, 1.5), n=n, axis=-1)
    total = total + 0.25 * air
    return total * 10 ** ((-32 - loudness(total)) / 20)


SONGS = {"title": title, "texas": texas, "boss": boss, "last_stand": last_stand, "ending": ending}
STINGS = {"level_up": level_up, "boss_arrives": boss_arrives, "victory": victory, "defeat": defeat}


def save(sound, path, quality):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav") as wav:
        soundfile.write(wav.name, sound.T, SR, "FLOAT")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav.name, "-map_metadata", "-1", "-fflags", "+bitexact",
                        "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(quality), str(path)], check=True)
    print(f"{path.name:22} {sound.shape[1] / SR:6.2f} s  {loudness(sound):6.1f} LUFS  peak {np.abs(sound).max():.2f}  {path.stat().st_size / 1e6:.2f} MB", flush=True)


def render(name):
    """Each track starts from the same random seed, so a render can be repeated exactly."""
    rng.bit_generator.state = np.random.default_rng(2027).bit_generator.state
    if name in SONGS:
        layers = SONGS[name]().mix()
        for layer, sound in layers.items():
            save(sound, OUT / "music" / (f"{name}.ogg" if len(layers) == 1 else f"{name}_{layer}.ogg"), 3)
    elif name in STINGS:
        sound = STINGS[name]().mix(-16)["calm"]
        quiet = np.flatnonzero(np.abs(sound).max(axis=0) > 0.0005)[-1]
        fade = int(0.25 * SR)
        sound = sound[:, :quiet + 1]
        sound[:, -fade:] *= np.linspace(1, 0, fade)
        save(sound, OUT / "stings" / f"{name}.ogg", 4)
    else:
        save(texas_dusk(), OUT / "ambience" / "texas_dusk.ogg", 2)


def main(names):
    names = names or [*SONGS, *STINGS, "texas_dusk"]
    with multiprocessing.Pool(min(4, len(names))) as pool:
        pool.map(render, names, chunksize=1)


if __name__ == "__main__":
    main(sys.argv[1:])
