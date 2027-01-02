"""Sculpts the heroes and gives each a full skeleton: python3 tools/sculpt/make_hero.py [chad dot mark roxy aleika red gun]
Without names it makes all of them, about a minute each.
Needs: pip install numpy scipy scikit-image xatlas fast-simplification trimesh pillow"""
import pathlib, sys, tempfile
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import sdf
import numpy as np, trimesh
from PIL import Image
import chars, glb, heroes

MODELS = HERE.parents[1] / "assets/models"
TRIANGLES, TEXTURE = 14000, 1024  # pictures are baked at twice this size and shrunk, for smooth edges
GUN_AT = np.array([0.08, 1.25, 0.34])
OWN = {"head": ("Head", ("cap", "hat", "headset")), "back": ("UpperChest", ("pack", "roll")), "waist": ("Hips", ("hardhat", "brim", "strap", "hammer", "hammerhead", "towel"))}  # models of their own, so that bought clothes can replace them
SKIN = ("skin", "hands", "feet")
FACE = ("skin", "eyes", "pupils", "beard", "brows", "sides", "hair", "tail", "fringe", "locks", "sweep", "crop", "bun", "band", "knot")
HIPS = ("belt", "metal")
ARMS = ("hands", "gloves", "sleeves", "cuffs", "wraps")
LEGS = ("pants", "shoes", "soles", "laces", "feet")
MOUTH = 0.06 * heroes.HEAD  # one unit of UV2, which tells the skin shader where the mouth is


def part(sculpt, names, inside):
    out = sdf.Sculpt()
    out.g = [g for g in sculpt.g if (g["name"] in names) == inside]
    return out


def solid(sculpt, triangles, texture, path, pivot, step=0.006):
    """A model without bones, such as a hat."""
    points = np.stack(np.meshgrid(*[np.arange(a, b, 0.03) for a, b in ((-1, 1), (0, 2.2), (-0.6, 1.2))], indexing="ij"), -1).reshape(-1, 3).astype(np.float32)
    near = points[sculpt.d(points) < 0.03]
    with tempfile.TemporaryDirectory() as tmp:
        sdf.bake(sculpt, near.min(0) - 0.05, near.max(0) + 0.05, triangles, texture, f"{tmp}/g.glb", step=step, clear=SKIN)
        mesh = next(iter(trimesh.load(f"{tmp}/g.glb").geometry.values()))
    mesh.apply_translation(-np.array(pivot, float))
    mesh.export(path)
    glb.add_tangents(path)


def ramp(x, low, high):
    return np.clip((x - low) / (high - low), 0, 1)


def along(p, a, b):
    d = b - a
    u = (p - a) @ d / (d @ d)
    return u, np.linalg.norm(p - a - np.clip(u, 0, 1)[:, None] * d, axis=1)


