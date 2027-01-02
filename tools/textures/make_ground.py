"""Draws the ground's surfaces with maths: no photos, nothing downloaded. Needs numpy, scipy and Pillow.

Writes three pictures to assets/ground/. Every tile repeats without a seam.
  surface.png  five tiles on top of each other: RGB = colour multiplier (128 = unchanged), A = height
  relief.png   the same five tiles: RG = normal map, B = roughness, A = ambient occlusion of the cracks
  noise.png    only with the word "noise" after the command, because a new one moves every worn patch
               and stain on the map: R = large patches, G = mist, B = caustics (the light net in water), A = fine noise
  details.png  eight flat things that lie on the ground: manhole, drain, tar, oil, skid marks, leaves, a patch, papers
Tiles, top to bottom: grass, dirt, asphalt, one concrete slab, brick paving. Each covers 2 x 2 metres.
They can be this small because shaders/tiling.gdshaderinc never shows the same spot twice in a row.
"""
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw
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


def details():
    """Each drawing is made four times too large and then shrunk, which smooths its edges."""
    dice = np.random.default_rng(7)
    size = 512
    dust = np.asarray(Image.fromarray((dice.random((64, 64)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)) / 255.0
    sheet = Image.new("RGBA", (512, 256))

    def put(cell, picture, fade=None):
        rgba = np.asarray(picture).astype(float)
        rgba[..., :3] *= (0.8 + 0.4 * dust)[..., None]
        if fade is not None:
            rgba[..., 3] *= fade
        small = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA").resize((128, 128), Image.BOX)
        sheet.paste(small, (cell % 4 * 128, cell // 4 * 128))

    def blank(colour):
        picture = Image.new("RGBA", (size, size), colour + (0,))
        return picture, ImageDraw.Draw(picture)

    v, u = np.mgrid[0:size, 0:size] / size - 0.5
    from_middle = np.hypot(u, v) * 2

    picture, pen = blank((52, 50, 50))  # A manhole: a ring, a lid and its raised studs.
    pen.ellipse((16, 16, 496, 496), fill=(38, 36, 37, 255))
    pen.ellipse((40, 40, 472, 472), fill=(98, 92, 88, 255))
    pen.ellipse((58, 58, 454, 454), fill=(40, 38, 39, 255))
    pen.ellipse((68, 68, 444, 444), fill=(82, 77, 74, 255))
    for gx in range(-4, 5):
        for gy in range(-4, 5):
            x, y = 256 + gx * 42 + (gy % 2) * 21, 256 + gy * 40
            if np.hypot(x - 256, y - 256) < 165:
                pen.rounded_rectangle((x - 14, y - 10, x + 14, y + 10), 6, fill=(122, 114, 106, 255))
    pen.ellipse((90, 244, 114, 268), fill=(18, 17, 18, 255))
    pen.ellipse((398, 244, 422, 268), fill=(18, 17, 18, 255))
    put(0, picture)

    picture, pen = blank((40, 40, 40))  # A drain beside the kerb.
    pen.rounded_rectangle((20, 110, 492, 402), 22, fill=(104, 97, 90, 255))
    pen.rounded_rectangle((44, 134, 468, 378), 14, fill=(14, 13, 15, 255))
    for i in range(9):
        pen.rounded_rectangle((58 + i * 46, 134, 76 + i * 46, 378), 5, fill=(92, 86, 82, 255))
    pen.rectangle((44, 246, 468, 264), fill=(92, 86, 82, 255))
    put(1, picture)

    picture, pen = blank((20, 19, 22))  # Tar poured along cracks.
    for start in (60, 210, 380):
        x, y, way = 10.0, float(start), 0.0
        while x < 502:
            way = np.clip(way + dice.normal(0, 0.35), -0.9, 0.9)
            x, y = x + 9 * np.cos(way), y + 9 * np.sin(way) + (start - y) * 0.03
            r = 7 + 4 * dice.random()
            pen.ellipse((x - r, y - r, x + r, y + r), fill=(20, 19, 22, 225))
    put(2, picture, np.clip((0.5 - np.abs(u)) * 12, 0, 1))

    picture, pen = blank((16, 14, 18))  # Oil: a soft blot with drops around it.
    for i in range(60):
        r = dice.uniform(6, 20)
        x, y = dice.normal(256, 105, 2)
        pen.ellipse((x - r, y - r, x + r, y + r), fill=(16, 14, 18, 150))
    pen.ellipse((130, 150, 370, 360), fill=(16, 14, 18, 190))
    put(3, picture.resize((32, 32), Image.BOX).resize((size, size), Image.BICUBIC), np.clip((1 - from_middle) * 3, 0, 1))

    lanes = np.exp(-((np.abs(v - 0.12 * np.sin(u * 2.5)) - 0.3) / 0.045) ** 2)  # Two tyres that locked.
    tread = 0.75 + 0.25 * np.sin((v + u * 0.05) * 420)
    fade = lanes * tread * np.clip((0.5 - np.abs(u)) * 5, 0, 1) * (0.55 + 0.45 * dust)
    put(4, Image.new("RGBA", (size, size), (16, 15, 17, 205)), fade)

    picture, pen = blank((140, 90, 50))
    for i in range(46):  # Leaves, each its own colour.
        x, y = dice.normal(256, 105, 2)
        turn, long = dice.uniform(0, np.pi * 2), dice.uniform(15, 27)
        colour = [(168, 104, 46), (134, 74, 38), (186, 140, 62), (112, 104, 54)][dice.integers(4)]
        ring = [(np.cos(a) * long, np.sin(a) * long * 0.42 * (1 - 0.3 * np.cos(a))) for a in np.linspace(0, np.pi * 2, 12)]
        pen.polygon([(x + a * np.cos(turn) - b * np.sin(turn), y + a * np.sin(turn) + b * np.cos(turn)) for a, b in ring], fill=colour + (255,))
    put(5, picture)

    picture, pen = blank((58, 57, 62))  # A newer patch of road, sealed around the edge.
    pen.rounded_rectangle((24, 60, 488, 452), 60, fill=(17, 16, 19, 235))
    pen.rounded_rectangle((42, 78, 470, 434), 46, fill=(47, 46, 51, 235))
    put(6, picture)

    picture, pen = blank((225, 216, 196))
    for i in range(7):  # Flyers nobody read.
        x, y = dice.uniform(90, 420, 2)
        turn = dice.uniform(0, np.pi)
        box = lambda w, h, dx=0, dy=0: [(x + (a + dx) * np.cos(turn) - (b + dy) * np.sin(turn), y + (a + dx) * np.sin(turn) + (b + dy) * np.cos(turn))
                                        for a, b in ((-w, -h), (w, -h), (w, h), (-w, h))]
        pen.polygon(box(30, 41), fill=(222, 212, 190, 255))
        pen.polygon(box(22, 8, 0, -24), fill=[(190, 70, 50, 255), (50, 120, 130, 255)][i % 2])
        for line in range(4):
            pen.polygon(box(22, 2, 0, -4 + line * 10), fill=(120, 112, 104, 255))
    put(7, picture)
    sheet.save(OUT / "details.png", optimize=True)


details()
for name in ("surface", "relief", "details"):
    print(name, (OUT / f"{name}.png").stat().st_size // 1024, "KB")
