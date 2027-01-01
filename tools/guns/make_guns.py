"""Takes guns from the OBUR Games weapon pack apart and rebuilds them for this game.

python3 tools/guns/make_guns.py FOLDER_WITH_THE_PACK [gun ...]

Every gun becomes assets/weapons/<name>.glb with its moving parts as separate nodes, and empty nodes that
mark where hands, muzzle and attachments go. Needs numpy, scipy, Pillow and fast-simplification.
"""
import sys
from pathlib import Path

import fast_simplification
import numpy as np

import glb
import pack
import shapes
from shapes import Part, box, lathe, pitch

OUT = Path(__file__).resolve().parents[2] / "assets/weapons"
# Bigger than life, like the heroes, so a gun reads from the game's high camera.
HERO_SIZE = 1.2
ABOUT = {"author": "OBUR Games (Sketchfab)", "license": "CC-BY-4.0", "changes": "Split into moving parts, recoloured, "
         "resized, simplified, parts added or removed, for My Liberal Apocalypse"}
STEEL, DARK, BRASS, RED = (0.1, 0.1, 0.11), (0.03, 0.03, 0.035), (0.55, 0.33, 0.08), (0.5, 0.04, 0.03)
GLASS = (0.12, 0.35, 0.5)

# Piece numbers come from pack.py: 0 is the piece with the most triangles.
# Moving parts are (pieces, pivot). Everything not named stays in "body". Places are in the pack's units.
GUNS = {
    "pistol": {
        "from": "Tarran_Tactical", "scale": 0.031,
        "parts": {"slide": ([0, 7, 11], (0, 0, 1.5)), "trigger": ([6], (-0.4, 0, -0.3))},
        "main": [0, 4], "accent": [1],
        "at": {"right": (-3.2, 0, -2.6), "left": (-2.6, 0.9, -3.4), "sight": (-1.0, 0, 2.3), "under": (4.2, 0, -0.35),
               "eject": (-0.6, -0.7, 1.8), "bolt": (-3.0, 0, 2.2), "mag": (-4.4, 0, -6.9)},
    },
    "smg": {
        "from": "UMP45", "scale": 0.026, "flip": True,
        "parts": {"mag": ([1], (0.8, 0, -1.5)), "bolt": ([43], (6.2, 1.2, 1.5)), "trigger": ([21], (-3.5, 0, -1.6))},
        "main": [0, 25, 26, 27, 16, 18], "accent": [2, 19, 22, 15, 44, 1, 31, 58, 30],
        "at": {"right": (-6.3, 0, -3.2), "left": (5.4, 0, -1.0), "sight": (-3.0, 0, 2.6), "under": (6.2, 0, -1.0),
               "eject": (-0.4, -0.9, 0.6), "bolt": (6.2, 1.5, 1.5), "mag": (1.9, 0, -8.0)},
    },
    "carbine": {
        "from": "Colt_M4A1", "scale": 0.0235,
        "parts": {"mag": ([2], (1.8, 0, -2.7)), "bolt": ([13], (-7.0, 0, 2.8)), "trigger": ([15], (-2.9, 0, -1.2))},
        "main": [0, 9, 3], "accent": [1, 8, 12, 2], "drop": [11, 14],
        "at": {"right": (-7.3, 0, -4.4), "left": (9.6, 0, -0.2), "sight": (-1.5, 0, 3.5), "under": (12.2, 0, -0.1),
               "eject": (-2.0, -1.0, 1.7), "bolt": (-7.2, 0, 3.0), "mag": (2.6, 0, -7.6)},
    },
    "rifle": {
        "from": "AK-47", "scale": 0.0235,
        "parts": {"mag": ([0], (-3.0, 0, -0.6)), "bolt": ([14, 20, 22], (-1.5, -1.0, 1.5)), "trigger": ([12], (-8.4, 0, -0.7))},
        "main": [5, 21, 2, 6, 29, 0], "accent": [1, 4, 7, 11],
        "at": {"right": (-11.2, 0, -3.2), "left": (4.4, 0, -0.6), "sight": (-5.0, 0, 2.8), "under": (5.6, 0, -0.5),
               "eject": (-2.0, -1.0, 1.9), "bolt": (-1.5, -2.2, 1.5), "mag": (-1.6, 0, -6.2)},
    },
    "shotgun": {
        "from": "Mossberg_500_SWAT", "scale": 0.0245,
        "parts": {"pump": ([6], (18.4, 0, 1.7)), "trigger": ([20], (2.6, 0, 1.2))},
        "main": [2, 1, 21], "accent": [5, 6], "fixed": {**{n: RED for n in range(9, 16)}},
        "at": {"right": (-0.4, 0, -1.4), "left": (18.4, 0, 0.6), "sight": (5.5, 0, 4.2), "under": (26.6, 0, 1.2),
               "eject": (5.0, -1.5, 2.5), "load": (5.8, 0, 0.2), "bolt": (18.4, 0, 0.6), "mag": (5.0, 1.9, 2.4)},
    },
    "boomstick": {
        "from": "Weatherby_Orion", "scale": 0.025,
        "parts": {"barrel": ([3, 4, 9, 0], (0.6, 0, 0.3)), "lever": ([5], (-2.2, 0, 1.4)), "trigger": ([6], (-4.0, 0, -0.4))},
        "main": [0, 1], "accent": [3, 4], "most": 5000,
        "at": {"right": (-5.6, 0, -0.5), "left": (5.6, 0, -0.3), "eject": (-0.6, 0, 1.2), "load": (-1.4, 0, 0.9),
               "bolt": (5.6, 0, -0.3), "mag": (-1.4, 0, 0.9)},
    },
    "lmg": {
        "from": "M249", "scale": 0.0245, "shift": (0, 1, 0),
        "parts": {"mag": ([4, 34, 43], (-3.3, 0.5, -1.5)), "belt": ([3, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18], (-3.3, 1.0, 0.0)),
                  "cover": ([19, 28, 33, 52, *range(55, 91)], (-1.05, 0, 2.05)), "bolt": ([23], (-4.0, -2.0, 0.4)),
                  "trigger": ([36], (-7.5, 0, -2.6))},
        "main": [24, 25, 26, 19, 29], "accent": [4, 6, 27, 34, 43], "drop": [39, 40, 44, 45, 48, 49, 50, 51],
        "most": 9000, "closed": ("cover", -73),
        "at": {"right": (-11.4, 0, -5.2), "left": (4.8, 0, -3.2), "sight": (-8.6, 0, 3.0), "under": (9.6, 0, -3.0),
               "eject": (-3.0, -1.7, 0.3), "bolt": (-4.6, -2.8, 0.4), "mag": (-3.3, 1.4, -10.0), "cover": (-10.5, 0, 3.0)},
    },
    "sniper": {
        "from": "Barret_M82A1", "scale": 0.0245,
        "parts": {"mag": ([4], (-3.7, 0, -1.6)), "bolt": ([26, 27], (-1.3, -1.0, -0.3)), "trigger": ([28], (-8.0, 0, -2.5))},
        "main": [1, 0], "accent": [9, 7, 35, 4, 3], "drop": [2, 5, 6, *range(16, 24), 29, 30, 31, 32, 67, 68, 87, 88],
        "at": {"right": (-11.0, 0, -4.0), "left": (5.6, 0, -1.0), "sight": (-4.0, 0, 1.0), "under": (10.4, 0, -0.8),
               "eject": (-3.0, -0.9, 0.0), "bolt": (-1.3, -2.1, -0.3), "mag": (-3.6, 0, -6.0)},
    },
    "launcher": {
        "from": "Mikor_MGL", "scale": 0.0205, "move": {6: (-4.4, 0, 0)},
        "parts": {"cylinder": ([2], (-3.8, 0, 0)), "trigger": ([15], (-8.6, 0, 0.6))},
        "main": [24, 16, 18, 13], "accent": [2, 9, 12, 8, 17, 21], "most": 6500,
        "at": {"right": (-13.0, 0, -2.2), "left": (3.2, 0, -2.6), "sight": (-4.5, 0, 6.1), "eject": (-4.0, 2.0, 0.0),
               "load": (-6.8, 2.6, 0.5), "bolt": (-4.0, 4.0, 0.5), "mag": (-6.8, 2.6, 0.5)},
    },
}


