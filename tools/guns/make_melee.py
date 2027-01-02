"""Remodels melee weapons from five CC BY 4.0 packs into assets/weapons/melee.glb, one node each.

python3 tools/guns/make_melee.py FOLDER_WITH_THE_PACKS

Each is laid along one axis, thickened and given a bigger head so that it reads from high above, cut down
to a game's triangle count, and painted in flat zones like the guns. Nails and wraps are made here.
"""
import sys
from pathlib import Path

import numpy as np

import glb
import more_melee
import pack
import scene
import shapes
from make_guns import linear, simplify
from shapes import Part

OUT = Path(__file__).resolve().parents[2] / "assets/weapons"
ABOUT = {"about": "Melee weapons changed by us. Sources: Melee Weapons Pack by MadeByYeshe, PSX Melee Pack by IIShazlyII, "
         "Retro / PSX-like Horror Melee Weapons Pack by turnip_liker, Egyptian Weapons by Kelisei Ventura, Weapon Pack by OBUR Games. All CC BY 4.0."}
WOOD, STEEL, DARK, RED = (0.42, 0.2, 0.07), (0.5, 0.53, 0.57), (0.035, 0.035, 0.045), (0.55, 0.03, 0.02)
TAPE, BRONZE, EDGE, GOLD = (0.95, 0.55, 0.03), (0.62, 0.3, 0.1), (0.82, 0.86, 0.9), (0.8, 0.48, 0.08)

# length: metres from end to end. grip: where the right hand holds, as a share of the length.
# fat: how much thicker across (height, width). head: from this share on, this much bigger still.
# from: where the cutting edge starts, if not with the last colour. paint: (up to this share of the length, colour). edge: how near the cutting side turns bright.
MELEE = {
    "hammer": {"file": "retro", "node": "hammer", "length": 0.98, "grip": 0.2, "fat": (0.95, 0.8), "head": (0.8, 1.6, 2.1),
        "paint": ((0.05, DARK), (0.3, TAPE), (0.8, WOOD), (1, STEEL))},
    "bat": {"file": "8b59699e", "node": "Baseball_Bat_with_Nails_20", "length": 0.98, "grip": 0.14, "fat": (1.5, 1.5), "most": 420,
        "paint": ((0.34, DARK), (0.37, RED), (1, WOOD)), "nails": 16},
    "axe": {"file": "6971be25", "node": "Fire Axe", "length": 1.0, "grip": 0.2, "fat": (1.15, 1.7), "head": (0.74, 1.15, 1.4),
        "paint": ((0.3, DARK), (0.74, WOOD), (1, RED)), "edge": 0.3, "from": 0.86},
    "cleaver": {"file": "retro", "node": "cleaver", "length": 0.66, "grip": 0.18, "fat": (1.25, 1.7),
        "paint": ((0.39, DARK), (1, STEEL)), "edge": 0.2},
    "baton": {"file": "6971be25", "node": "Police Baton", "length": 0.78, "grip": 0.2, "fat": (1.35, 1.35),
        "paint": ((0.27, DARK), (0.34, (0.05, 0.09, 0.2)), (0.38, TAPE), (0.86, (0.05, 0.09, 0.2)), (0.91, TAPE), (1, DARK))},
    "machete": {"file": "6971be25", "node": "Machete", "length": 0.86, "grip": 0.13, "fat": (1.35, 1.8),
        "paint": ((0.27, RED), (1, STEEL)), "edge": 0.3},
    "khopesh": {"file": "24ad5fb0", "node": "Kopesh", "length": 0.95, "grip": 0.1, "fat": (1.35, 1.5), "most": 430,
        "paint": ((0.03, GOLD), (0.16, (0.04, 0.12, 0.3)), (0.2, GOLD), (1, BRONZE)), "edge": 0.3},
}
# Which way round each lies in its own file: (end for end, edge for back).
TURNS = {"hammer": (1, 1), "bat": (1, 1), "axe": (1, 1), "cleaver": (1, -1), "baton": (1, 1), "machete": (-1, -1), "khopesh": (-1, 1)}
MELEE |= more_melee.MORE
TURNS |= more_melee.TURNS


def straight(points):
    """Longest side along x, next along z, thinnest along y, starting at 0."""
    middle = points.mean(0)
    _, _, axes = np.linalg.svd(points - middle, full_matrices=False)
    laid = (points - middle) @ axes.T
    if np.linalg.det(axes) < 0:
        laid[:, 2] *= -1
    return laid[:, [0, 2, 1]] * (1, -1, 1)


