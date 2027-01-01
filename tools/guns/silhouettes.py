"""Draws the side view of every gun for the HUD and the weapon bench: white, on nothing.

python3 tools/guns/silhouettes.py
"""
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SIZE, FINE = (256, 96), 4
TYPES = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def triangles(path):
    """Every triangle in the file, in the model's space."""
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    doc, blob = json.loads(data[20:20 + length]), data[28 + length:]

    def read(index):
        row = doc["accessors"][index]
        view = doc["bufferViews"][row["bufferView"]]
        start = view.get("byteOffset", 0) + row.get("byteOffset", 0)
        kind, wide = np.dtype(TYPES[row["componentType"]]), WIDTH[row["type"]]
        step = view.get("byteStride", kind.itemsize * wide)
        raw = np.ndarray((row["count"], wide), kind, blob, start, (step, kind.itemsize))
        return raw.astype(float)

    def walk(index, parent):
        node = doc["nodes"][index]
        place = np.eye(4)
        if "matrix" in node:
            place = np.array(node["matrix"]).reshape(4, 4).T
        else:
            x, y, z, w = node.get("rotation", (0, 0, 0, 1))
            turn = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
            place[:3, :3] = turn * np.array(node.get("scale", (1, 1, 1)))
            place[:3, 3] = node.get("translation", (0, 0, 0))
        place = parent @ place
        if "mesh" in node:
            for part in doc["meshes"][node["mesh"]]["primitives"]:
                points = read(part["attributes"]["POSITION"]) @ place[:3, :3].T + place[:3, 3]
                order = read(part["indices"]).astype(int).ravel() if "indices" in part else np.arange(len(points))
                yield points[order].reshape(-1, 3, 3)
        for child in node.get("children", ()):
            yield from walk(child, place)

    for top in doc["scenes"][doc.get("scene", 0)]["nodes"]:
        yield from walk(top, np.eye(4))


def draw(source, target):
    flat = np.concatenate(list(triangles(source)))[:, :, [2, 1]] * (1, -1)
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


out = ROOT / "assets/ui/guns"
out.mkdir(parents=True, exist_ok=True)
for file in sorted((ROOT / "assets/weapons").glob("*.glb")):
    if file.stem != "parts":
        draw(file, out / f"{file.stem}.png")
draw(ROOT / "assets/models/nail_gun.glb", out / "nail_gun.png")