def linear(colour):
    return np.where(colour <= 0.04045, colour / 12.92, ((colour + 0.055) / 1.055) ** 2.4)


def pick(gun, pieces, spec):
    """Those pieces as one Part, with paint zones. Painted corners keep only their shade, around 0.5."""
    chosen = np.isin(gun.piece, pieces)
    faces, piece, colour = gun.faces[chosen], gun.piece[chosen], gun.colour[chosen]
    zone = np.where(np.isin(piece, spec.get("main", [])), 1, np.where(np.isin(piece, spec.get("accent", [])), 2, 0))
    # The pack's pure black would be a hole in the picture, so steel never goes darker than this.
    out = np.maximum(linear(colour), 0.022)
    for number, fixed in spec.get("fixed", {}).items():
        out[piece == number] = fixed
    bright, strength = colour.max(1), np.ptp(colour, 1)
    for number in np.unique(piece):
        own = piece == number
        # A few loud triangles on a grey piece are a detail, such as a brass window: keep their colour.
        loud = own & (strength > 0.3)
        if loud.sum() < own.sum() * 0.5:
            zone[loud] = 0
        painted = own & (zone > 0)
        if painted.any():
            usual = np.median(bright[painted])
            shade = ((bright[painted] + 0.25) / (usual + 0.25)).clip(0.55, 1.6) * 0.5
            out[painted] = shade[:, None]
    return Part(gun.points[faces], gun.normals[faces], out, zone)