def split(corners, height):
    """The same faces, cut along the line where height is 0."""
    done = []
    for face, h in zip(corners, height(corners)):
        if h.min() > -1e-5 or h.max() < 1e-5:
            done.append(face)
            continue
        above = []
        below = []
        for i in range(3):
            a, b, ha, hb = face[i], face[(i + 1) % 3], h[i], h[(i + 1) % 3]
            if ha >= 0:
                above.append(a)
            if ha <= 0:
                below.append(a)
            if ha * hb < 0:
                above.append(a + (b - a) * ha / (ha - hb))
                below.append(above[-1])
        for ring in (above, below):
            done += [np.array((ring[0], ring[i], ring[i + 1])) for i in range(1, len(ring) - 1)]
    done = np.array(done)
    area = np.linalg.norm(np.cross(done[:, 1] - done[:, 0], done[:, 2] - done[:, 0]), axis=1)
    return done[area > 1e-7]


def sharpened(corners, start, share, steps=5):
    """Cuts a bright strip along the cutting side (up) from start to the tip, and says which faces are in it."""
    cuts = np.linspace(max(start, corners[corners.mean(1)[:, 0] > start][:, :, 0].min()), corners[:, :, 0].max(), steps + 1)
    for x in cuts[1:-1]:
        corners = split(corners, lambda p: p[..., 0] - x)
    places = corners.reshape(-1, 3)
    line = []
    for x in cuts:
        near = places[abs(places[:, 0] - x) < (cuts[1] - cuts[0]) * 0.25]
        if not len(near):
            near = places[np.argsort(abs(places[:, 0] - x))[:6]]
        line.append(near[:, 2].max() - share * np.ptp(near[:, 2]))

    def height(p):
        return np.where(p[..., 0] < start - 1e-5, -1.0, p[..., 2] - np.interp(p[..., 0], cuts, line))

    blade = corners.mean(1)[:, 0] > start
    corners = np.concatenate([corners[~blade], split(corners[blade], height)])
    middle = corners.mean(1)
    return corners, (middle[:, 0] > start) & (height(middle) > 0)


def nail(at, out):
    """A bent nail driven through the bat."""
    point, side = np.array(at, float), np.array(out, float)
    across = np.cross(side, (1, 0, 0))
    ring = [across * 0.0075, np.array((0.0075, 0, 0)), -across * 0.0075, np.array((-0.0075, 0, 0))]
    tip, corners = point + side * 0.085 + np.array((0.012, 0, 0)), []
    for i in range(4):
        corners.append((point + ring[i], point + ring[(i + 1) % 4], tip))
    corners = np.array(corners)
    outward = np.einsum("ij,ij->i", np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]), corners.mean(1) - point - side * 0.03)
    corners[outward < 0] = corners[outward < 0][:, ::-1]
    return shapes.flat(corners, STEEL)


def staff():
    """Roxy's, made here: a dark pole with a wrapped grip and gold ends. No pack has one."""
    wood, wrap, gold = more_melee.DARK_WOOD, RED, GOLD
    part = shapes.lathe([(0, 0), (0, 0.022), (1.65, 0.022), (1.65, 0)], wood, sides=10)
    for x in (0.0, 1.43):
        part = part + shapes.lathe([(x - 0.01, 0), (x - 0.01, 0.026), (x, 0.032), (x + 0.22, 0.032), (x + 0.23, 0.026), (x + 0.23, 0)], gold, sides=10)
        for ring in (0.05, 0.165):
            part = part + shapes.lathe([(x + ring, 0.03), (x + ring + 0.008, 0.039), (x + ring + 0.024, 0.039), (x + ring + 0.032, 0.03)], wrap, sides=10)
    for i in range(7):
        x = 0.54 + i * 0.045
        part = part + shapes.lathe([(x, 0.022), (x + 0.006, 0.029), (x + 0.036, 0.029), (x + 0.042, 0.022)], wrap, sides=10)
    return part


def letter_opener():
    """Dot's: a long thin blade that no pack has, with a parcel-pink handle."""
    def blade(points, half, colour):
        """Flat on the sides, an edge along the top and the bottom. points: (along, low, high)."""
        faces = []
        for (xa, la, ha), (xb, lb, hb) in zip(points, points[1:]):
            for side in (-1, 1):
                ma, mb = (xa, side * half * (ha > la), (la + ha) / 2), (xb, side * half * (hb > lb), (lb + hb) / 2)
                for a, b, c in (((xa, 0, la), (xb, 0, lb), mb), ((xa, 0, la), mb, ma), (ma, mb, (xb, 0, hb)), (ma, (xb, 0, hb), (xa, 0, ha))):
                    faces.append((a, b, c) if side < 0 else (a, c, b))
        faces = np.array(faces)
        return shapes.flat(faces[np.linalg.norm(np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0]), axis=1) > 1e-9], colour)
    steps = np.linspace(0, 1, 9)
    steel = blade([(0.17 + 0.39 * t, -0.03 * (1 - t ** 3), 0.03 * (1 - t ** 2)) for t in steps], 0.012, STEEL)
    grip = shapes.lathe([(0, 0), (0, 0.022), (0.02, 0.029), (0.08, 0.024), (0.15, 0.027), (0.16, 0)], more_melee.PINK, sides=10)
    guard = shapes.lathe([(0.155, 0), (0.155, 0.04), (0.175, 0.04), (0.18, 0)], GOLD, sides=10)
    rings = shapes.lathe([(0.04, 0.026), (0.045, 0.031), (0.055, 0.031), (0.06, 0.026)], GOLD, sides=10)
    return steel + grip + guard + rings + rings.moved((0.07, 0, 0))


