"""Sculpts the bosses of Mission 2 and gives each a skeleton: python3 tools/sculpt/make_boss.py [protester tenure]
Needs the same packages as make_hero.py. Bones have Godot's humanoid names, so FullBodyIK can move them."""
import pathlib, sys, tempfile
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import numpy as np, trimesh
from PIL import Image
import sdf, glb, chars
from sdf import *

MODELS = HERE.parents[1] / "assets/models"
HEAD_PARTS = ("eyes", "teeth", "hair", "board", "tassel", "glasses", "brows", "tuft")
LIT = {"eyes": 1.0, "hair": 1.0, "glasses": 0.6}  # how much a part shines; hair is also painted in the game


def skeleton(at):
    """at: Hips, Spine, Chest, UpperChest, Neck, Head, then arm and leg joints of the left side."""
    order = [("Root", None), ("Hips", "Root"), ("Spine", "Hips"), ("Chest", "Spine"), ("UpperChest", "Chest"), ("Neck", "UpperChest"), ("Head", "Neck")]
    places = {"Root": (0, 0, 0)} | {k: v for k, v in at.items() if k[0].isupper()}
    for side, m in (("Left", 1), ("Right", -1)):
        for bone, up in (("UpperArm", "UpperChest"), ("LowerArm", "UpperArm"), ("Hand", "LowerArm"), ("UpperLeg", "Hips"), ("LowerLeg", "UpperLeg"), ("Foot", "LowerLeg"), ("Toes", "Foot")):
            x, y, z = at[bone[0].lower() + bone[1:]]
            places[side + bone] = (x * m, y, z)
            order.append((side + bone, up if up in ("UpperChest", "Hips") else side + up))
    return order, {k: np.array(v, float) for k, v in places.items()}


def weights(v, faces, group, order, at, robe):
    """Each point follows the bones it is closest to, then edges even the weights out over the surface."""
    names = [n for n, _ in order]
    tips = {"Head": at["Head"] + [0, .3, .05]} | {s + "Hand": at[s + "Hand"] * 2 - at[s + "LowerArm"] for s in ("Left", "Right")} | {s + "Toes": at[s + "Toes"] + [0, 0, .12] for s in ("Left", "Right")}
    child = {"Hips": "Spine", "Spine": "Chest", "Chest": "UpperChest", "UpperChest": "Neck", "Neck": "Head"}
    for s in ("Left", "Right"):
        child |= {s + "UpperArm": s + "LowerArm", s + "LowerArm": s + "Hand", s + "UpperLeg": s + "LowerLeg", s + "LowerLeg": s + "Foot", s + "Foot": s + "Toes"}
    away = np.full((len(v), len(names)), 9.0)
    for k, n in enumerate(names):
        if n == "Root":
            continue
        a, b = at[n], tips.get(n, at.get(child.get(n)))
        d = b - a
        u = np.clip((v - a) @ d / (d @ d), 0, 1)
        away[:, k] = np.linalg.norm(v - a - u[:, None] * d, axis=1)
    for s, m in (("Left", 1), ("Right", -1)):  # a leg never pulls on the other one
        for bone in ("UpperLeg", "LowerLeg", "Foot", "Toes", "UpperArm", "LowerArm", "Hand"):
            away[v[:, 0] * m < -0.02, names.index(s + bone)] = 9.0
    W = np.exp(-((away - away.min(1, keepdims=True)) / 0.045))
    on_head = np.isin(group, HEAD_PARTS)
    W[on_head] = 0
    W[on_head, names.index("Head")] = 1
    if robe:  # the skirt of a gown hangs from the hips and only leans with the legs
        skirt = (group == "gown") & (v[:, 1] < at["Hips"][1])
        W[skirt] *= 0.25
        W[skirt, names.index("Hips")] += 1
    W /= W.sum(1, keepdims=True)
    _, same = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    same = same.ravel()
    edges = np.unique(np.sort(np.concatenate([same[faces[:, [a, b]]] for a, b in ((0, 1), (1, 2), (2, 0))]), 1), axis=0)
    total = np.zeros((same.max() + 1, len(names)))
    total[same] = W
    degree = np.bincount(edges.ravel(), minlength=len(total))[:, None]
    for _ in range(4):
        around = np.zeros_like(total)
        np.add.at(around, edges[:, 0], total[edges[:, 1]])
        np.add.at(around, edges[:, 1], total[edges[:, 0]])
        total = 0.5 * total + 0.5 * around / np.maximum(degree, 1)
    return total[same]


