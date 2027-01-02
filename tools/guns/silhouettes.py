"""Draws the side view of every gun, attachment and melee weapon for the screens: white, on nothing.

python3 tools/guns/silhouettes.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import scene

ROOT = Path(__file__).resolve().parents[2]
SIZE, FINE = (256, 96), 4


def draw(shapes, target):
    """shapes: triangles in the model's space, (n, 3, 3)."""
    flat = shapes[:, :, [2, 1]] * (1, -1)
    low, high = flat.min((0, 1)), flat.max((0, 1))
    scale = min((SIZE[0] - 8) / (high - low)[0], (SIZE[1] - 8) / (high - low)[1]) * FINE
    middle = np.array(SIZE) * FINE / 2
    picture = Image.new("L", (SIZE[0] * FINE, SIZE[1] * FINE))
    pen = ImageDraw.Draw(picture)
    for corners in (flat - (low + high) / 2) * scale + middle:
        pen.polygon([tuple(c) for c in corners], fill=255, outline=255)
    alpha = picture.resize(SIZE, Image.LANCZOS)
    image = Image.new("RGBA", SIZE, (255, 255, 255, 0))
    image.putalpha(alpha)
    image.save(target, optimize=True)


def side(path):
    return np.concatenate([points[faces] for _, points, faces, _ in scene.load(path, colours=False)])


out = ROOT / "assets/ui/guns"
out.mkdir(parents=True, exist_ok=True)
for file in sorted((ROOT / "assets/weapons").glob("*.glb")):
    if file.stem not in ("parts", "melee", "crate"):
        draw(side(file), out / f"{file.stem}.png")
draw(side(ROOT / "assets/models/nail_gun.glb"), out / "nail_gun.png")
for file in ("parts", "melee"):
    for name, points, faces, _ in scene.load(ROOT / f"assets/weapons/{file}.glb", colours=False):
        if name[-1] not in ("shell", "grenade", "clip", "loader", "round", "ball", "rocket"):
            draw(points[faces], out / f"{name[-1]}.png")
for name, points, faces, _ in scene.load(ROOT / "assets/weapons/parts.glb", colours=False):
    if name[-1] == "clip":
        draw(points[faces], out / "heavy_rounds.png")
for file, attachment in (("rifle", "big_mag"), ("smg", "fast_mag")):
    for name, points, faces, _ in scene.load(ROOT / f"assets/weapons/{file}.glb", colours=False):
        if name[-1] == "mag":
            draw(points[faces], out / f"{attachment}.png")