def shield(folder, spec):
    """Held flat side forward: along x, face up (z)."""
    gun = pack.find(folder, spec["file"][5:])
    part = shapes.flat((gun.points @ np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float))[gun.faces] * spec["length"] / 46.7, (0, 0, 0))
    part.colours = np.array([DARK, more_melee.BLUE, more_melee.GREY, (0.45, 0.6, 0.7)])[gun.piece]
    return part.moved((10.8 * spec["length"] / 46.7, 0, 0))


def source(folder, spec):
    """The chosen parts of a pack, as (names, points, faces, colours)."""
    if spec["file"].startswith("pack:"):
        gun = pack.find(folder, spec["file"][5:])
        return [([], gun.points, gun.faces, gun.colour)]
    path = next(p for p in sorted(folder.glob("*.glb")) if spec["file"] in p.name)
    wanted = [spec["node"]] if isinstance(spec["node"], str) else spec["node"]
    fits = lambda names: any(n in names or (n.endswith("_") and n[:-1] in names) or any(t.startswith(n + ".") for t in names) for n in wanted)
    return [part for part in scene.load(path) if fits(part[0])]


def build(folder, name):
    spec = MELEE[name]
    if spec.get("shield"):
        return shield(folder, spec).moved((-0.57 * spec["length"], 0, 0)), np.zeros(3)
    if spec["file"] == "made":
        part = staff() if name == "support_staff" else letter_opener()
        print(f"{name:16} {len(part.corners):5} triangles")
        return part.moved((-spec["grip"] * spec["length"], 0, 0)), np.zeros(3)
    chosen = source(folder, spec)
    base, points, faces = 0, [], []
    for _, own, order, _ in chosen:
        points.append(own)
        faces.append(order + base)
        base += len(own)
    points, faces = straight(np.concatenate(points)), np.concatenate(faces)
    along, up = TURNS[name]
    points *= (along, along * up, up)
    points[:, 0] -= points[:, 0].min()
    long = points[:, 0].max()
    points *= spec["length"] / long
    # The handle's own middle is the axis, not the middle of the whole thing.
    share = points[:, 0] / spec["length"]
    handle = points[share < 0.3]
    points[:, 1:] -= (handle[:, 1:].min(0) + handle[:, 1:].max(0)) / 2
    points[:, 2] *= spec["fat"][0]
    points[:, 1] *= spec["fat"][1]
    if "head" in spec:
        start, tall, wide = spec["head"]
        points[share > start] *= (1, wide, tall)
    corners = points[faces]
    part = shapes.flat(corners, (0, 0, 0))
    most = spec.get("most", 560 if name in more_melee.MORE else len(corners))
    part = simplify(part, most)
    if len(part.corners) > most * 1.3 and "wire" not in spec:  # Many loose bits: weld them coarser
        part = simplify(part, most, 9, 2)
    length, corners = spec["length"], part.corners
    # Cut the faces where the paint changes, so that every colour ends in a clean line.
    for end, _ in spec["paint"][:-1]:
        corners = split(corners, lambda p, x=end * length: p[..., 0] - x)
    edge = np.zeros(len(corners), bool)
    if "edge" in spec:
        corners, edge = sharpened(corners, spec.get("from", spec["paint"][-2][0]) * length, spec["edge"])
    along = corners.mean(1)[:, 0] / length
    colours = np.zeros((len(corners), 3))
    for end, colour in reversed(spec["paint"]):
        colours[along <= end + 1e-6] = colour
    colours[edge] = EDGE
    if "wire" in spec:  # The bat comes first in the file, then its wire
        out = np.linalg.norm(corners.mean(1)[:, 1:], axis=1)
        thick = np.array([np.percentile(out[abs(along - a) < 0.06], 45) for a in along])
        colours[(along > 0.5) & (out > thick * 1.12)] = STEEL
    part = shapes.flat(corners, (0, 0, 0))
    part.colours = colours
    for i in range(spec.get("nails", 0)):
        turn = i * 2.4
        out = np.array((0, np.cos(turn), np.sin(turn)))
        at = 0.58 + 0.36 * i / spec["nails"]
        part = part + nail(np.array((at * spec["length"], 0, 0)) + out * 0.03, out)
    grip = np.array((spec["grip"] * spec["length"], 0, 0))
    print(f"{name:16} {len(part.corners):5} triangles, {np.ptp(part.corners.reshape(-1, 3), 0).round(2)} m")
    return part.moved(-grip), np.zeros(3)


if __name__ == "__main__":
    packs = Path(sys.argv[1])
    glb.write(OUT / "melee.glb", {name: build(packs, name) for name in MELEE}, {}, ABOUT)