def protester():
    """A slab of muscle with neon hair. The arms hang out, so that they can hold a sign, a megaphone or a barricade."""
    S = Sculpt()
    skin = '86a06f'
    S.add('pants', [ell((0, 1.02, 0), (.42, .27, .3))] + [f for m in (1, -1) for f in (cone((.24 * m, 1.0, 0), (.37 * m, .56, .05), .25, .19), cone((.37 * m, .56, .05), (.42 * m, .16, -.02), .2, .15))], '4b5a7a', k=.1, disp=chars.folds(.016, 8, 1), pat=chars.denim)
    S.add('boots', [f for m in (1, -1) for f in (cone((.42 * m, .15, -.07), (.44 * m, .11, .28), .14, .115), box((.43 * m, .035, .08), (.28, .07, .56), rd=.03), cone((.42 * m, .34, -.02), (.42 * m, .15, -.02), .155, .14))], '33292a', k=.05, rough=.45)
    S.add('chest', [ell((0, 1.85, .02), (.62, .46, .42)), ell((.24, 1.95, .26), (.3, .22, .2)), ell((-.24, 1.95, .26), (.3, .22, .2)), ell((0, 1.42, .06), (.42, .32, .33)), ell((0, 2.2, -.12), (.5, .25, .3))], skin, k=.1, pat=chars.skinpat, disp=lambda p: -.012 * noise(p, 9, 2), rough=.55)
    arms = []
    for m in (1, -1):
        a, b, c = V(.68 * m, 2.1, .02), V(1.08 * m, 1.62, .0), V(1.42 * m, 1.2, .1)
        arms += [ell(a, (.33, .31, .31)), cone(a, b, .25, .2), ell((a + b) / 2 + V(0, .02, .09), (.2, .25, .2)), ell(b + (c - b) * .35, (.24, .24, .24)), cone(b, c, .21, .15)] + chars.point_hand(c, c - b, (0, 0, 1), 2.9, True, m < 0)
    S.add('arms', arms, skin, k=.07, pat=chars.skinpat, disp=lambda p: -.012 * noise(p, 9, 4), rough=.55)
    S.add('cuffs', [f for m in (1, -1) for f in (cone((1.3 * m, 1.35, .07), (1.38 * m, 1.25, .09), .2, .19),)], 'd0c8b4', k=.02, disp=chars.folds(.01, 20, 3))
    S.add('vest', [ell((0, 1.84, 0), (.665, .49, .455)), ell((0, 1.42, .02), (.48, .34, .39)), ell((0, 2.2, -.12), (.54, .28, .34))], '6a4a86', k=.1,
          cut=[box((0, 1.7, .45), (.5, 1.5, .6), rd=.1), ell((.74, 2.0, .05), (.22, .33, .3)), ell((-.74, 2.0, .05), (.22, .33, .3)), ell((0, 2.52, .2), (.24, .3, .3))], kc=.03, disp=chars.folds(.014, 8, 7), pat=chars.denim)
    S.add('patch', [box((.43, 1.85, .32), (.2, .2, .06), (0, 42, 0), .02), cyl((-.42, 2.0, .28), (-.46, 2.02, .42), .08, .02), cyl((-.38, 1.72, .32), (-.42, 1.72, .46), .06, .02), box((0, 1.95, -.44), (.5, .5, .08), (8, 0, 0), .03)], 'f0e6c8', k=0)
    S.add('patch2', [box((.38, 1.58, .32), (.16, .16, .05), (0, 40, 8), .02), box((0, 1.95, -.48), (.34, .1, .06), (8, 0, 38), .02)], 'c46f9a', k=0)
    S.add('belt', [tor((0, 1.19, .02), .41, .05, (0, 0, 0), (1, .8))], '2b2424', k=0, rough=.4)
    S.add('buckle', [box((0, 1.19, .37), (.18, .13, .05), rd=.02)], 'c4c9ce', k=0, rough=.2)
    x, y, z = H = (0, 2.42, .33)
    chars.face(S, H, skin, glow=1.8, sc=1.55)
    spikes = []
    for i in range(8):
        for j in (-1, 0, 1):
            t = i / 7
            a, d = V(x + j * .055, y + .13 + .1 * np.sin(t * 3.0), z + .16 - t * .42), V(j * .34, .95 - .25 * abs(j), .55 - 1.35 * t)
            spikes.append(cone(a, a + d / np.linalg.norm(d) * (.42 + .1 * np.sin(i * 2.3 + j)), .062, .012))
    S.add('hair', spikes, 'f2f2f2', k=.02, rough=.5)
    return S, {"Hips": (0, 1.05, 0), "Spine": (0, 1.25, 0), "Chest": (0, 1.5, 0), "UpperChest": (0, 1.85, 0), "Neck": (0, 2.2, .12), "Head": (0, 2.34, .24),
               "upperArm": (.68, 2.1, .02), "lowerArm": (1.08, 1.62, 0), "hand": (1.42, 1.2, .1), "upperLeg": (.24, 1.0, 0), "lowerLeg": (.37, .56, .05), "foot": (.42, .15, -.02), "toes": (.43, .05, .2)}, ((-1.95, -.02, -.8), (1.95, 3.3, 1.0)), 9000, .024


