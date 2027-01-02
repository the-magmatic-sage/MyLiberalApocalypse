"""Turns the "Zombie" base model by pxltiger (CC BY 4.0) into our Free Thinker crowd.

python3 tools/sculpt/make_crowd.py <zombie.glb>
Bigger heads, hands and feet; new shirts, trousers, shoes, hair, hats and signs; new colours and
texture; far fewer triangles. The original walk, run, attack and idle are baked into a picture
that the swarm shader reads, so no skeleton runs in the game.
Then run: godot --headless --path . -s tools/sculpt/pack_crowd.gd
Needs: pip install numpy scipy scikit-image xatlas fast-simplification trimesh pillow"""
import json, pathlib, sys
import fast_simplification, trimesh, xatlas
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage
from scipy.spatial import cKDTree, ConvexHull
from skimage.measure import marching_cubes
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import rig, sdf
from detail import near as about, ridge
from sdf import V, box, cone, ell, fbm, noise, tor

OUT = HERE.parents[1] / "assets/models"
TMP = HERE.parents[1] / "builds/crowd"
TEXTURE = 1024
SKIN, SHIRT, TROUSERS, SHOES, HAIR, BEANIE, BUN, HAT, SIGN, STICK, EYES, LONG = range(12)
# name, clip length used (fraction), frames
CLIPS = [("Idle", 1.0, 12), ("Walk_InPlace", 1.0, 24), ("Run_InPlace", 0.5, 20), ("Attack", 1.0, 20)]
rng = np.random.default_rng(7)


def weld(v, f):
    """Joins seam vertices so a part can be smoothed and simplified as one sheet."""
    _, first, back = np.unique(v.round(4), axis=0, return_index=True, return_inverse=True)
    f = back.reshape(-1)[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]
    used, f = np.unique(f, return_inverse=True)
    return v[first][used], f.reshape(-1, 3)


def normals(v, f):
    n = np.zeros_like(v)
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], c)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)


def smooth(v, f, rounds, amount=0.5):
    e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0)
    counts = np.bincount(e.ravel(), minlength=len(v))[:, None]
    for _ in range(rounds):
        s = np.zeros_like(v)
        np.add.at(s, e[:, 0], v[e[:, 1]])
        np.add.at(s, e[:, 1], v[e[:, 0]])
        v = v * (1 - amount) + s / np.maximum(counts, 1) * amount
    return v


def simplify(v, f, target):
    if len(f) <= target:
        return v, f
    v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=target, agg=9)
    return v.astype(float), f.astype(int)


def solid(prims, k, lo, hi, step=0.011, cut=(), disp=None):
    """A mesh from rounded shapes, for hair and hats."""
    s = sdf.Sculpt()
    s.add("a", prims, "ffffff", k=k, cut=cut, kc=0.01, disp=disp)
    ax = [np.arange(lo[i], hi[i], step, dtype=np.float32) for i in range(3)]
    grid = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3)
    v, f, _, _ = marching_cubes(s.d(grid).reshape([len(a) for a in ax]), 0, spacing=(step,) * 3)
    return v.astype(float) + np.array(lo), f[:, ::-1]


def outward(v, f):
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    return f[:, ::-1] if (c * (v[f].mean(1) - v.mean(0))).sum() < 0 else f


# ---- the base model at rest, reshaped
base = rig.Rig(sys.argv[1])
rest = base.pose()
skin_rest = base.skin(rest)
body = rig.apply(rig.blend(base.w, skin_rest), base.v)
at = {n: p[:3, 3] for n, p in zip(base.names, rest)}


def joints(*keys):
    return [i for i, n in enumerate(base.names) if any(k in n for k in keys)]


def joint(key):
    return joints(key)[0]


def grow(group, pivot, scale):
    amount = base.w[:, group].sum(1, keepdims=True)
    return amount * (body - pivot) * (np.array(scale) - 1)


change = grow(joints("Head", "Eye"), V(0, 1.77, -0.03), (1.26, 1.14, 1.2))
for s in "LR":
    palm = next(p for n, p in at.items() if f"{s}ArmPalm" in n)
    change += grow(joints(f"{s}ArmPalm", f"{s}ArmDigit"), palm, (1.4, 1.4, 1.4))