def skin_weights(hero, v, faces, group):
    """Who follows which bone. Each part of the sculpt has its own rule, then the edges between them are evened out."""
    names, at, u = list(hero.B), {k: np.array(p, float) for k, p in hero.at.items()}, hero.u
    W = np.zeros((len(v), len(names)))

    def give(rows, name, amount=1.0):
        W[rows, names.index(name)] += amount

    def chain(rows, stops, t):
        for k, name in enumerate(stops):
            give(rows, name, np.clip(1 - np.abs(t - k), 0, 1))

    for i in np.unique(group):
        rows = np.where(group == i)[0]
        p = v[rows]
        if i in FACE:
            chain(rows, ["UpperChest", "Neck", "Head"], 2 * ramp(p[:, 1], 1.53 * u, 1.65 * u))
            q = (p - hero.H) / heroes.HEAD
            jaw = ramp(-q[:, 1] - 0.083, -0.003, 0.020) * ramp(q[:, 2], -0.02, 0.04) * ramp(q[:, 1], -0.19, -0.145)
            lift = {side: np.exp(-(((q - [m * 0.046, 0.038, 0.105]) / [0.034, 0.017, 0.03]) ** 2).sum(1)) for side, m in (("Left", 1), ("Right", -1))} if i in ("skin", "brows") else {}
            if i == "brows":
                lift = {"Left": (q[:, 0] > 0) * 1.0, "Right": (q[:, 0] <= 0) * 1.0}
            if i not in ("skin", "beard", "brows"):
                jaw = jaw * 0
            for bone, amount in [("Jaw", jaw)] + [(side + "Brow", a) for side, a in lift.items()]:
                W[rows] *= (1 - amount)[:, None]
                give(rows, bone, amount)
        elif i in HIPS:
            give(rows, "Hips")
        elif i in ARMS:
            best = []
            for s in ("Left", "Right"):
                a, b, c = at[s + "UpperArm"], at[s + "LowerArm"], at[s + "Hand"]
                (u1, d1), (u2, d2), (u3, d3) = along(p, a, b), along(p, b, c), along(p, c, c + (c - b) * 0.6)
                t = np.where((d1 < d2) & (d1 < d3), np.minimum(u1, 1), np.where(d2 < d3, 1 + np.clip(u2, 0, 1), 2 + np.clip(u3, 0, 1)))
                best.append((np.minimum(np.minimum(d1, d2), d3), t))
            left = p[:, 0] > 0
            for s, mine, t in (("Left", left, best[0][1]), ("Right", ~left, best[1][1])):
                t = t[mine]
                soft = np.where(t < 1.5, ramp(t, 0.82, 1.18), 1 + ramp(t, 1.88, 2.06))  # bend only close to the elbow and the wrist
                chain(rows[mine], [s + "UpperArm", s + "LowerArm", s + "Hand"], soft)
                low, twist = names.index(s + "LowerArm"), names.index(s + "LowerArmTwist")
                share = ramp(t, 1.25, 1.7) * W[rows[mine], low]
                W[rows[mine], twist] += share
                W[rows[mine], low] -= share
                chest = (1 - ramp(t, -0.25, 0.2)) * 0.5
                W[rows[mine]] *= (1 - chest)[:, None]
                give(rows[mine], "UpperChest", chest)
        elif i in LEGS:
            for s, side in (("Left", 1), ("Right", -1)):
                mine = p[:, 0] * side >= 0
                q = p[mine]
                hip = ramp(q[:, 1], 0.86 * u, 1.02 * u)
                inner = ramp(np.abs(q[:, 0]), 0.0, 0.05) * 0.5 + 0.5
                thigh = (1 - hip) * inner
                give(rows[mine], "Hips", hip + (1 - hip) * (1 - inner))
                low, foot = 1 - ramp(q[:, 1], 0.49 * u, 0.62 * u), 1 - ramp(q[:, 1], 0.08, 0.17)
                toes = foot * ramp(q[:, 2] - at[s + "Toes"][2], -0.02, 0.03)
                give(rows[mine], s + "UpperLeg", thigh * (1 - low))
                give(rows[mine], s + "LowerLeg", thigh * low * (1 - foot))
                give(rows[mine], s + "Foot", thigh * (foot - toes))
                give(rows[mine], s + "Toes", thigh * toes)
        else:  # everything worn on the trunk
            chain(rows, ["Hips", "Spine", "Chest", "UpperChest"], 3 * ramp(p[:, 1], 1.04 * u, 1.41 * u))
            sw = hero.s.sw
            for s, side in (("Left", 1), ("Right", -1)):
                near = ramp(p[:, 0] * side, 0.62 * sw, 1.05 * sw) * ramp(p[:, 1], 1.38 * u, 1.50 * u) * 0.45
                W[rows] *= (1 - near)[:, None]
                give(rows, s + "UpperArm", near)
    W /= W.sum(1, keepdims=True)
    # Even the weights out over the surface, so joints bend in a curve. Texture seams share one vertex here.
    _, same = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    same = same.ravel()
    edges = np.unique(np.sort(np.concatenate([same[faces[:, [a, b]]] for a, b in ((0, 1), (1, 2), (2, 0))]), 1), axis=0)
    edges = edges[edges[:, 0] != edges[:, 1]]
    total = np.zeros((same.max() + 1, len(names)))
    total[same] = W
    degree = np.bincount(edges.ravel(), minlength=len(total))[:, None]
    for _ in range(4):
        around = np.zeros_like(total)
        np.add.at(around, edges[:, 0], total[edges[:, 1]])
        np.add.at(around, edges[:, 1], total[edges[:, 0]])
        total = 0.5 * total + 0.5 * around / np.maximum(degree, 1)
    print("largest weight jump along an edge: %.2f" % np.abs(total[edges[:, 0]] - total[edges[:, 1]]).sum(1).max())
    return total[same]