def tenure():
    """A thin old professor in a gown that has not been washed since he got his post. A flat hat reads well from above."""
    S, H, A = chars.human(sk='9fae86', top='e8dfc6', pants='4a4450', shoes='3a2a24', arms='rest', jacket='8a6b45', zombie=False, wide=.86, bulk=.92)
    tweed = chars.plaid('7a5c3a', 'b59a68', .05)
    for g in S.g:
        if g['name'] == 'jacket':
            g['pat'] = tweed
    gown = [cone((0, 1.44, -.03), (0, .9, -.05), .2, .27), cone((0, .9, -.05), (0, .2, -.07), .27, .4)]
    for m in (1, -1):
        a, b, c = V(.285 * m, 1.5, 0), V(.5 * m, 1.25, -.01), V(.72 * m, .98, .05)
        gown += [cone((.12 * m, 1.5, 0), a, .1, .125), cone(a, b, .125, .125), cone(b, b + (c - b) * .8, .12, .19)]
    S.add('gown', gown, '43306b', k=.05, cut=[box((0, .8, .3), (.24, 1.9, .66), rd=.05)] + [cone(V(.5 * m, 1.25, -.01) + V(.16 * m, -.2, .04), V(.8 * m, .88, .07), .06, .16) for m in (1, -1)] + [box((0, -.06, 0), (2, .58, 2))],
          kc=.02, disp=lambda p: -.018 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 11 + 2 * noise(p, 5, 3)) * np.clip((1.2 - p[:, 1]) / .6, 0, 1) - .006 * noise(p, 18, 5), rough=.9)
    S.add('trim', [cone((m * .13, 1.5, .13), (m * .135, .32, .29), .028, .035) for m in (1, -1)], 'd9ceb0', k=.01)
    S.add('tie', [ell((.045, 1.475, .125), (.05, .032, .025), (0, 0, 15)), ell((-.045, 1.475, .125), (.05, .032, .025), (0, 0, -15)), ell((0, 1.475, .135), (.018, .02, .02))], 'b04a78', k=0)
    x, y, z = H
    S.add('tuft', [ell((x + m * .125, y + .015 + i * .03, z - .03 - i * .035), (.05, .04, .05)) for m in (1, -1) for i in range(3)] + [ell((x, y - .135, z + .11), (.045, .07, .035)), ell((x + .03, y - .06, z + .135), (.04, .016, .02), (0, 0, -18)), ell((x - .03, y - .06, z + .135), (.04, .016, .02), (0, 0, 18))], 'e9e6dc', k=.025, disp=lambda p: -.01 * np.sin(p[:, 1] * 150 + 9 * noise(p, 12, 4)))
    S.add('board', [ell((x, y + .1, z - .02), (.132, .09, .135)), box((x, y + .185, z - .02), (.44, .022, .44), (0, 45, 0), .006)], '2c2438', k=.01, rough=.85)
    S.add('tassel', [cone((x, y + .2, z - .02), (x + .2, y + .2, z + .12), .008, .008), cone((x + .2, y + .2, z + .12), (x + .215, y + .04, z + .13), .012, .024)], 'd9ceb0', k=.01)
    S.add('brows', [tor((x + m * .05, y, z + .128), .042, .008, (90, 0, 0)) for m in (1, -1)] + [cone((x - .012, y + .004, z + .132), (x + .012, y + .004, z + .132), .006, .006)], '2b2430', k=0, rough=.3)
    S.add('glasses', [ell((x + m * .05, y, z + .124), (.037, .037, .008)) for m in (1, -1)], 'c9a2ff', k=0, rough=.1)
    return S, {"Hips": (0, .97, 0), "Spine": (0, 1.08, 0), "Chest": (0, 1.2, 0), "UpperChest": (0, 1.36, 0), "Neck": (0, 1.53, .01), "Head": (0, 1.6, .03),
               "upperArm": (.285, 1.5, 0), "lowerArm": (.5, 1.25, -.01), "hand": (.72, .98, .05), "upperLeg": (.11, .97, 0), "lowerLeg": (.16, .53, .03), "foot": (.19, .1, -.05), "toes": (.19, .03, .1)}, ((-1.0, -.02, -.6), (1.0, 2.1, .6)), 7000, .0105


