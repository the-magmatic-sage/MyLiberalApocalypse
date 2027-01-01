"""Small sound synthesiser: every game sound is maths, with no recordings or samples."""
import struct
import zlib

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
rng = np.random.default_rng(0)

# Centre frequencies and loudness of the resonances that make a voice sound like a vowel.
VOWELS = {
    "uh": ((600, 1.0), (1040, 0.35), (2250, 0.06)),
    "oh": ((430, 1.0), (820, 0.4), (2500, 0.04)),
    "ah": ((750, 1.0), (1200, 0.5), (2550, 0.12)),
    "eh": ((560, 1.0), (1800, 0.4), (2550, 0.2)),
    "ee": ((300, 1.0), (2250, 0.35), (3000, 0.25)),
    "oo": ((320, 1.0), (700, 0.2), (2400, 0.02)),
}


def seed(name):
    """Same name, same sound, on every computer."""
    global rng
    rng = np.random.default_rng(zlib.crc32(name.encode()))


def rand(low, high):
    return rng.uniform(low, high)


def size(seconds):
    return int(seconds * SR)


def line(seconds, *points):
    """A curve through evenly spaced points."""
    return np.interp(np.linspace(0, len(points) - 1, size(seconds)), range(len(points)), points)


def decay(seconds, attack=0.002, power=5.0):
    t = np.arange(size(seconds)) / SR
    return np.minimum(1, t / attack) * np.exp(-power * t / seconds)


def swell(seconds, peak=0.5):
    """Rises to its loudest at `peak` of the way through, then falls."""
    x = np.linspace(0, 1, size(seconds))
    return np.where(x < peak, x / peak, (1 - x) / (1 - peak)) ** 1.5


def noise(seconds):
    return rng.standard_normal(size(seconds)) * 0.4


def phase(freq):
    return np.cumsum(freq) / SR


def sweep(seconds, *freqs):
    """A sine that glides through the given pitches, evenly in octaves."""
    return np.sin(2 * np.pi * phase(np.exp(line(seconds, *np.log(freqs)))))


def saw(freq):
    """Sawtooth without the harshest overtones."""
    p, total = phase(freq), np.zeros(len(freq))
    for k in range(1, 30):
        total += np.sin(2 * np.pi * k * p) / k * (freq * k < 14000)
    return total * 0.6


def square(freq):
    p, total = phase(freq), np.zeros(len(freq))
    for k in range(1, 24, 2):
        total += np.sin(2 * np.pi * k * p) / k * (freq * k < 14000)
    return total


def low(x, cut, order=2):
    return sosfilt(butter(order, cut, "low", fs=SR, output="sos"), x)


def high(x, cut, order=2):
    return sosfilt(butter(order, cut, "high", fs=SR, output="sos"), x)


def band(x, a, b, order=2):
    return sosfilt(butter(order, (a, b), "band", fs=SR, output="sos"), x)


def drive(x, amount):
    return np.tanh(x * amount) / np.tanh(amount)


def ring(seconds, freqs, power=6.0, spread=0.0):
    """Struck metal, glass or plastic: higher partials die sooner."""
    t, total = np.arange(size(seconds)) / SR, np.zeros(size(seconds))
    for i, f in enumerate(freqs):
        f *= 1 + rand(-spread, spread)
        total += np.sin(2 * np.pi * f * t + rand(0, 6)) * np.exp(-power * (1 + 0.5 * i) * t / seconds) / (1 + 0.4 * i)
    return total * np.minimum(1, t / 0.001)


def voice(freq, start, end, rasp=0.3, breath=0.1):
    """A throat: buzz shaped by two vowels, sliding from one to the other."""
    n = len(freq)
    wobble = low(rng.standard_normal(n), 12) * 12
    buzz = saw(freq * (1 + 0.03 * wobble))
    growl = 1 + rasp * np.sign(np.sin(np.pi * phase(freq))) * 0.7
    source = buzz * growl + rng.standard_normal(n) * breath
    mix, total = np.linspace(0, 1, n), np.zeros(n)
    for vowel, share in ((start, 1 - mix), (end, mix)):
        for f, loud in VOWELS[vowel]:
            total += band(source, f * 0.88, f * 1.12, 1) * loud * share
    return total


def room(x, seconds=0.25, wet=0.25, bright=5000):
    """A short echo, so a dry sound sits outdoors or in a hall."""
    tail = low(noise(seconds) * np.exp(-6 * np.linspace(0, 1, size(seconds))), bright)
    echo = fftconvolve(x, tail)
    return mix((x, 0, 1.0), (echo / (np.abs(echo).max() + 1e-9) * np.abs(x).max(), 0.008, wet))


def mix(*parts):
    """Layers of (sound, start in seconds, loudness)."""
    total = np.zeros(max(size(at) + len(x) for x, at, _ in parts))
    for x, at, loud in parts:
        total[size(at):size(at) + len(x)] += x * loud
    return total


def looped(x, seconds):
    """Folds the end over the start so it repeats without a click."""
    n, over = size(seconds), len(x) - size(seconds)
    out, fade = x[:n].copy(), np.linspace(0, 1, over)
    out[:over] = out[:over] * np.sqrt(fade) + x[n:n + over] * np.sqrt(1 - fade)
    return out


def level(x, loop=False):
    """Equal loudness for every file: the loudest 50 ms sits at -14 dB, and no peak passes -1 dB.
    Bass is mostly ignored when measuring, because ears and laptop speakers mostly ignore it too."""
    x = x - x.mean() if loop else high(x, 25)
    if not loop:
        loud = np.nonzero(np.abs(x) > np.abs(x).max() * 0.004)[0]
        x = x[max(0, loud[0] - 20):loud[-1] + 1]
        fade = min(len(x) // 4, size(0.02))
        x[-fade:] *= np.linspace(1, 0, fade)
    window = min(len(x), size(0.05))
    heard = high(x, 250)
    power = np.convolve(heard ** 2, np.ones(window) / window, "valid").max()
    x = x * min(10 ** (-14 / 20) / np.sqrt(power), 1.6 / np.abs(x).max())
    top = 10 ** (-1 / 20)
    return np.where(np.abs(x) > 0.6, np.sign(x) * (0.6 + (top - 0.6) * np.tanh((np.abs(x) - 0.6) / (top - 0.6))), x)


def save(path, x, loop=False):
    data = (x * 32767).astype("<i2").tobytes()
    chunks = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, SR, SR * 2, 2, 16)
    chunks += b"data" + struct.pack("<I", len(data)) + data
    if loop:
        chunks += b"smpl" + struct.pack("<I9I6I", 60, 0, 0, 22675, 60, 0, 0, 0, 1, 0, 0, 0, 0, len(x) - 1, 0, 0)
    path.write_bytes(b"RIFF" + struct.pack("<I", len(chunks) + 4) + b"WAVE" + chunks)