def make(name):
    hero = heroes.HEROES[name]()
    H, at = hero.H, {k: np.array(p, float) for k, p in hero.at.items()}
    apart = [n for _, names in OWN.values() for n in names]
    for slot, (bone, names) in OWN.items():
        own = part(hero.S, names, True)
        if own.g:
            solid(own, 900, 512, MODELS / f"{name}_{slot}.glb", at[bone])
    body = part(hero.S, apart, False)

    def focus(v):
        """The head gets 1.9 times the texels and triangles of the rest, and the hands 1.3 times."""
        out = v.copy()
        for centre, reach, size in ((H + [0, 0.01, 0], 0.15, 0.9), (at["LeftHand"], 0.12, 0.3), (at["RightHand"], 0.12, 0.3)):
            d = v - centre
            away = np.linalg.norm(d, axis=1, keepdims=True)
            out += d / np.maximum(away, 1e-6) * np.minimum(away, reach) * size
        return out

    veiny = max(0.0, hero.s.m - 0.6) / 0.7
    arm = tuple(tuple(at["Left" + j]) for j in ("UpperArm", "LowerArm", "Hand"))

    def surface(sculpt, p, n, group, rough):
        """Red: light passes through. Green: roughness. Blue: 0 is not skin, 0.4 is skin, up to 1 is a vein."""
        kind = np.array([g["name"] for g in sculpt.g])[group]
        skin = np.isin(kind, SKIN)
        on_head = chars.head_veins((p - H) / heroes.HEAD + np.array(heroes.CENTRE), heroes.CENTRE)
        veins = np.where(kind == "hands", chars.arm_veins(p, arm), np.where(kind == "skin", on_head, 0)) * min(1.0, veiny)
        q = np.abs((p - H) / heroes.HEAD)
        shines = (kind != "skin") | (q[:, 0] > 0.088) | ((q[:, 0] < 0.022) & ((p - H)[:, 2] > 0.108 * heroes.HEAD) & ((p - H)[:, 1] < 0))  # on the head only ears and nose let light through
        return np.stack([sdf.thin(sculpt, p, n) * skin * np.where(shines & (kind == "skin") & (q[:, 0] < 0.05), 0.55, 1) * shines, rough, np.where(skin, 0.4 + 0.6 * veins, 0)], 1)

    with tempfile.TemporaryDirectory() as tmp:
        sdf.bake(body, (-0.95, -0.02, -0.45), (0.95, 2.15, 0.45), TRIANGLES, TEXTURE * 2, f"{tmp}/g.glb", step=0.0085, focus=focus, surface=surface, clear=SKIN)
        Image.open(f"{tmp}/g.glb.png").resize((TEXTURE // 2,) * 2, Image.LANCZOS).save(MODELS / f"{name}_surface.png", optimize=True)
        mesh = next(iter(trimesh.load(f"{tmp}/g.glb").geometry.values()))
    v, n = np.array(mesh.vertices, float), np.array(mesh.vertex_normals, float)
    group = np.array([g["name"] for g in body.g])[body.all(v.astype(np.float32)).argmin(0)]
    faces = np.array(mesh.faces)
    W = skin_weights(hero, v, faces, group)
    mouth = np.clip((v[:, :2] - (H[:2] - [0, 0.083 * heroes.HEAD])) / MOUTH, -1.5, 1.5)
    mouth[(v[:, 2] < H[2]) | ~np.isin(group, ("skin", "beard"))] = 1.5
    names, rest = list(hero.B), []
    for k in names:
        m = np.eye(4)
        m[:3, 3] = at[k]
        rest.append(m)
    uv = np.array(mesh.visual.uv)
    uv[:, 1] = 1 - uv[:, 1]
    look = mesh.visual.material
    glb.write(MODELS / f"{name}.glb", v, n, uv, faces, W, names, [names.index(hero.B[k][0]) if hero.B[k][0] else -1 for k in names], rest,
              *(picture.convert("RGB").resize((TEXTURE,) * 2, Image.LANCZOS) for picture in (look.baseColorTexture, look.normalTexture)), uv2=mouth)
    glb.add_tangents(MODELS / f"{name}.glb")
    print(name, len(faces), "triangles", len(names), "bones", flush=True)


if __name__ == "__main__":
    for name in sys.argv[1:] or [*[h for h in heroes.HEROES if not (MODELS / f"{h}_fit.tres").exists()], "gun"]  # the others are made by tools/characters:
        if name == "gun":
            gun = sdf.Sculpt()
            gun.g = [g for g in chars.chad("gun").g if g["name"].startswith(("gun", "tank"))]
            solid(gun, 1800, 512, MODELS / "nail_gun.glb", GUN_AT)
        else:
            make(name)