def make(name):
    S, places, (low, high), triangles, step = {"protester": protester, "tenure": tenure}[name]()
    order, at = skeleton(places)
    with tempfile.TemporaryDirectory() as tmp:
        sdf.bake(S, low, high, triangles, 1024, f"{tmp}/g.glb", step=step)
        mesh = next(iter(trimesh.load(f"{tmp}/g.glb").geometry.values()))
    v, n, faces = np.array(mesh.vertices, float), np.array(mesh.vertex_normals, float), np.array(mesh.faces)
    group = np.array([g["name"] for g in S.g])[S.all(v.astype(np.float32)).argmin(0)]
    W = weights(v, faces, group, order, at, name == "tenure")
    names, rest = [n_ for n_, _ in order], []
    for k in names:
        m = np.eye(4)
        m[:3, 3] = at[k]
        rest.append(m)
    uv = np.array(mesh.visual.uv)
    uv[:, 1] = 1 - uv[:, 1]
    marks = np.stack([np.array([LIT.get(g, 0.0) for g in group]), (group == "hair") * 1.0], 1)  # UV2: shines, takes the hair colour
    look = mesh.visual.material
    size = 512 if name == "tenure" else 768
    glb.write(MODELS / f"{name}.glb", v, n, uv, faces, W, names, [names.index(up) if up else -1 for _, up in order], rest,
              *(p.convert("RGB").resize((size,) * 2, Image.LANCZOS) for p in (look.baseColorTexture, look.normalTexture)), uv2=marks)
    print(name, len(faces), "triangles,", len(names), "bones", flush=True)


if __name__ == "__main__":
    for name in sys.argv[1:] or ["protester", "tenure"]:
        make(name)