for side in (1, -1):
    sides = body[:, 0] * side > 0
    change += grow(joints("ArmUpperarm", "ArmForearm"), V(0.2 * side, 1.6, -0.1), (1.0, 1.25, 1.25)) * sides[:, None] * 0.6
change += grow(joints("Spine2", "Collarbone"), V(0, 1.4, -0.03), (1.14, 1.0, 1.16))
body = body + change
part_of = base.face_part
albedo = np.asarray(base.image(base.j["textures"][0]["source"]), float) / 255
relief = np.asarray(base.image(3 if len(base.j["images"]) > 3 else 1), float) / 255 * 2 - 1


def texel(img, uv):
    h, w = img.shape[:2]
    return img[(uv[:, 1] % 1 * (h - 1)).astype(int), (uv[:, 0] % 1 * (w - 1)).astype(int)]


def scatter(faces, count=90000):
    """Points all over the original surface, with their texture place and weights."""
    a, b, c = body[faces[:, 0]], body[faces[:, 1]], body[faces[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    pick = rng.choice(len(faces), count, p=area / area.sum())
    r = rng.random((count, 2))
    r[r.sum(1) > 1] = 1 - r[r.sum(1) > 1]
    w = np.column_stack([1 - r.sum(1), r])
    ix = faces[pick]
    return [np.einsum("nk,nkd->nd", w, x[ix]) for x in (body, base.uv.astype(float), base.w)]


def faces_of(*keys):
    return base.f[[any(k in p for k in keys) for p in part_of]]


all_points = scatter(base.f)
all_tree = cKDTree(all_points[0])


def weights_at(v):
    d, i = all_tree.query(v, k=6)
    w = 1 / (d + 0.004)
    out = np.einsum("nk,nkj->nj", w / w.sum(1, keepdims=True), all_points[2][i])
    return out / out.sum(1, keepdims=True)


def only(name):
    def of(v):
        w = np.zeros((len(v), len(base.joints)))
        w[:, joint(name)] = 1
        return w
    return of


clean = False  # the second time round, everything is painted without rot or dirt, for the citizens
parts = []  # id, vertices, faces, weights, colour function


def add(kind, v, f, colour, weights=weights_at):
    parts.append((kind, v, f, weights(v), colour))


# ---- skin: the original texture, lifted from near-black to a pale green
def skin_colour(faces):
    points, uv, _ = scatter(faces)
    tree = cKDTree(points)

    def of(p):
        uv_here = uv[tree.query(p)[1]]
        c = texel(albedo, uv_here)
        light = c @ V(0.35, 0.45, 0.2)
        red = np.clip((c[:, 0] - c[:, 1] * 1.25) * 5, 0, 1)[:, None]
        cavity = np.clip(texel(relief, uv_here)[:, 2], 0, 1) ** 2
        tone = np.clip(0.44 + light * 2.3, 0, 1.25) * (0.34 + 0.66 * cavity)
        green = tone[:, None] * np.array([0.66, 0.72, 0.52])
        # Sunken eyes and cheeks, so that a face still reads as a skull from the game's distance.
        socket = np.exp(-(((np.abs(p[:, 0]) - 0.047) / 0.030) ** 2 + ((p[:, 1] - 1.892) / 0.024) ** 2)) * (p[:, 2] > 0.02)
        cheek = np.exp(-(((np.abs(p[:, 0]) - 0.075) / 0.024) ** 2 + ((p[:, 1] - 1.825) / 0.030) ** 2)) * (p[:, 2] > 0.0)
        green = green * (1 - (0.55 * socket + 0.42 * cheek)[:, None] * np.array([0.75, 1.0, 0.85]))
        # The original has a dark upper lip that reads as a moustache from above.
        lip = np.clip(1 - np.hypot(p[:, 0] / 0.06, (p[:, 1] - 1.815) / 0.024), 0, 1) * (p[:, 2] > 0.03)
        if clean:
            calm = np.clip(0.62 + light * 0.9, 0, 1.0) * (0.72 + 0.28 * cavity)
            return np.array([0.98, 0.95, 0.92]) * (calm * (1 - lip) + 0.85 * lip)[:, None]
        lip = np.clip(lip * 3, 0, 1)[:, None]
        green = green * (1 - lip) + np.array([0.56, 0.61, 0.46]) * lip
        return green * (1 - red) + np.array([0.42, 0.13, 0.13]) * red * (0.5 + light[:, None] * 3)
    return of


head = faces_of("Z_Head")
neck = faces_of("Z_BodyTop")
neck = neck[(body[neck].mean(1)[:, 1] > 1.58) & (np.abs(body[neck].mean(1)[:, 0]) < 0.14)]
v, f = weld(body, head)
add(SKIN, *simplify(v, f, 430), skin_colour(head))
v, f = weld(body, neck)
add(SKIN, *simplify(v, f, 50), skin_colour(neck))
for s in "LR":
    arm = faces_of(f"Z_{s}_Forearm")
    v, f = weld(body, arm)
    add(SKIN, *simplify(v, f, 56), skin_colour(arm))
    hand = faces_of(f"Z_{s}_ArmPalm")
    v, f = weld(body, hand)
    add(SKIN, *simplify(v, f, 92), skin_colour(hand))


# ---- clothes: loose shells over the body, in grey so the shader can dye them
def lit(p, height):
    """Paints light from above on a surface that stands out by height(p) metres, and shade into its creases."""
    p = p.astype(np.float32)
    here, over = height(p), height(p + V(0, 0.004, 0))
    return 1 + np.clip((here - over) / 0.004 * 0.42, -0.34, 0.24) + np.clip(here * 18, -0.30, 0.10)


def cloth(p, strength, seed, height=None):
    """Plain cloth, a little worn. strength: how much the small wrinkles show."""
    q = p.astype(np.float32)
    dirt = np.clip(fbm(q, 6, seed + 3) - 0.52, 0, 1) * (0 if clean else 1.1)
    small = ridge(q[:, 1] * 46 + 5 * noise(q, 6, seed) + q[:, 0] * 14)
    tone = 0.84 + strength * small - dirt * 0.5 + 0.06 * (noise(q, 70, seed) - 0.5)
    return tone * (lit(q, height) if height else 1)


def shirt_height(p):
    """Creases fan out of the armpits and gather at the hips. A placket, two pockets and a hem are sewn on."""
    w = noise(p, 8, 3) * 2.2
    x, y = np.abs(p[:, 0]), p[:, 1]
    d = 0.010 * about(np.hypot(x - 0.20, y - 1.46), 0.13, 0.07) * ridge(np.arctan2(y - 1.46, 0.20 - x) * 5 + w * 0.6)
    d += 0.005 * about(y, 1.02, 0.07) * ridge(np.pi * y / 0.045 + 1.4 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2) + w)
    d += 0.006 * about(y, 1.20, 0.08) * ridge(np.pi * y / 0.075 + 8 * x + w)
    d += 0.010 * about(x, 0.34, 0.07) * ridge(np.pi * x / 0.040 + 2 * p[:, 2] + w)
    front = p[:, 2] > 0
    d -= 0.008 * about(x, 0.020, 0.0035) * front
    pocket = np.maximum(np.abs(x - 0.095) - 0.042, np.abs(y - 1.36) - 0.048)
    d -= 0.008 * about(pocket, 0, 0.0035) * front
    return d - 0.008 * about(y, 0.975, 0.004)


def trouser_height(p):
    """Creases from the crotch, behind the knee and piled up over the shoe, with side seams."""
    w = noise(p, 9, 5) * 2.4
    x, y = np.abs(p[:, 0]), p[:, 1]
    d = 0.007 * about(y, 0.20, 0.08) * ridge(np.pi * y / 0.040 + np.sin(p[:, 2] * 30) + w)
    d += 0.006 * about(y, 0.53, 0.08) * ridge(np.pi * y / 0.042 + 14 * p[:, 2] + w)
    d += 0.009 * about(np.hypot(x, y - 0.92), 0.13, 0.07) * ridge(np.arctan2(y - 0.92, x) * 5 + w * 0.5)
    return d + 0.004 * about(y, 0.74, 0.08) * ridge(np.pi * y / 0.085 + 10 * x + w)


def grey(tone):
    return np.repeat(np.clip(tone, 0.12, 1)[:, None], 3, 1)


shirt = faces_of("Z_Body_", "Z_BodyTop", "Upperarm", "Z_Hip")
middle = body[shirt].mean(1)
shirt = shirt[(middle[:, 1] > 0.9) & ~((middle[:, 1] > 1.655) & (np.abs(middle[:, 0]) < 0.1))]
v, f = weld(body, shirt)
v = smooth(v, f, 5)
v = v + normals(v, f) * 0.026
hem = np.clip((1.15 - v[:, 1]) / 0.25, 0, 1)[:, None]
v[:, [0, 2]] *= 1 + 0.14 * hem
v, f = simplify(v, f, 330)


def shirt_colour(p):
    tone = cloth(p, 0.05, 1, shirt_height)
    tone -= 0.45 * np.exp(-((np.abs(p[:, 0]) - 0.0) / 0.006) ** 2) * (p[:, 2] > 0) * (p[:, 1] < 1.6)
    tone -= 0.3 * np.clip((0.97 - p[:, 1]) / 0.03, 0, 1)
    under = np.clip((1.5 - np.abs(p[:, 0]) * 1.2 - p[:, 1]) / 0.2, 0, 1) * np.clip((np.abs(p[:, 0]) - 0.15) / 0.05, 0, 1)
    return grey(tone - 0.3 * under)


add(SHIRT, v, f, shirt_colour)

legs = faces_of("Z_Hip", "LegThigh", "LegCalf")
legs = legs[(body[legs].mean(1)[:, 1] < 1.04) & (body[legs].mean(1)[:, 1] > 0.1)]
v, f = weld(body, legs)
v = smooth(v, f, 2)
v = v + normals(v, f) * (0.014 + 0.02 * np.clip((0.35 - v[:, 1]) / 0.3, 0, 1))[:, None]
add(TROUSERS, *simplify(v, f, 240), lambda p: grey(cloth(p, 0.05, 5, trouser_height) - 0.35 * np.clip((0.3 - p[:, 1]) / 0.3, 0, 1) * fbm(p.astype(np.float32), 9, 2) - 0.25 * np.exp(-((p[:, 0]) / 0.02) ** 2)))
for side in (1, -1):
    foot = np.unique(faces_of("LegCalf"))
    foot = body[foot][(body[foot][:, 1] < 0.13) & (body[foot][:, 0] * side > 0)]
    centre = foot.mean(0) * V(1, 0, 1)
    foot = (foot - centre) * V(1.3, 1.1, 1.22) + centre
    hull = ConvexHull(foot)
    v, f = weld(foot, hull.simplices)
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    flip = (c * (v[f].mean(1) - v.mean(0))).sum(1) < 0
    f[flip] = f[flip][:, ::-1]
    add(SHOES, *simplify(v, f, 44), lambda p: np.where((p[:, 1] < 0.035)[:, None], V(0.93, 0.9, 0.82), V(0.62, 0.6, 0.55)) * grey(cloth(p, 0.03, 8)))

# ---- hair and hats: the shader shows one per zombie
top = body[np.unique(head)]
skull = top[top[:, 1] > 1.9]
cx, hi_y, lo_z, hi_z = 0.0, top[:, 1].max(), skull[:, 2].min(), skull[:, 2].max()
wide = np.abs(skull[:, 0]).max()
mid = V(cx, hi_y - 0.13, (lo_z + hi_z) / 2)
size = V(wide, 0.13, (hi_z - lo_z) / 2)
LO, HI = (-0.3, 1.55, -0.34), (0.3, 2.35, 0.34)
q = lambda x, y, z: tuple(mid + V(x, y, z))
shell = ell(tuple(mid), tuple(size + 0.016))
face_cut = box(q(0, -0.06, 0.16), (0.4, 0.22, 0.2), rd=0.03)
low_cut = box(q(0, -0.16, 0), (0.6, 0.2, 0.6), rd=0.01)
strand = lambda p: -0.006 * np.sin(p[:, 0] * 90 + 7 * noise(p, 9, 2))
add_hair = lambda kind, mesh, target, tone: add(kind, *simplify(*mesh, target), tone, only("HumanHead_"))
fuzz = lambda p: grey(0.72 + 0.24 * np.sin(p[:, 0] * 150 + 9 * noise(p.astype(np.float32), 14, 3)))
tufts = [cone(q(x, 0.1, z), q(x * 1.7 + 0.02, 0.2 + 0.03 * np.sin(x * 60 + z * 40), z * 1.2 - 0.02), 0.04, 0.008) for x in (-0.06, 0, 0.06) for z in (-0.06, 0.01, 0.08)]
add_hair(HAIR, solid([shell] + tufts, 0.02, LO, HI, cut=[face_cut, low_cut], disp=strand), 120, fuzz)
add_hair(BEANIE, solid([ell(q(0, 0.03, -0.01), tuple(size + V(0.026, 0.02, 0.026))), ell(q(0, 0.19, -0.02), (0.045, 0.045, 0.045)),
    tor(q(0, 0.035, -0.01), float(size[0]) + 0.014, 0.026, (-8, 0, 0), (1, float(size[2] / size[0])))], 0.015, LO, HI, cut=[box(q(0, -0.1, 0), (0.6, 0.24, 0.6), (-8, 0, 0), 0.01)]), 110,
    lambda p: grey(0.78 + 0.2 * np.sin(p[:, 1] * 170 + np.sin(np.arctan2(p[:, 0], p[:, 2]) * 22))))
add_hair(BUN, solid([ell(tuple(mid), tuple(size + 0.026)), ell(q(0, 0.16, -0.07), (0.07, 0.062, 0.07)), cone(q(0.1, -0.02, -0.06), q(0.13, -0.24, -0.02), 0.05, 0.02), cone(q(-0.1, -0.02, -0.06), q(-0.13, -0.24, -0.02), 0.05, 0.02),
    cone(q(0, 0, -0.11), q(0, -0.26, -0.13), 0.075, 0.05)], 0.03, LO, HI, cut=[face_cut], disp=strand), 140, fuzz)
add_hair(LONG, solid([ell(tuple(mid), tuple(size + 0.032)), ell(q(0, -0.05, -0.07), (0.125, 0.15, 0.09)), cone(q(0.085, 0.02, -0.02), q(0.125, -0.3, 0.0), 0.05, 0.045), cone(q(-0.085, 0.02, -0.02), q(-0.125, -0.3, 0.0), 0.05, 0.045),
    cone(q(0.0, -0.05, -0.1), q(0.0, -0.36, -0.14), 0.1, 0.07), cone(q(0.04, 0.1, 0.07), q(-0.08, 0.05, 0.1), 0.035, 0.03)], 0.03, LO, HI, cut=[face_cut], disp=strand), 170, fuzz)
add_hair(HAT, solid([ell(q(0, 0.06, -0.01), tuple(size + V(0.03, 0.0, 0.03))), tor(q(0, 0.03, -0.01), float(size[0]) + 0.05, 0.02, (-6, 0, 0), (1, float(size[2] / size[0])))], 0.04, LO, HI,
    cut=[box(q(0, -0.1, 0), (0.7, 0.23, 0.7), (-6, 0, 0), 0.01)]), 110, lambda p: grey(0.9 - 0.45 * np.exp(-((p[:, 1] - mid[1] - 0.06) / 0.012) ** 2) + 0.06 * noise(p.astype(np.float32), 50)))

# ---- one texture for everything above
verts, faces, weights, kinds = [], [], [], []
base_index = 0
for kind, v, f, w, _ in parts:
    verts.append(v), faces.append(f + base_index), weights.append(w), kinds.append(np.full(len(v), kind))
    base_index += len(v)
own = np.concatenate([np.full(len(p[1]), i) for i, p in enumerate(parts)])
v, f, w, kinds = np.concatenate(verts), np.concatenate(faces), np.concatenate(weights), np.concatenate(kinds)
n = np.concatenate([normals(p[1], p[2]) for p in parts])
share = np.ones(len(v))
# Faces get more room in the picture than clothes do.
share[kinds == SKIN] = 1.35
atlas = xatlas.Atlas()
atlas.add_mesh((v * share[:, None]).astype(np.float32), f.astype(np.uint32))
options = xatlas.PackOptions()
options.resolution, options.padding = TEXTURE, 3
atlas.generate(pack_options=options)
back, f, uv = atlas[0]
v, n, w, kinds, own = v[back], n[back], w[back], kinds[back], own[back]
f = f.astype(int)
T = TEXTURE
uvp = uv * (T - 1)
place, owner = np.zeros((T, T, 3)), np.full((T, T), -1)
for t in f:
    a, b, c = uvp[t]
    x0, y0 = np.floor(uvp[t].min(0)).astype(int)
    x1, y1 = np.ceil(uvp[t].max(0)).astype(int)
    X, Y = [g.ravel() for g in np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))]
    area = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(area) < 1e-9:
        continue
    w0 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / area
    w1 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / area
    inside = (w0 > -0.06) & (w1 > -0.06) & (w0 + w1 < 1.06) & (X >= 0) & (X < T) & (Y >= 0) & (Y < T)
    bary = np.stack([w0, w1, 1 - w0 - w1], 1)[inside]
    place[Y[inside], X[inside]] = bary @ v[t]
    owner[Y[inside], X[inside]] = own[t[0]]
