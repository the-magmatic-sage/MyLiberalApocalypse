#!/usr/bin/env python3
"""Marks which parts of each sculpted hero can be dyed: python3 tools/clothes/make_dyes.py [chad dot ...]

Run it again after tools/sculpt/make_hero.py, because every bake lays the picture out anew. Writes
assets/models/NAME_dye.png (red: main work clothes, green: second colour, blue: hair and brows) and
data/dye_shades.json (how bright each of those is painted, so that a dye keeps folds and shadows).
Needs numpy, scipy and pillow.
"""
import io, json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/sculpt"))
import heroes, sdf

SIZE = 512
HAIR = ["hair", "sides", "beard", "brows", "tail", "fringe", "bun", "knot", "crop", "locks", "sweep"]
# Part names from tools/sculpt/heroes.py. Names a hero does not have are skipped.
PARTS = {
    "chad": (["vest"], ["pants"]),
    "dot": (["top", "sleeves"], ["pants"]),
    "mark": (["top", "sleeves", "hood", "pocket", "belt"], ["pants"]),
    "roxy": (["top", "sleeves", "pants", "collar"], ["belt", "band"]),
    "aleika": (["top", "sleeves"], ["belt", "scarf", "cuffs", "apron"]),
    "red": (["top", "sleeves", "cuffs", "collar"], ["pants"]),
}


def read(path):
    """Corners, picture places, faces and the colour picture of a hero's model."""
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    head, blob = json.loads(raw[20:20 + size]), raw[28 + size:]
    def view(i):
        v = head["bufferViews"][i]
        return blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
    def rows(i, kind, across):
        a = head["accessors"][i]
        return np.frombuffer(view(a["bufferView"]), kind)[:a["count"] * across].reshape(-1, across)
    shape = head["meshes"][0]["primitives"][0]
    at = shape["attributes"]
    look = head["materials"][shape.get("material", 0)]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    picture = Image.open(io.BytesIO(view(head["images"][head["textures"][look]["source"]]["bufferView"]))).convert("RGB")
    return rows(at["POSITION"], np.float32, 3), rows(at["TEXCOORD_0"], np.float32, 2), rows(shape["indices"], np.uint32, 1).reshape(-1, 3), picture


def lay_out(v, uv, faces):
    """The point of the body behind every pixel."""
    place, done = np.zeros((SIZE, SIZE, 3), np.float32), np.zeros((SIZE, SIZE), bool)
    flat = uv * SIZE - .5
    for face in faces:
        a, b, c = flat[face]
        low, high = np.floor(flat[face].min(0)).astype(int), np.ceil(flat[face].max(0)).astype(int)
        x, y = [m.ravel() for m in np.meshgrid(np.arange(low[0], high[0] + 1), np.arange(low[1], high[1] + 1))]
        area = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(area) < 1e-9:
            continue
        p = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / area
        q = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / area
        share = np.stack([p, q, 1 - p - q], 1)
        inside = (share > -.08).all(1) & (x >= 0) & (x < SIZE) & (y >= 0) & (y < SIZE)
        place[y[inside], x[inside]] = share[inside] @ v[face]
        done[y[inside], x[inside]] = True
    return place, done


def painted_over(part, points):
    """Where a pattern puts a different colour on the cloth, such as a stripe or a button."""
    if not part["pat"]:
        return np.zeros(len(points), bool)
    plain = np.repeat(part["col"][None], len(points), 0)
    other = part["pat"](points, plain)
    like = (plain * other).sum(1) / (np.linalg.norm(plain, axis=1) * np.linalg.norm(other, axis=1) + 1e-6)
    return (like < .97) | (np.abs(np.log((other.sum(1) + .05) / (plain.sum(1) + .05))) > .5)


def make(name):
    v, uv, faces, picture = read(ROOT / f"assets/models/{name}.glb")
    sculpt = heroes.HEROES[name]().S
    sculpt.fit((-1.0, -.05, -.5), (1.0, 2.2, .5))
    place, done = lay_out(v, uv, faces)
    p = place[done]
    for _ in range(4):  # The game's model is rougher than the sculpt, so each point is first pulled onto it.
        p = p - sculpt.nrm(p) * np.clip(sdf.spread(sculpt.d, p), -.03, .03)[:, None] * .8
    owner = sdf.spread(lambda q: sculpt.all(q).argmin(0), p)
    marks = np.zeros((len(p), 3))
    for i, part in enumerate(sculpt.g):
        mine = owner == i
        for channel, names in enumerate((*PARTS[name], HAIR)):
            if mine.any() and part["name"] in names:
                marks[mine, channel] = ~painted_over(part, p[mine])
    full = np.zeros((SIZE, SIZE, 3))
    full[done] = marks
    near = ndimage.distance_transform_edt(~done, return_distances=False, return_indices=True)
    full = full[near[0], near[1]]
    Image.fromarray((full * 255).astype(np.uint8)).save(ROOT / f"assets/models/{name}_dye.png", optimize=True)
    colour = np.asarray(picture.resize((SIZE, SIZE), Image.LANCZOS)) / 255.
    light = (np.where(colour <= .04045, colour / 12.92, ((colour + .055) / 1.055) ** 2.4)) @ [.2126, .7152, .0722]
    return [round(float(np.median(light[done & (full[..., c] > .5)])), 4) for c in range(3)]


if __name__ == "__main__":
    notes = ROOT / "data/dye_shades.json"
    shades = json.loads(notes.read_text()) if notes.exists() else {}
    for name in sys.argv[1:] or [part for part in PARTS if not (ROOT / f"assets/models/{part}_fit.tres").exists()]:  # the others come with their models, from tools/characters
        shades[name] = make(name)
        print(name, shades[name], flush=True)
    notes.write_text("{\n" + ",\n".join(f'  "{k}": {json.dumps(shades[k])}' for k in PARTS if k in shades) + "\n}\n")
