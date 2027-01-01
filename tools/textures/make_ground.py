"""Draws the ground's surfaces with maths: no photos, nothing downloaded. Needs numpy, scipy and Pillow.

Writes two pictures to assets/ground/. Every tile repeats without a seam.
  surface.png  five tiles on top of each other: RGB = colour multiplier (128 = unchanged), A = height
  relief.png   the same five tiles: RG = normal map, B = roughness, A = ambient occlusion of the cracks
  noise.png    only with the word "noise" after the command, because a new one moves every worn patch
               and stain on the map: R = large patches, G = mist, B = caustics (the light net in water), A = fine noise
Tiles, top to bottom: grass, dirt, asphalt, one concrete slab, brick paving. Each covers 2 x 2 metres.
They can be this small because shaders/tiling.gdshaderinc never shows the same spot twice in a row.
"""
import pathlib
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree

N = 256
METRES = 2.0
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/ground"
rng = np.random.default_rng(2045)
Y, X = np.mgrid[0:N, 0:N] / N


def unit(a):
    return (a - a.min()) / (a.max() - a.min())


def fbm(cells, octaves=5, size=N, gain=0.5):
    """Fractal value noise whose grid wraps, so it tiles."""
    total = np.zeros((size, size))
    for o in range(octaves):
        c = min(cells * 2**o, size)
        grid = np.pad(rng.random((c, c)), 3, mode="wrap")
        big = zoom(grid, size / c, order=3, grid_mode=True, mode="nearest")
        cut = round(3 * size / c)
        total += big[cut:cut + size, cut:cut + size] * gain**o
    return unit(total)


def cells(count, size=N, near=2):
    """Distances to the nearest random points, wrapping around the edges."""
    p = rng.random((count, 2))
    tree = cKDTree(p, boxsize=1.0)
    y, x = np.mgrid[0:size, 0:size] / size
    d, which = tree.query(np.stack([x, y], -1).reshape(-1, 2), k=near)
    return d.reshape(size, size, near) * np.sqrt(count), which.reshape(size, size, near)


def blades(count):
    """Grass: thousands of short strokes, each rising to its tip. Later strokes lie on top."""
    height, tone = np.zeros((N, N)), np.full((N, N), 0.5)
    base = rng.random((count, 2)) * N
    angle = rng.normal(-np.pi / 2, 1.1, count)
    length, shade = rng.uniform(14, 34, count), rng.random(count)
    for t in np.linspace(0, 1, 36):
        bend = angle + t * 0.5 * np.sin(shade * 40)
        cx, cy = base[:, 0] + np.cos(bend) * length * t, base[:, 1] + np.sin(bend) * length * t
        half = 1.5 * (1 - t) + 0.3
        for off in (-1, 0, 1):
            px = (cx - np.sin(bend) * off * half).astype(int) % N
            py = (cy + np.cos(bend) * off * half).astype(int) % N
            value = 0.25 + 0.75 * t * (0.6 + 0.4 * shade)
            better = value > height[py, px]
            height[py[better], px[better]] = value[better]
            tone[py[better], px[better]] = (0.25 + 0.55 * shade + 0.2 * t)[better]
    return height, tone


def grid(wide, high, gap, stagger):
    """Slabs or bricks: distance to the joint (0 in it, 1 on the stone) and a random tone per stone."""
    row = np.floor(Y * high).astype(int)
    u = X * wide + (row % 2) * stagger
    column = np.floor(u).astype(int) % wide
    fx, fy = u % 1.0, (Y * high) % 1.0
    edge = np.minimum(np.minimum(fx, 1 - fx) / wide, np.minimum(fy, 1 - fy) / high) * METRES
    return np.clip(edge / gap, 0, 1), rng.random((high, wide))[row, column]


