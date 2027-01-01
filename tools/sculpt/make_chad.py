"""Sculpts Chad and gives him a full skeleton: python3 tools/sculpt/make_chad.py
Needs: pip install numpy scipy scikit-image xatlas fast-simplification trimesh pillow"""
import pathlib, sys, tempfile
import numpy as np, trimesh
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import chars, glb, sdf

TRIANGLES, TEXTURE = 5600, 1024
GUN_TRIANGLES, GUN_TEXTURE = 700, 256
MODELS = HERE.parents[1] / "assets/models"
B = {  # name: (parent, place). +x is his left. He rests with his arms out.
    "Root": (None, (0, 0, 0)), "Hips": ("Root", (0, 0.97, 0)), "Spine": ("Hips", (0, 1.08, 0)), "Chest": ("Spine", (0, 1.22, 0)), "UpperChest": ("Chest", (0, 1.36, 0)),
    "Neck": ("UpperChest", (0, 1.55, -0.03)), "Head": ("Neck", (0, 1.63, 0)), "Weapon": ("UpperChest", (0.08, 1.25, 0.34)),
    "LeftShoulder": ("UpperChest", (0.08, 1.48, 0)), "LeftUpperArm": ("LeftShoulder", (0.285, 1.50, 0)), "LeftLowerArm": ("LeftUpperArm", (0.50, 1.25, -0.01)), "LeftHand": ("LeftLowerArm", (0.72, 0.98, 0.05)),
    "RightShoulder": ("UpperChest", (-0.08, 1.48, 0)), "RightUpperArm": ("RightShoulder", (-0.285, 1.50, 0)), "RightLowerArm": ("RightUpperArm", (-0.50, 1.25, -0.01)), "RightHand": ("RightLowerArm", (-0.72, 0.98, 0.05)),
    "LeftUpperLeg": ("Hips", (0.11, 0.95, 0)), "LeftLowerLeg": ("LeftUpperLeg", (0.17, 0.53, 0.07)), "LeftFoot": ("LeftLowerLeg", (0.19, 0.10, 0.0)), "LeftToes": ("LeftFoot", (0.195, 0.04, 0.13)),
    "RightUpperLeg": ("Hips", (-0.11, 0.95, 0)), "RightLowerLeg": ("RightUpperLeg", (-0.15, 0.53, 0.0)), "RightFoot": ("RightLowerLeg", (-0.19, 0.10, -0.14)), "RightToes": ("RightFoot", (-0.2, 0.04, -0.01))}
names = list(B)
at = {k: np.array(p, float) for k, (_, p) in B.items()}


def bake(figure, groups, triangles, texture):
    """The gun is a solid of its own, so the hands can let go of it."""
    make, bounds, _, _, grid = chars.C[figure]
    sculpt = make()
    sculpt.g = [g for g in sculpt.g if (g["name"] in ("gun", "tank")) == groups]
    with tempfile.TemporaryDirectory() as tmp:
        sdf.bake(sculpt, *bounds, triangles, texture, f"{tmp}/g.glb", step=grid)
        return sculpt, next(iter(trimesh.load(f"{tmp}/g.glb").geometry.values()))


_, gun = bake("chad", True, GUN_TRIANGLES, GUN_TEXTURE)
gun.apply_translation(-at["Weapon"])
gun.export(MODELS / "nail_gun.glb")
sculpt, mesh = bake("chad_rest", False, TRIANGLES, TEXTURE)
v, n = np.array(mesh.vertices, float), np.array(mesh.vertex_normals, float)
group = np.array([g["name"] for g in sculpt.g])[sculpt.all(v.astype(np.float32)).argmin(0)]
W = np.zeros((len(v), len(names)))


def ramp(x, low, high):
    return np.clip((x - low) / (high - low), 0, 1)


def give(rows, name, amount=1.0):
    W[rows, names.index(name)] += amount


def chain(rows, stops, t):
    """Spreads rows along joints, blending between neighbours. t counts joints."""
    for k, name in enumerate(stops):
        give(rows, name, np.clip(1 - np.abs(t - k), 0, 1))


