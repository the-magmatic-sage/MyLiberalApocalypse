"""Packs photographed surfaces into the small pictures that walls, roofs and wood use. Needs numpy, scipy, Pillow.

  python3 -I tools/textures/make_walls.py FOLDER
FOLDER/<name>/ holds diff, nor, rough, disp and ao .jpg at 1K of every name in LAYERS, from polyhaven.com (CC0).
Writes two pictures to assets/walls/, laid out like those of make_ground.py so the shaders read both the same way:
  surface.png  the tiles on top of each other: RGB = colour multiplier (128 = unchanged), A = height
  relief.png   the same tiles: RG = normal map, B = roughness, A = ambient occlusion of the cracks
Leaves are drawn here, and cloth gets drawn folds over a photographed weave.
The order must match the LAYER numbers in shaders/scenery.gdshader.
"""
import pathlib
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

N = 256
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/walls"
rng = np.random.default_rng(2045)
# name, how much of its blotches to even out, contrast, quarter turn, steepness
LAYERS = [
    ("red_brick_03", 0.6, 1.0, False, 1.5),
    ("white_plaster_02", 0.3, 1.5, False, 1.6),
    ("distressed_painted_planks", 0.5, 1.2, True, 1.8),
    ("wood_planks_grey", 0.4, 1.3, True, 1.6),
    ("concrete_wall_003", 0.55, 0.62, False, 1.4),
    ("grey_roof_tiles_02", 0.5, 1.25, False, 1.6),
    ("green_metal_rust", 0.3, 1.1, False, 1.2),
    ("denim_fabric_03", 0.5, 0.7, False, 0.8),
    ("bark_brown_02", 0.6, 1.0, False, 1.5),
]


def read(path, mode):
    picture = Image.open(path).convert(mode).resize((N, N), Image.LANCZOS)
    return np.asarray(picture, float) / 255


def blur(a, size):
    return gaussian_filter(a, [size, size] + [0] * (a.ndim - 2), mode="wrap")


def slopes(height, steep):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * steep
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * steep
    return -dx, -dy


def pack(colour, height, nx, ny, rough, cracks):
    size = np.sqrt(nx**2 + ny**2 + 1)
    top = np.dstack([np.clip(colour * 0.5, 0, 1), np.clip(height, 0, 1)])
    bump = np.dstack([nx / size * 0.5 + 0.5, ny / size * 0.5 + 0.5, np.clip(rough, 0, 1), np.clip(cracks, 0, 1)])
    return top, bump


def photo(folder, name, even, contrast, turned, steep):
    where = pathlib.Path(folder) / name
    colour = read(where / "diff.jpg", "RGB") ** 2.2
    bump = read(where / "nor.jpg", "RGB") * 2 - 1
    rough, height, cracks = (read(where / f"{part}.jpg", "L") for part in ("rough", "disp", "ao"))
    nx, ny = bump[..., 0], bump[..., 1]
    if turned:
        colour, rough, height, cracks = (np.rot90(a) for a in (colour, rough, height, cracks))
        nx, ny = np.rot90(-ny), np.rot90(nx)
    mean = colour.mean((0, 1))
    colour = colour / (blur(colour, N / 8) * even + mean * (1 - even))
    # Half of the odd hues go, or grey mortar turns blue next to red brick.
    colour = colour * 0.5 + colour.mean(-1, keepdims=True) * 0.5
    # Multiplies the paint, in the same sRGB steps the ground uses.
    colour = np.clip(1 + (colour - 1) * contrast, 0.02, 4) ** (1 / 2.2)
    deep = np.maximum(bump[..., 2], 0.2)
    height = (height - height.min()) / max(np.ptp(height), 1e-3)
    return [colour, height, nx / deep * steep, -ny / deep * steep, rough, cracks]


def leaves(count):
    """Pointed leaves lying over each other, lighter along the middle and towards the top of the pile."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    height, tone, hue = np.zeros((N, N)), np.full((N, N), 0.35), np.zeros((N, N))
    for i in range(count):
        cx, cy, turn = rng.random() * N, rng.random() * N, rng.random() * np.pi * 2
        long, wide = rng.uniform(13, 21), rng.uniform(5, 8)
        dx, dy = (x - cx + N / 2) % N - N / 2, (y - cy + N / 2) % N - N / 2
        u, v = dx * np.cos(turn) + dy * np.sin(turn), -dx * np.sin(turn) + dy * np.cos(turn)
        half = wide * np.clip(1 - (u / long) ** 2, 0, 1) ** 0.8
        inside = np.abs(v) < half
        level = 0.15 + 0.75 * i / count
        rise = level + 0.08 * (1 - np.abs(v) / np.maximum(half, 0.1)) + 0.05 * u / long
        shade = 0.45 + 0.75 * i / count + rng.uniform(-0.12, 0.12) + 0.14 * (np.abs(v) < 0.8) + 0.08 * u / long
        height[inside], tone[inside], hue[inside] = rise[inside], shade[inside], rng.uniform(-1, 1)
    nx, ny = slopes(gaussian_filter(height, 0.7, mode="wrap"), 5)
    cracks = np.clip(1 - (gaussian_filter(height, 5, mode="wrap") - height) * 2.2, 0.25, 1)
    colour = tone[..., None] * (1 + hue[..., None] * np.array([0.1, 0.02, -0.08]))
    return colour, height, nx, ny, 0.62 - 0.12 * tone, cracks


def folds():
    """Cloth under tension: long soft creases, all leaning roughly the same way."""
    y, x = np.mgrid[0:N, 0:N] / N
    height = np.zeros((N, N))
    for _ in range(9):
        kx, ky, phase = rng.integers(-2, 3), rng.integers(1, 5), rng.random() * np.pi * 2
        height += (1 - np.abs(np.sin((kx * x + ky * y) * np.pi + phase + 0.5 * np.sin(2 * np.pi * x)))) ** 3 / 9
    return gaussian_filter(height, 1.5, mode="wrap")


def main(folder):
    tops, bumps = [], []
    for name, *how in LAYERS:
        parts = photo(folder, name, *how)
        if name == "denim_fabric_03":
            crease = folds()
            dx, dy = slopes(crease, 22)
            parts[0] = parts[0] * (0.86 + 0.9 * crease)[..., None]
            parts[2], parts[3] = parts[2] * 0.4 + dx, parts[3] * 0.4 + dy
        top, bump = pack(*parts)
        tops.append(top)
        bumps.append(bump)
    top, bump = pack(*leaves(900))
    tops.append(top)
    bumps.append(bump)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, rows in (("surface", tops), ("relief", bumps)):
        Image.fromarray((np.vstack(rows) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / f"{name}.png", optimize=True)


if __name__ == "__main__":
    main(sys.argv[1])
