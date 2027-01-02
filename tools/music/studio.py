"""A small recording studio in code: instruments, effects and mixing for songs.py.

Everything loops: notes that ring past the end are folded back onto the start, and
filters and reverb run in a circle, so the last sample flows into the first.
"""
import os
import re
import subprocess
import tempfile

import mido
import numpy as np
import pyloudnorm
import soundfile
from scipy.signal import butter, lfilter, sosfreqz, resample_poly

SR = 44100
SOUNDFONT = os.environ.get("SOUNDFONT", "/usr/share/sounds/sf2/FluidR3_GM.sf2")
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
rng = np.random.default_rng(2027)


# ---------- writing notes ----------

def pitch(name):
    letter, sharp, octave = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name).groups()
    return STEP[letter] + {"#": 1, "b": -1, "": 0}[sharp] + 12 * (int(octave) + 1)


def line(text, start=0.0, shift=0, vel=96):
    """'D4:1.5 E4:.5 r:1' becomes [(beat, length, pitch, velocity)]. Bars (|) are only for reading."""
    notes, at = [], start
    for word in text.replace("|", " ").split():
        name, length = word.split(":")
        if name != "r":
            notes.append((at, float(length), pitch(name) + shift, vel))
        at += float(length)
    return notes


def chord(name):
    """'F#m' becomes its pitch classes, root first."""
    letter, sharp, kind = re.fullmatch(r"([A-G])([#b]?)(.*)", name).groups()
    root = STEP[letter] + {"#": 1, "b": -1, "": 0}[sharp]
    shape = {"": (0, 4, 7), "m": (0, 3, 7), "5": (0, 7), "sus": (0, 5, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10)}[kind]
    return [(root + s) % 12 for s in shape]


def voiced(name, low):
    """The chord's notes stacked upwards from `low`, so neighbouring chords move little."""
    return sorted(low + (pc - low) % 12 for pc in chord(name))


def root(name, low):
    return low + (chord(name)[0] - low) % 12


def each_bar(chords, start_bar=0):
    for i, name in enumerate(chords.split()):
        yield (start_bar + i) * 4.0, name


def hits(pattern, start, length, per_beat=4):
    """'x..X' as times in beats. X is louder, repeated until `length` beats are full."""
    steps = pattern.replace(" ", "").replace("|", "")
    for i in range(int(round(length * per_beat))):
        mark = steps[i % len(steps)]
        if mark != ".":
            yield start + i / per_beat, {"X": 1.0, "x": 0.76, "o": 0.5}[mark]


# ---------- instruments ----------