def along(p, a, b):
    d = b - a
    u = np.clip((p - a) @ d / (d @ d), 0, 1)
    return u, np.linalg.norm(p - a - u[:, None] * d, axis=1)


x, y, z = v.T
for i in np.unique(group):
    rows = np.where(group == i)[0]
    p = v[rows]
    if i in ("skin", "lips", "eyes", "pupils", "beard", "brows", "sides", "hair"):
        chain(rows, ["UpperChest", "Neck", "Head"], 2 * ramp(p[:, 1], 1.47, 1.62))
    elif i in ("belt", "hardhat", "brim", "hammer", "hammerhead"):
        give(rows, "Hips")
    elif i in ("top", "vest"):
        chain(rows, ["Hips", "Spine", "Chest", "UpperChest"], 3 * ramp(p[:, 1], 0.98, 1.38))
        for s, side in (("Left", 1), ("Right", -1)):
            near = ramp(p[:, 0] * side, 0.16, 0.3) * ramp(p[:, 1], 1.3, 1.42) * 0.45
            W[rows] *= (1 - near)[:, None]
            give(rows, s + "UpperArm", near)
    elif i == "hands":
        best = []
        for s in ("Left", "Right"):
            a, b, c = at[s + "UpperArm"], at[s + "LowerArm"], at[s + "Hand"]
            tip = c + (c - b) / np.linalg.norm(c - b) * 0.2
            (u1, d1), (u2, d2), (u3, d3) = along(p, a, b), along(p, b, c), along(p, c, tip)
            t = np.where((d1 < d2) & (d1 < d3), u1, np.where(d2 < d3, 1 + u2, 2 + u3))
            best.append((np.minimum(np.minimum(d1, d2), d3) + 0.5 * (p[:, 0] * (1 if s == "Left" else -1) < -0.12), t))
        left = best[0][0] < best[1][0]
        for s, mine, t in (("Left", left, best[0][1]), ("Right", ~left, best[1][1])):
            t = t[mine]
            # Bend only close to the elbow and the wrist.
            soft = np.where(t < 1.5, ramp(t, 0.82, 1.18), 1 + ramp(t, 1.88, 2.06))
            chain(rows[mine], [s + "UpperArm", s + "LowerArm", s + "Hand"], soft)
    else:  # trousers and boots
        for s, side in (("Left", 1), ("Right", -1)):
            mine = p[:, 0] * side >= 0
            q = p[mine]
            hip = ramp(q[:, 1], 0.8, 0.98)
            inner = ramp(np.abs(q[:, 0]), 0.0, 0.05) * 0.5 + 0.5
            leg = (1 - hip) * inner
            give(rows[mine], "Hips", hip + (1 - hip) * (1 - inner))
            low = 1 - ramp(q[:, 1], 0.46, 0.6)
            foot = 1 - ramp(q[:, 1], 0.08, 0.17)
            toes = foot * ramp(q[:, 2] - at[s + "Toes"][2], -0.02, 0.03)
            give(rows[mine], s + "UpperLeg", leg * (1 - low))
            give(rows[mine], s + "LowerLeg", leg * low * (1 - foot))
            give(rows[mine], s + "Foot", leg * (foot - toes))
            give(rows[mine], s + "Toes", leg * toes)
W /= W.sum(1, keepdims=True)
rest = []
for k in names:
    m = np.eye(4)
    m[:3, 3] = at[k]
    rest.append(m)
look = mesh.visual.material
uv = np.array(mesh.visual.uv)
uv[:, 1] = 1 - uv[:, 1]
glb.write(MODELS / "chad.glb", v, n, uv, np.array(mesh.faces), W, names, [names.index(B[k][0]) if B[k][0] else -1 for k in names], rest,
          look.baseColorTexture.convert("RGB"), look.normalTexture.convert("RGB"))
print("nail_gun.glb", len(gun.faces), "triangles, chad.glb", len(mesh.faces), "triangles", len(names), "bones")