def simplify(part, most):
    """Fewer triangles where a piece is far denser than the picture needs. Colours come from the nearest old face."""
    if len(part.corners) <= most:
        return part
    points, index = np.unique(part.corners.reshape(-1, 3).round(4), axis=0, return_inverse=True)
    new_points, new_faces = fast_simplification.simplify(points.astype("f4"), index.reshape(-1, 3).astype("i4"),
                                                         1 - most / len(part.corners), agg=3)
    corners = new_points[new_faces].astype(float)
    middle, old = corners.mean(1), part.corners.mean(1)
    near = np.array([np.argmin(((old - m) ** 2).sum(1)) for m in middle])
    plain = shapes.flat(corners, (0, 0, 0))
    return Part(corners, plain.normals, part.colours[near], part.zones[near])


def pistol_mag():
    """Slides along the grip. The pack's pistol has none."""
    ring = [(-0.42, -1.0), (0.42, -1.0), (0.42, 1.0), (-0.42, 1.0)]
    body = shapes.prism(ring, 0.0, 6.4, STEEL) + box((-0.35, -0.55, -1.25), (0.15, 0.55, 1.25), (0.5,) * 3, 2)
    round_ = lathe([(0, 0), (0.0, 0.33), (1.0, 0.33), (1.5, 0.1), (1.6, 0)], BRASS, sides=8).moved((-0.8, 0, 0))
    body = body + round_.turned(pitch(-90)).moved((6.5, 0, 0))
    lean = pitch(69)  # The mag's length, along the grip
    return body.turned(lean).moved((-4.45, 0, -6.55))


def shell(length=2.4, radius=0.62, case=RED):
    return (lathe([(0, 0), (0, radius * 1.1), (0.15, radius * 1.1), (0.15, radius), (0.6, radius)], BRASS, sides=10)
            + lathe([(0.6, radius), (length, radius), (length, radius * 0.5), (length - 0.1, 0)], case, sides=10))


def grenade():
    return (lathe([(0, 0), (0, 1.05), (1.6, 1.05), (1.6, 0.95)], BRASS, sides=12)
            + lathe([(1.6, 0.95), (2.6, 0.95), (3.5, 0.6), (3.8, 0)], (0.5,) * 3, 2, sides=12))