def pack(colour, height, rough, depth, tint=(0, 0, 0)):
    """depth: how steep the normals get. tint: how the colour drifts where the height is low."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * depth
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth
    size = np.sqrt(dx * dx + dy * dy + 1)
    cavity = np.clip(1 - 2.2 * np.clip(gaussian_filter(height, 5, mode="wrap") - height, 0, 1), 0.25, 1)
    rgb = [np.clip(colour * (1 + c * (0.5 - height)), 0, 1) for c in tint]
    surface = np.stack(rgb + [height], -1)
    relief = np.stack([0.5 - 0.5 * dx / size, 0.5 - 0.5 * dy / size, rough, cavity], -1)
    return surface, relief


soft, fine = fbm(2), fbm(16, 4)

height, tone = blades(3750)
height = gaussian_filter(height, 0.6, mode="wrap")
grass = pack(0.24 + 0.34 * tone * (0.35 + 0.65 * height) * 1.5 + 0.06 * soft, height, 0.72 + 0.2 * (1 - height), 2.2, (0.35, 0.0, 0.2))

d, which = cells(175)
pebble = np.clip(1 - d[..., 0] * 1.9, 0, 1) ** 0.6 * (rng.random(175)[which[..., 0]] > 0.62)
ground = unit(0.7 * fbm(3, 6) + 0.25 * fine)
height = np.clip(0.55 * ground + 0.45 * pebble, 0, 1)
dirt = pack(0.3 + 0.3 * ground + 0.14 * pebble, height, 0.95 - 0.25 * pebble, 5.0, (0.1, 0.0, -0.1))

d, which = cells(2250)
grit = np.clip(1 - d[..., 0] * 1.3, 0, 1) * (0.5 + 0.5 * rng.random(2250)[which[..., 0]])
wobble = cells(3)[0] + 0.25 * (fine - 0.5)[..., None]
crack = np.clip((wobble[..., 1] - wobble[..., 0]) / 0.03, 0, 1)
crack = np.maximum(crack, soft > 0.5)  # Only some of the net shows, or it reads as tiles.
height = (0.35 + 0.35 * grit + 0.3 * soft) * (0.35 + 0.65 * crack)
asphalt = pack((0.34 + 0.26 * grit + 0.14 * soft) * (0.68 + 0.32 * crack), height, 0.92 - 0.3 * soft * grit, 3.0)

joint, _ = grid(1, 1, 0.045, 0.0)
height = np.clip(0.55 * joint + 0.25 * soft + 0.2 * fine, 0, 1)
concrete = pack((0.42 + 0.05 + 0.14 * (soft - 0.5) + 0.08 * (fine - 0.5)) * (0.5 + 0.5 * joint), height, 0.86 - 0.12 * soft, 4.0)

joint, stone = grid(4, 8, 0.035, 0.5)
height = np.clip(0.6 * joint * (0.8 + 0.2 * stone) + 0.3 * fine, 0, 1)
brick = pack((0.34 + 0.26 * stone + 0.1 * (fine - 0.5)) * (0.5 + 0.5 * joint), height, 0.88 - 0.15 * stone, 3.5, (0, 0.06, 0.1))

tiles = [grass, dirt, asphalt, concrete, brick]
OUT.mkdir(parents=True, exist_ok=True)


def save(name, picture):
    Image.fromarray((np.clip(picture, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / name, optimize=True)


save("surface.png", np.concatenate([t[0] for t in tiles]))
save("relief.png", np.concatenate([t[1] for t in tiles]))

if "noise" in sys.argv:
    S = 256
    d, _ = cells(26, S)
    net = np.clip(1 - (d[..., 1] - d[..., 0]) * 1.6, 0, 1) ** 3
    save("noise.png", np.stack([fbm(3, 5, S), fbm(4, 3, S, 0.4), gaussian_filter(net, 1, mode="wrap"), fbm(24, 3, S)], -1))
for name in ("surface", "relief"):
    print(name, (OUT / f"{name}.png").stat().st_size // 1024, "KB")