def sampled(notes, program, bpm, drums=False, loose=0.006):
    """Plays notes on the free FluidR3 instrument library. Returns stereo, with its ringing tail."""
    midi = mido.MidiFile(ticks_per_beat=960)
    track = mido.MidiTrack()
    midi.tracks.append(track)
    track.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(bpm)))
    channel = 9 if drums else 0
    track.append(mido.Message("program_change", program=program, channel=channel))
    events = []
    for at, length, key, vel in notes:
        at = max(0.0, at + rng.normal(0, loose) * bpm / 60)
        vel = int(np.clip(vel + rng.normal(0, 4), 1, 127))
        events += [(at, 1, key, vel), (at + length * 0.97, 0, key, 0)]
    now = 0
    for at, on, key, vel in sorted(events):
        tick = int(at * 960)
        track.append(mido.Message("note_on" if on else "note_off", note=int(key), velocity=vel, channel=channel, time=tick - now))
        now = tick
    track.append(mido.MetaMessage("end_of_track", time=960 * 8))
    with tempfile.TemporaryDirectory() as folder:
        mid, wav = f"{folder}/a.mid", f"{folder}/a.wav"
        midi.save(mid)
        subprocess.run(["fluidsynth", "-niq", "-R", "0", "-C", "0", "-g", "0.4", "-r", str(SR), "-O", "float", "-T", "wav",
                        "-F", wav, SOUNDFONT, mid], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        sound, _ = soundfile.read(wav, always_2d=True)
    return sound.T


def string(key, seconds, bright=0.55, sustain=0.9965, mute=0.0, pick=0.13):
    """One plucked string: a burst of noise going round a delay line (Karplus-Strong)."""
    freq = 440 * 2 ** ((key - 69) / 12)
    n = int(seconds * SR)
    damp = 0.5 * (1 - bright) + 0.45 * mute
    delay = SR / freq - damp
    whole, part = int(delay), delay % 1
    burst = rng.uniform(-1, 1, whole)
    burst = lfilter([bright], [1, bright - 1], burst)
    gap = max(1, int(whole * pick))
    burst = burst - np.roll(burst, gap)
    feed = np.zeros(n)
    feed[:min(n, whole)] = burst[:n]
    keep = (sustain - 0.03 * mute) ** (110 / freq) if freq > 110 else sustain - 0.03 * mute
    loop = np.zeros(whole + 3)
    loop[0] = 1
    loop[whole:whole + 3] = -keep * np.convolve([1 - damp, damp], [1 - part, part])
    out = lfilter([1], loop, feed)
    fade = min(n, int(0.03 * SR))
    out[n - fade:] *= np.linspace(1, 0, fade)
    return out / (np.max(np.abs(out)) + 1e-9)


def bent(sound, semitones, over):
    """Slides into the note from `semitones` away, like a finger pushing the string."""
    t = np.arange(len(sound)) / SR
    speed = 2 ** (semitones * np.exp(-t / over) / 12)
    speed *= 2 ** (0.12 * np.clip((t - 0.35) * 3, 0, 1) * np.sin(2 * np.pi * 5.2 * t) / 12)
    return np.interp(np.cumsum(speed) - speed[0], np.arange(len(sound)), sound, right=0)


def plucked(notes, bpm, beats, bend=0.0, loose=0.005, **tone):
    out = np.zeros(int((beats * 60 / bpm + 6) * SR))
    for at, length, key, vel in notes:
        seconds = length * 60 / bpm
        ring = string(key, seconds + 0.05 + tone.get("ring", 0), **{k: v for k, v in tone.items() if k != "ring"})
        if bend and length >= 1:
            ring = bent(ring, -bend, 0.07)
        i = max(0, int((at * 60 / bpm + rng.normal(0, loose)) * SR))
        end = min(len(out), i + len(ring))
        out[i:end] += ring[:end - i] * (vel / 127) ** 1.3
    return out


def saw_bass(notes, bpm, beats, cutoff=900, punch=2200):
    out = np.zeros(int((beats * 60 / bpm + 2) * SR))
    for at, length, key, vel in notes:
        n = int(length * 60 / bpm * SR * 0.94)
        t = np.arange(n) / SR
        freq = 440 * 2 ** ((key - 69) / 12)
        wave = sum(np.sin(2 * np.pi * freq * k * t) / k * np.exp(-freq * k / (cutoff + punch * np.exp(-t * 14))) for k in range(1, 26))
        wave *= np.minimum(1, t / 0.004) * np.minimum(1, (n - np.arange(n)) / (0.012 * SR)) * (0.65 + 0.35 * np.exp(-t * 6))
        i = int(at * 60 / bpm * SR)
        out[i:i + n] += wave[:len(out) - i] * vel / 127
    return out


def struck(times, bpm, beats, sound):
    out = np.zeros(int((beats * 60 / bpm + 4) * SR))
    for at, level in times:
        i = int(at * 60 / bpm * SR)
        end = min(len(out), i + len(sound))
        out[i:end] += sound[:end - i] * level
    return out


def kick(depth=46, seconds=0.38):
    t = np.arange(int(seconds * SR)) / SR
    body = np.sin(2 * np.pi * (depth * t + 5.0 * (1 - np.exp(-t * 34)))) * np.exp(-t * 9)
    return body + 0.25 * rng.normal(0, 1, len(t)) * np.exp(-t * 400)


def crack(seconds=0.3, tone=190):
    t = np.arange(int(seconds * SR)) / SR
    noise = lfilter(*butter(2, [900, 9000], "band", fs=SR), rng.normal(0, 1, len(t)))
    return 0.9 * noise * np.exp(-t * 17) + 0.6 * np.sin(2 * np.pi * (tone * t + 1.2 * (1 - np.exp(-t * 50)))) * np.exp(-t * 24)


def shake(seconds=0.07):
    t = np.arange(int(seconds * SR)) / SR
    noise = lfilter(*butter(2, [5200, 12000], "band", fs=SR), rng.normal(0, 1, len(t)))
    return noise * np.sin(np.pi * np.minimum(1, t / seconds)) ** 1.5


def riser(seconds):
    t = np.linspace(0, 1, int(seconds * SR))
    low = lfilter(*butter(2, 1200, "low", fs=SR), rng.normal(0, 1, len(t)))
    high = lfilter(*butter(2, 3500, "high", fs=SR), rng.normal(0, 1, len(t)))
    return (low * (1 - t) + high * t) * t ** 2.2


# ---------- effects, all circular ----------

def fold(sound, n):
    """Cuts to n samples and adds whatever rang past the end back onto the start."""
    sound = np.atleast_2d(sound)
    if sound.shape[0] == 1:
        sound = np.vstack([sound, sound])
    out = np.zeros((2, n))
    for i in range(0, sound.shape[1], n):
        part = sound[:, i:i + n]
        out[:, :part.shape[1]] += part
    return out


def through(sound, response):
    return np.fft.irfft(np.fft.rfft(sound, axis=-1) * response, n=sound.shape[-1], axis=-1)


def band(sound, low=None, high=None, order=2):
    freqs = np.fft.rfftfreq(sound.shape[-1], 1 / SR)
    response = np.ones(len(freqs), complex)
    for edge, kind in ((low, "high"), (high, "low")):
        if edge:
            response = response * sosfreqz(butter(order, edge, kind, fs=SR, output="sos"), freqs, fs=SR)[1]
    return through(sound, response)


def bump(sound, freq, db, width=0.8):
    freqs = np.fft.rfftfreq(sound.shape[-1], 1 / SR)
    shape = np.exp(-0.5 * (np.log2(np.maximum(freqs, 1) / freq) / width) ** 2)
    return through(sound, 10 ** (db * shape / 20))


def room(n, seconds, dark=5000, early=0.02):
    """Reverb: two sides of fading noise that loses its treble first."""
    size = min(n, int(seconds * 1.4 * SR))
    t = np.arange(size) / SR
    noise = rng.normal(0, 1, (2, size))
    bright = noise * np.exp(-t * 6.9 / (seconds * 0.45))
    warm = np.stack([lfilter(*butter(1, dark / 3, "low", fs=SR), side) for side in noise]) * np.exp(-t * 6.9 / seconds) * 2
    tail = (bright * 0.5 + warm) * np.minimum(1, t / early)
    tail /= np.sqrt((tail ** 2).sum(axis=1, keepdims=True))
    full = np.zeros((2, n))
    full[:, :size] = tail
    return np.fft.rfft(full, axis=-1)


def amp(sound, drive=12.0):
    """Distorted guitar amp: tighten the lows, clip, then a speaker that rolls off the fizz."""
    sound = band(sound, 110, 7000)
    sound = sound / (np.sqrt(np.mean(sound ** 2)) + 1e-9) * 0.1
    up = resample_poly(sound, 4, 1, axis=-1)
    up = np.tanh(up * drive + 0.12) + 0.25 * np.tanh(up * drive * 3)
    clipped = resample_poly(up, 1, 4, axis=-1)[..., :sound.shape[-1]]
    return bump(bump(band(clipped, 85, 4000, 4), 2400, 1.5, 0.5), 450, -1.5, 0.6)


def tremolo(sound, per_second, depth=0.45):
    cycles = round(per_second * sound.shape[-1] / SR)
    return sound * (1 - depth * (0.5 + 0.5 * np.sin(np.linspace(0, 2 * np.pi * cycles, sound.shape[-1], endpoint=False))))


def loudness(sound):
    level = pyloudnorm.Meter(SR).integrated_loudness(sound.T)
    return level if np.isfinite(level) else -70.0


def limit(sound, ceiling=0.84):
    """Turns loud moments down smoothly instead of clipping them."""
    size = int(0.005 * SR)
    peak = np.max(np.abs(sound), axis=0)
    wide = np.concatenate([peak[-size * 8:], peak, peak[:size * 8]])
    frames = len(wide) // size
    tops = wide[:frames * size].reshape(frames, size).max(axis=1)
    tops = np.maximum.reduce([np.roll(tops, k) for k in range(-2, 9)])
    gain = np.minimum(1, ceiling / np.maximum(tops, 1e-6))
    gain = np.convolve(np.pad(gain, 2, mode="edge"), np.ones(5) / 5, "valid")
    smooth = np.interp(np.arange(len(wide)), (np.arange(frames) + 0.5) * size, gain)
    return np.clip(sound * smooth[size * 8:size * 8 + len(peak)], -ceiling, ceiling)


# ---------- the mixing desk ----------

class Desk:
    """Collects parts for one song. Each part is set to a loudness, so the balance is a list of numbers."""

    def __init__(self, bpm, beats, hall=1.8, tail=0.0):
        self.bpm, self.beats = bpm, beats
        self.n = int(round((beats * 60 / bpm + tail) * SR))
        self.parts = []
        self.hall = room(self.n, hall)

    def add(self, sound, level, pan=0.0, wet=0.15, low=None, high=None, layer="calm", width=1.0, keep=False):
        sound = fold(sound, self.n) if not keep else sound
        if low or high:
            sound = band(sound, low, high)
        middle, side = (sound[0] + sound[1]) / 2, (sound[0] - sound[1]) / 2 * width
        sound = np.stack([middle + side, middle - side])
        sound = sound * np.array([[np.cos((pan + 1) * np.pi / 4)], [np.sin((pan + 1) * np.pi / 4)]]) * np.sqrt(2)
        sound = sound * 10 ** ((level - loudness(sound)) / 20)
        if wet:
            sound = sound + wet * 1.6 * np.fft.irfft(np.fft.rfft(sound, axis=-1) * self.hall, n=self.n, axis=-1)
        self.parts.append((layer, sound))

    def play(self, notes, program, level, **mix):
        drums = mix.pop("drums", False)
        loose = mix.pop("loose", 0.006)
        self.add(sampled(notes, program, self.bpm, drums, loose), level, **mix)

    def mix(self, target=-18.0):
        """Returns {layer: sound}. All layers share one gain, so together they hit the target loudness."""
        layers = {}
        for layer, sound in self.parts:
            layers[layer] = layers.get(layer, 0) + sound
        # Less rumble and more bite: most people will hear this on laptop speakers or a stream.
        layers = {name: bump(bump(band(sound, 38), 52, -6, 0.7), 2200, 2.5, 1.0) for name, sound in layers.items()}
        gain = 10 ** ((target - loudness(sum(layers.values()))) / 20)
        return {name: limit(sound * gain, 0.84 if len(layers) == 1 else 0.6) for name, sound in layers.items()}