def attachments(folder):
    """Each sits at the gun's marker: muzzle parts start at x = 0, sights and grips hang on their rail."""
    half = (0.5,) * 3
    silencer = lathe([(-0.3, 0.45), (-0.3, 0.75), (0.2, 1.0), (1.0, 1.0), (1.05, 0.9), (1.35, 0.9), (1.4, 1.0), (7.6, 1.0),
                      (7.9, 0.85), (7.9, 0.32), (7.2, 0.3), (7.2, 0)], half, 2, 16)
    brake = lathe([(-0.3, 0.45), (-0.3, 0.7), (0.3, 0.85), (2.6, 0.85), (2.7, 0.7), (2.7, 0.3), (2.0, 0.3), (2.0, 0)], STEEL, sides=12)
    for x in (0.6, 1.4):
        brake = brake + box((x, -0.95, -0.35), (x + 0.45, 0.95, 0.35), DARK)
    dot = box((-1.3, -0.55, 0), (1.3, 0.55, 0.4), STEEL) + box((-1.0, -0.7, 0.4), (1.1, 0.7, 0.8), half, 2)
    for side in (-1, 1):
        dot = dot + box((0.5, min(side * 0.7, side * 0.5), 0.8), (0.9, max(side * 0.7, side * 0.5), 2.0), half, 2, 0.05)
    dot = dot + box((0.5, -0.7, 1.9), (0.9, 0.7, 2.1), half, 2, 0.05) + box((0.66, -0.5, 0.8), (0.72, 0.5, 1.9), GLASS, 0, 0.01)
    barrett = pack.find(folder, "Barret_M82A1")
    spec = {"accent": [2]}
    scope = simplify(pick(barrett, [2, 5, 6, 16, 17, 18, 19, 20, 21, 22, 23, 30, 31, 67, 68, 87, 88], spec), 900).moved((4.0, 0, -1.0))
    scope = scope + lathe([(0, 0), (0, 0.85)], GLASS, sides=12).turned(np.diag([-1.0, 1, 1])).moved((8.06, 0, 1.5))
    launcher = pack.find(folder, "Mikor_MGL")
    grip = pick(launcher, [6], {"accent": [6]}).moved((-7.6, 0, -0.4)).scaled(0.8)
    laser = box((-1.5, -0.55, -1.0), (1.5, 0.55, 0), half, 2) + lathe([(0, 0.28), (0.35, 0.28), (0.35, 0.15), (0.2, 0)], RED, sides=10).moved((1.5, 0, -0.5))
    return {"silencer": silencer, "brake": brake, "dot": dot, "scope": scope, "grip": grip, "laser": laser,
            "shell": shell(), "grenade": grenade()}


def build(folder, name):
    spec = GUNS[name]
    gun = pack.find(folder, spec["from"])
    if spec.get("flip"):
        gun.points, gun.normals = gun.points * (-1, -1, 1), gun.normals * (-1, -1, 1)
    gun.points = gun.points + np.array(spec.get("shift", (0, 0, 0)))
    for number, by in spec.get("move", {}).items():
        gun.points[np.unique(gun.faces[gun.piece == number])] += by
    scale = spec["scale"] * HERO_SIZE
    every = set(range(gun.piece.max() + 1)) - set(spec.get("drop", []))
    moving = {part: pieces for part, (pieces, _) in spec["parts"].items()}
    groups = {"body": sorted(every - {n for pieces in moving.values() for n in pieces})} | moving
    total = len(gun.faces)
    share = min(1.0, spec.get("most", total) / total)
    at = dict(spec["at"])
    # The pistol grip is the gun's origin, so every gun hangs from the right hand.
    origin = np.array(at["right"], float)
    front = gun.points[np.unique(gun.faces[np.isin(gun.piece, groups["body"] + moving.get("barrel", []))])]
    tip = front[front[:, 0] > front[:, 0].max() - 0.3]
    at["muzzle"] = (front[:, 0].max(), 0, (tip[:, 2].min() + tip[:, 2].max()) / 2)
    parts = {}
    for part, pieces in groups.items():
        made = pick(gun, pieces, spec)
        made = simplify(made, max(60, int(len(made.corners) * share)))
        pivot = np.array(spec["parts"][part][1] if part != "body" else origin, float)
        if spec.get("closed", ("",))[0] == part:
            made = made.turned(pitch(-spec["closed"][1]), pivot)
        parts[part] = (made.moved(-origin).scaled(scale), (pivot - origin) * scale)
    if name == "pistol":
        parts["mag"] = (pistol_mag().moved(-origin).scaled(scale), (np.array((-2.1, 0, -0.5)) - origin) * scale)
    points = {key: (np.array(place) - origin) * scale for key, place in at.items()}
    glb.write(OUT / f"{name}.glb", parts, points, ABOUT)
    print(f"{name:10} {sum(len(p.corners) for p, _ in parts.values()):6} triangles (pack: {total}), parts: {', '.join(parts)}")


if __name__ == "__main__":
    source = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for gun_name in sys.argv[2:] or GUNS:
        build(source, gun_name)
    if len(sys.argv) < 3:
        # One scale for all: about the middle of the guns' own.
        pieces = {key: (part.scaled(0.0245 * HERO_SIZE), np.zeros(3)) for key, part in attachments(source).items()}
        glb.write(OUT / "parts.glb", pieces, {}, ABOUT)