near = ndimage.distance_transform_edt(owner < 0, return_distances=False, return_indices=True)


def paint_all():
    paint = np.zeros((T, T, 3))
    for i, part in enumerate(parts):
        m = owner == i
        if m.any():
            paint[m] = part[4](place[m])
    # A dark line where one thing meets another: a sleeve and an arm, a shirt and trousers.
    solid_parts = [i for i, part in enumerate(parts) if part[0] <= SHOES]
    points = {i: cKDTree(np.concatenate([trimesh.sample.sample_surface(trimesh.Trimesh(parts[i][1], parts[i][2], process=False), 6000, seed=1)[0], parts[i][1]])) for i in solid_parts}
    for i in solid_parts:
        m = owner == i
        gap = np.min([points[k].query(place[m])[0] for k in solid_parts if parts[k][0] != parts[i][0]], 0)
        paint[m] *= 1 - 0.55 * np.exp(-(gap / 0.016) ** 2)[:, None] * np.array([0.9, 1.0, 0.85])
    # Contact shadow: darker towards the feet.
    paint[owner >= 0] *= (0.82 + 0.18 * np.clip((place[owner >= 0][:, 1] - 0.05) / 0.5, 0, 1))[:, None]
    return paint[near[0], near[1]]


paint = paint_all()
clean = True
clean_paint = paint_all()
clean = False
OUT.mkdir(parents=True, exist_ok=True)
TMP.mkdir(parents=True, exist_ok=True)
Image.fromarray((np.clip(paint, 0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(OUT / "crowd_colour.png", optimize=True)

# ---- the sign: a board that the shader turns to the camera, on a stick
chest = only("Spine2")
anchor = V(-0.2, 2.5, -0.16)
stick_at = lambda y: [anchor * V(1, 0, 1) + V(x, y, z) for x, z in ((-0.018, -0.01), (0.018, -0.01), (0, 0.02))]
stick = np.array(stick_at(1.35) + stick_at(2.5))
eyes = []
for side in (1, -1):
    near_eye = top[(top[:, 1] > 1.84) & (np.abs(top[:, 0] - side * 0.047) < 0.012) & (np.abs(top[:, 1] - 1.886) < 0.012)]
    front = near_eye[:, 2].max() + 0.004
    eyes += [V(side * 0.047 + dx, 1.886 + dy, front - abs(dx) * 0.4) for dx, dy in ((-0.021, 0), (0, 0.012), (0.021, 0), (0, -0.012))]
extra_v = np.concatenate([np.repeat(anchor[None], 4, 0), stick, eyes])
extra_f = np.array([[0, 2, 1], [1, 2, 3]] + [[4 + i, 4 + (i + 1) % 3, 7 + i] for i in range(3)] + [[4 + (i + 1) % 3, 7 + (i + 1) % 3, 7 + i] for i in range(3)] + [[10 + e, 11 + e, 12 + e][::-1] for e in (0, 4)] + [[10 + e, 12 + e, 13 + e][::-1] for e in (0, 4)])
extra_uv = np.concatenate([[[0, 1], [1, 1], [0, 0], [1, 0]], np.full((14, 2), 0.5)])
f = np.concatenate([f, extra_f + len(v)])
v, uv = np.concatenate([v, extra_v]), np.concatenate([uv, extra_uv])
n = np.concatenate([n, np.repeat(V(0, 0.7, 0.7)[None], 18, 0)])
w = np.concatenate([w, chest(extra_v[:10]), only("HumanHead_")(extra_v[10:])])
kinds = np.concatenate([kinds, np.full(4, SIGN), np.full(6, STICK), np.full(8, EYES)])

slogans = [s for s in (HERE / "slogans.txt").read_text().splitlines() if s.strip()]
assert len(slogans) == 8
boards = Image.new("RGB", (1024, 512), "#efe9d8")
pen = ImageDraw.Draw(boards)
for i, text in enumerate(slogans):
    x, y = i % 4 * 256, i // 4 * 256
    size_now = 90
    while True:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", size_now)
        l, t, r, b = pen.multiline_textbbox((0, 0), text.replace("/", "\n"), font=font, spacing=2, align="center")
        if r - l < 232 and b - t < 226:
            break
        size_now -= 2
    pen.multiline_text((x + 128 - (l + r) / 2, y + 128 - (t + b) / 2), text.replace("/", "\n"), font=font, fill="#1d1a1a", spacing=2, align="center")
    pen.rectangle((x, y, x + 255, y + 255), outline="#8d8570", width=5)
boards.save(OUT / "slogans.png", optimize=True)

# ---- a second body on the same points: women, slimmer, in a long flared top
def welded_normals(at_v):
    _, back = np.unique(np.column_stack([v.round(4), kinds]), axis=0, return_inverse=True)
    back = back.reshape(-1)
    c = np.cross(at_v[f[:, 1]] - at_v[f[:, 0]], at_v[f[:, 2]] - at_v[f[:, 0]])
    total = np.zeros((back.max() + 1, 3))
    for k in range(3):
        np.add.at(total, back[f[:, k]], c)
    out = total[back]
    return out / (np.linalg.norm(out, axis=1, keepdims=True) + 1e-9)


def woman():
    out = v.copy()
    share_of = lambda *keys: w[:, joints(*keys)].sum(1)
    heads, arms, hands = share_of("Head", "Eye"), share_of("ArmUpperarm", "ArmForearm"), share_of("ArmPalm", "ArmDigit")
    trunk = np.clip(1 - heads - arms - hands, 0, 1) * (v[:, 1] > 0.75)
    slim = np.interp(v[:, 1], [0.8, 0.95, 1.13, 1.3, 1.5, 1.7], [1.0, 1.1, 0.76, 0.84, 0.82, 0.85])
    out[:, 0] *= 1 + (slim - 1) * trunk
    out[:, 2] += (np.interp(v[:, 1], [0.95, 1.13, 1.5], [1.0, 0.84, 0.9]) - 1) * trunk * (v[:, 2] + 0.03)
    for side, s in ((1, "L"), (-1, "R")):
        points = [next(p for name, p in at.items() if f"{s}Arm{bone}" in name) for bone in ("Upperarm", "Forearm", "Palm")]
        side = np.sign(points[2][0])
        mine = (v[:, 0] * side > 0)
        best, near_axis = np.full(len(v), 9.0), np.zeros_like(v)
        for a, b in zip(points, points[1:]):
            u = np.clip((v - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)[:, None]
            spot = a + u * (b - a)
            gap = np.linalg.norm(v - spot, axis=1)
            near_axis[gap < best], best = spot[gap < best], np.minimum(gap, best)
        out += (near_axis - v) * (0.28 * arms * mine)[:, None]
        out += (points[2] - v) * (0.2 * hands * mine)[:, None]
        out[:, 0] -= side * 0.03 * (arms + hands) * mine
    for side in (1, -1):
        bump = np.exp(-(((v[:, 0] - side * 0.075) / 0.06) ** 2 + ((v[:, 1] - 1.37) / 0.065) ** 2))
        out[:, 2] += 0.055 * bump * (v[:, 2] > 0) * (kinds == SHIRT)
    hem = np.clip((1.08 - v[:, 1]) / 0.18, 0, 1) * (kinds == SHIRT)
    out[:, 1] -= 0.2 * hem
    out[:, [0, 2]] *= (1 + 0.26 * hem)[:, None]
    tuck = np.clip((v[:, 1] - 0.72) / 0.16, 0, 1) * (kinds == TROUSERS)  # or the hips show through the long top
    out[:, [0, 2]] *= (1 - 0.16 * tuck)[:, None]
    jaw = np.clip((1.84 - v[:, 1]) / 0.12, 0, 1) * np.isin(kinds, [SKIN]) * heads
    out[:, 0] *= 1 - 0.2 * jaw
    out += (out - V(0, 1.77, -0.03)) * (-0.07 * heads)[:, None]
    fixed = np.isin(kinds, [SIGN, STICK])
    out[fixed] = v[fixed]
    return out


# ---- bake the clips, first for men, then for women
undo = np.linalg.inv(rig.blend(w, skin_rest))
rows, rows_n, clips = [], [], []
for shape, height in ((v, 1.0), (woman(), 0.95)):
    raw = rig.apply(undo, shape)
    raw_n = np.einsum("vab,vb->va", undo[:, :3, :3], n if height == 1 else welded_normals(shape))
    for name, part, frames in CLIPS:
        if height == 1:
            clips.append([len(rows), frames])
        for k in range(frames):
            m = rig.blend(w, base.skin(base.pose(name, base.length(name) * part * k / frames)))
            rows.append(rig.apply(m, raw) * height)
            turned = np.einsum("vab,vb->va", m[:, :3, :3], raw_n)
            rows_n.append(turned / (np.linalg.norm(turned, axis=1, keepdims=True) + 1e-9))
rows, rows_n = np.array(rows), np.array(rows_n)
(TMP / "positions.bin").write_bytes(np.concatenate([rows, np.ones(rows.shape[:2] + (1,))], 2).astype(np.float16).tobytes())
(TMP / "normals.bin").write_bytes(((rows_n * 0.5 + 0.5) * 255).round().astype(np.uint8).tobytes())
json.dump({"points": len(v), "rows": len(rows), "clips": clips, "v": rows[0].ravel().round(5).tolist(), "n": rows_n[0].ravel().round(4).tolist(),
           "uv": uv.ravel().round(6).tolist(), "kind": kinds.tolist(), "height": v[:, 1].round(4).tolist(), "f": f[:, ::-1].ravel().tolist()}, open(TMP / "crowd.json", "w"))
np.savez(TMP / "crowd.npz", clean=clean_paint.astype(np.float32), texel_kind=np.array([p[0] for p in parts] + [-1])[owner[near[0], near[1]]], woman=woman(), v=v, n=n, uv=uv, f=f, w=w, kinds=kinds)
print(f"{len(f)} triangles, {len(v)} points, {len(rows)} frames", {k: int((kinds[f[:, 0]] == k).sum()) for k in range(12)}, clips)

# ---- the same zombie with its skeleton, for posing with IK and for new clips
import rigged  # noqa: E402
clips = {title: [base.length(name), lambda u, name=name: base.pose(name, base.length(name) * u)] for name, title in (
    ("Idle", "Idle"), ("Walk_InPlace", "Walk"), ("Run_InPlace", "Run"), ("Attack", "Attack"), ("FallingBack", "FallBack"), ("FallingForward", "FallForward"))}
rigged.write("zombie_rig.glb", base, v, n, uv, f, w, kinds, paint, TMP,
             {SHIRT: (0.18, 0.65, 0.61), TROUSERS: (0.24, 0.33, 0.5), HAIR: (0.42, 0.28, 0.69)}, HAIR, clips)
