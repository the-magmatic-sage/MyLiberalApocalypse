"""Turns a hero built in Blender into the game's files: python game.py chad. See README.md."""
import json, pathlib, struct, sys, time
import bpy, numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
import studio
from kit import mix, normals, rgb, smooth, step, tidy, tri
from shape import NB, bones, part  # also puts tools/sculpt on the path
import glb

MODELS = pathlib.Path(__file__).resolve().parents[2] / "assets/models"
SIZE = 1024
# What moves a part: the skin under it ("body"), or only the part of the body it belongs to. Not listed: "body". A hero may add to this with REGION.
REGION = {"hair": "head", "brows": "brows", "teeth": "mouth", "lower teeth": "mouth", "mouth": "mouth", "tank": "trunk", "vest": "trunk", "belt": "trunk", "buckle": "trunk", "trousers": "trunk", "boots": "foot", "soles": "foot", "tongue": "foot", "laces": "foot"}
# The bone that each kind of carried model hangs on, as OWN in scripts/figure/hero_look.gd.
HOLD = {"head": "Head", "hair": "Head", "back": "UpperChest", "chest": "UpperChest", "waist": "Hips", "skirt": "Hips"}
HAIR = ["hair", "beard", "moustache", "brows"]


def joined(parts, only):
    """All pieces of one name in one mesh."""
    v, f, c, r, at = [], [], [], [], 0
    for p in parts:
        if p["name"] == only:
            v.append(p["v"]); c.append(p["c"]); r.append(np.full(len(p["v"]), p["rough"])); f += [[i + at for i in a] for a in p["f"]]; at += len(p["v"])
    return np.concatenate(v), f, np.concatenate(c), np.concatenate(r)


def fewer(v, f, triangles):
    """The same shape with fewer triangles."""
    o = studio.mesh("t", v, f)
    count = sum(len(a) - 2 for a in f)
    if count > triangles:
        m = o.modifiers.new("d", "DECIMATE"); m.ratio = triangles / count; m.use_collapse_triangulate = True
    bpy.context.view_layer.update()
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    a = np.empty(len(e.vertices) * 3); e.vertices.foreach_get("co", a); a = a.reshape(-1, 3)
    out = np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1), tri([list(p.vertices) for p in e.polygons])
    bpy.data.objects.remove(o, do_unlink=True)
    return out


def seen(v, f, sky):
    """Leaves out faces that nothing can see, such as skin under the vest, but keeps a margin for when he moves."""
    f = tri(f); open_ = (sky > 0.03).astype(float); share = lambda a: np.bincount(f.ravel(), np.repeat(a[f].max(1), 3), len(v)) > 0
    if open_.mean() < 0.2:
        return v, f  # the teeth
    for _ in range(6):
        open_ = share(open_).astype(float)
    a, b, _ = tidy(v, f[open_[f].max(1) > 0]); return a, b


def shade(high):
    """How much of the sky each point of the detailed model sees, worked out by Cycles."""
    studio.reset()
    things = []
    for name, (v, f, _, _) in high.items():
        o = studio.mesh(name, v, f, studio.material(name, "ffffff")); o.data.color_attributes.new("sky", "FLOAT_COLOR", "POINT"); things.append(o)
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = 32
    s.world = bpy.data.worlds.new("W"); s.world.light_settings.distance = 0.12
    for o in things:
        o.select_set(True)
    bpy.context.view_layer.objects.active = things[0]
    bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    out = {}
    for o in things:
        a = np.empty(len(o.data.vertices) * 4); o.data.color_attributes["sky"].data.foreach_get("color", a); out[o.name] = a.reshape(-1, 4)[:, 0]
    return out


def unwrap(v, f, big):
    """Lays the surface out flat in few pieces. Places inside `big` (centre, reach, extra) get more of the picture."""
    w = smooth(v, f, 6)
    for centre, reach, size in big:
        d = v - centre; away = np.linalg.norm(d, axis=1, keepdims=True); w += d / np.maximum(away, 1e-6) * np.minimum(away, reach) * size
    studio.reset(); o = studio.mesh("u", w, f); bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.25, island_margin=0.002, scale_to_bounds=False); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=0.002, rotate=True, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.empty(len(o.data.loops) * 2); o.data.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
    corner = np.array([list(p.loop_indices) for p in o.data.polygons]); face = np.array([list(p.vertices) for p in o.data.polygons])
    both = np.column_stack([face.ravel(), np.round(uv[corner.ravel()] * 1e5)]); _, first, back = np.unique(both, axis=0, return_index=True, return_inverse=True)
    return face.ravel()[first], uv[corner.ravel()][first], back.reshape(-1, 3)


# The share of the picture at its right edge that the locks of hair use. Locks share the same few places.
STRIPS, COLUMNS = 0.10, {"hair": (0, 5), "moustache": (5, 2), "brows": (7, 1)}


def locks(parts, sky, names):
    """The light locks, the best lit last, so that their paint wins where they share a place."""
    out = []
    for i, n in enumerate(names):
        mine = [p for p in parts if p["name"] == n]; at = 0; rows = []
        for p in mine:
            lit = sky[n][at:at + len(p["v"])].mean(); at += len(p["v"])
            if p["light"]: rows.append((lit, p["light"]))
        for k, (_, (v, f, uv)) in enumerate(sorted(rows, key=lambda r: r[0])):
            first, many = COLUMNS[n if n in COLUMNS else "hair"]; place = first + k % many; u = np.column_stack([1 - STRIPS + STRIPS * (uv[:, 0] * 0.9 + 0.05), (place + 0.03 + uv[:, 1] * 0.94) / 8]); out.append((v, tri(f), u, np.full(len(v), i)))
    return out


def raster(uv, f, size):
    """For each pixel: its triangle, and how near it is to each corner."""
    hit, share = np.full((size, size), -1), np.zeros((size, size, 3)); P = np.column_stack([uv[:, 0], 1 - uv[:, 1]]) * size - 0.5
    for i, t in enumerate(f):
        a, b, c = P[t]; lo, hi = np.floor(P[t].min(0)).astype(int).clip(0), np.ceil(P[t].max(0)).astype(int).clip(0, size - 1)
        x, y = [m.ravel() for m in np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))]; area = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(area) < 1e-9 or not len(x):
            continue
        p = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / area; q = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / area
        w = np.stack([p, q, 1 - p - q], 1); ok = (w > -0.02).all(1); hit[y[ok], x[ok]] = i; share[y[ok], x[ok]] = w[ok]
    return hit, share


def fill(picture, done):
    near = ndimage.distance_transform_edt(~done, return_distances=False, return_indices=True)
    return picture[near[0], near[1]]


def picture(a, srgb=False):
    a = np.clip(a, 0, 1)
    if srgb:
        a = np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055)
    return Image.fromarray((a * 255 + 0.5).astype(np.uint8))


def solid(parts, budget, big, size, strands={}):
    """One light model with its pictures, from detailed parts. Returns points, normals, picture places, faces, owner names and pictures."""
    high = {n: joined(parts, n) for n in budget if any(p["name"] == n for p in parts)}; names = list(high)
    sky = shade(high); v, f, own, at = [], [], [], 0
    for i, n in enumerate(names):
        rest = [p for p in parts if p["name"] == n and p["light"] is None]
        if not rest:
            continue
        hv, hf, _, _ = joined(rest, n); start = 0; light_up = []
        for p in parts:
            if p["name"] == n:
                if p["light"] is None: light_up.append(sky[n][start:start + len(p["v"])])
                start += len(p["v"])
        a, b = fewer(*seen(hv, hf, np.concatenate(light_up)), budget[n]); v.append(a); f.append(b + at); own.append(np.full(len(a), i)); at += len(a)
    v, f, own = np.concatenate(v), np.concatenate(f), np.concatenate(own); n_ = normals(v, f); pick, uv, f2 = unwrap(v, f, big); v, n_, own = v[pick], n_[pick], own[pick]
    hairs = locks(parts, sky, names)
    if hairs:
        uv = uv * [1 - STRIPS, 1]
        for a, b, u, k in hairs:
            m = normals(a, b); side = np.flatnonzero(np.isclose(u[:, 0], u[:, 0].max())); first = np.flatnonzero(np.isclose(u[:, 0], u[:, 0].min())); m[side] = m[first] = m[side] + m[first]; m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9
            f2 = np.concatenate([f2, b + len(v)]); v = np.concatenate([v, a]); n_ = np.concatenate([n_, m]); uv = np.concatenate([uv, u]); own = np.concatenate([own, k])
    work = size * 2; hit, share = raster(uv, f2, work); done = hit >= 0; t = f2[hit[done]]; w = share[done][:, :, None]; p = (v[t] * w).sum(1); pn = (n_[t] * w).sum(1); pn /= np.linalg.norm(pn, axis=1, keepdims=True) + 1e-9; who = own[t[:, 0]]
    colour, bump, rough, light = np.zeros((len(p), 3)), np.zeros((len(p), 3)), np.zeros(len(p)), np.zeros(len(p))
    for i, n in enumerate(names):
        m = who == i; hv, hf, hc, hr = high[n]; hn = normals(hv, hf); d, k = cKDTree(hv).query(p[m], k=10); agree = np.maximum((hn[k] * pn[m][:, None]).sum(2), 0) ** 2 + 1e-4; g = agree / (d + 4e-4) ** 2; g /= g.sum(1, keepdims=True)
        paint = next(q["paint"] for q in parts if q["name"] == n); there = (hv[k] * g[:, :, None]).sum(1)
        colour[m] = paint(there) if paint else (hc[k] * g[:, :, None]).sum(1); bump[m] = (hn[k] * g[:, :, None]).sum(1); rough[m] = (hr[k] * g).sum(1); sun = (sky[n][k] * g).sum(1); light[m] = 0.35 + 0.65 * sun ** 0.5 if n in HAIR else sun
    light = np.clip(light, 0, 1); ridge = np.zeros(len(p)); row, column = np.nonzero(done); inside = column / work > 1 - STRIPS if hairs else np.zeros(len(p), bool)
    if inside.any():  # locks are painted here, from root to tip, because their neighbours would leave stains on them
        across = (column[inside] / work - 1 + STRIPS) / STRIPS; along = (1 - row[inside] / work) * 8; place = np.floor(along).astype(int); along -= place; rng = np.random.default_rng(3)
        for n, (first, many) in COLUMNS.items():
            if n not in strands: continue
            root, middle, tip = [rgb(h) for h in strands[n]]
            for k in range(first, first + many):
                a = place == k; u, far = across[a], along[a]; shift = rng.uniform(0, 6, 3); turn = lambda c, j: np.sin(2 * np.pi * u * c + shift[j] + 1.2 * np.sin(far * 3 + shift[j]))
                streak = 0.5 * turn(5, 0) + 0.3 * turn(11, 1) + 0.2 * turn(19, 2); m = np.flatnonzero(inside)[a]
                c = mix(mix(np.tile(root, (len(u), 1)), np.tile(middle, (len(u), 1)), step(far, -0.10, 0.45)), np.tile(tip, (len(u), 1)), 0.7 * step(far, 0.45, 1.0)); colour[m] = c * (1 + 0.20 * streak)[:, None]; light[m] = 1; bump[m] = pn[m]; rough[m] = 0.6
                ridge[m] = 0.5 * np.gradient(0.5 * np.sin(2 * np.pi * np.linspace(0, 1, 256) * 5 + shift[0]))[np.minimum((u * 255).astype(int), 255)] * 8
    shadow = (0.42 + 0.58 * light)[:, None] ** np.array([0.93, 1.0, 1.0]); colour *= shadow * 1.06
    bump /= np.linalg.norm(bump, axis=1, keepdims=True) + 1e-9
    return dict(v=v, n=n_, uv=uv, f=f2, own=own, names=names, done=done, tri=t, share=w, p=p, pn=pn, who=who, colour=colour, bump=bump, rough=rough, size=size, ridge=ridge)


def tangents(v, n, uv, f):
    """The same directions as glb.add_tangents."""
    a, b = uv[f[:, 1]] - uv[f[:, 0]], uv[f[:, 2]] - uv[f[:, 0]]; way = np.where(a[:, 0] * b[:, 1] - b[:, 0] * a[:, 1] < 0, -1.0, 1.0)
    along = ((v[f[:, 1]] - v[f[:, 0]]) * b[:, 1:] - (v[f[:, 2]] - v[f[:, 0]]) * a[:, 1:]) * way[:, None]; along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-12; t, hand = np.zeros_like(v), np.zeros(len(v))
    for k in range(3):
        np.add.at(t, f[:, k], along); np.add.at(hand, f[:, k], -way)
    t -= n * (t * n).sum(1, keepdims=True); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    return t, np.where(hand < 0, -1.0, 1.0)


def pictures(s):
    """Colour and bumps, drawn at twice the size and shrunk."""
    flip = s["uv"] * [1, -1] + [0, 1]; T, hand = tangents(s["v"], s["n"], flip, s["f"]); t, w = s["tri"], s["share"]; tt = (T[t] * w).sum(1); nn = s["pn"]; tt -= nn * (tt * nn).sum(1, keepdims=True); tt /= np.linalg.norm(tt, axis=1, keepdims=True) + 1e-9; bb = np.cross(nn, tt) * hand[t[:, 0]][:, None]
    flat = np.stack([(s["bump"] * tt).sum(1), (s["bump"] * bb).sum(1), np.maximum((s["bump"] * nn).sum(1), 0.25)], 1); flat[:, 0] += s["ridge"]; flat /= np.linalg.norm(flat, axis=1, keepdims=True); big = s["done"].shape
    def lay(a):
        o = np.zeros((*big, a.shape[1])); o[s["done"]] = a; return fill(o, s["done"])
    small = lambda im, size: im.resize((size, size), Image.LANCZOS)
    return small(picture(lay(s["colour"]), True), s["size"]), small(picture(lay(flat * 0.5 + 0.5)), s["size"]), lay


def bind(s, v, W, names, B, order, region=REGION):
    """Which bones move each point: those of the body underneath it."""
    out = np.zeros((len(s["v"]), len(order))); arm = W[:NB, [i for i, k in enumerate(names) if "Arm" in k or "Hand" in k]].sum(1); leg = W[:NB, [i for i, k in enumerate(names) if "Leg" in k or "Foot" in k or "Toes" in k]].sum(1); col = [order.index(k) for k in names]
    for i, n in enumerate(s["names"]):
        m = s["own"] == i; p = s["v"][m]
        where = region.get(n, "body")
        if where in ("head", "brows"):
            side = np.where(p[:, 0] > 0, order.index("LeftBrow"), order.index("RightBrow")) if where == "brows" else np.full(len(p), order.index("Head")); out[np.flatnonzero(m), side] = 1; continue
        ok = np.ones(NB, bool)
        if where == "trunk": ok = arm < 0.55
        if where == "foot": ok = leg > 0.9
        if where == "mouth": ok = W[:NB, names.index("Head")] > 0.95
        at = np.flatnonzero(ok); d, k = cKDTree(v[at]).query(p, k=8); g = 1 / (d + 0.004) ** 2; g /= g.sum(1, keepdims=True); w = (W[at[k]] * g[:, :, None]).sum(1)
        if where == "foot":
            for side in ("Left", "Right"):
                mine = (p[:, 0] > 0) == (side == "Left"); w[mine] = 0; up = step(p[mine][:, 1], 0.10, 0.20); toe = step(p[mine][:, 2], 0.06, 0.13) * (1 - up); a = np.flatnonzero(mine); w[a, names.index(side + "LowerLeg")] = up; w[a, names.index(side + "Toes")] = toe; w[a, names.index(side + "Foot")] = 1 - up - toe
        out[np.ix_(m, col)] = w
        if n == "skin":  # the forehead follows the brows a little
            for side, sign in (("LeftBrow", 1), ("RightBrow", -1)):
                c = B[side]; pull = 0.95 * np.exp(-(((p[:, 0] - c[0]) / 0.034) ** 4 + ((p[:, 1] - c[1] - 0.006) / 0.019) ** 4)) * (p[:, 2] > 0.07); a = np.flatnonzero(m); out[a] *= (1 - pull)[:, None]; out[a, order.index(side)] += pull
    return out / out.sum(1, keepdims=True)


def add_shapes(path, shapes):
    """Writes other faces into a finished model, as moves from the one it has. shapes is {name: move per point}."""
    data = pathlib.Path(path).read_bytes(); size = struct.unpack_from("<I", data, 12)[0]; doc, blob = json.loads(data[20:20 + size]), bytearray(data[28 + size:]); mesh = doc["meshes"][0]; targets = []
    for move in shapes.values():
        a = move.astype("<f4"); blob += b"\0" * (-len(blob) % 4); doc["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": 34962}); blob += a.tobytes()
        doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "count": len(a), "type": "VEC3", "min": a.min(0).tolist(), "max": a.max(0).tolist()}); targets.append({"POSITION": len(doc["accessors"]) - 1})
    mesh["primitives"][0]["targets"] = targets; mesh["weights"] = [0.0] * len(shapes); mesh["extras"] = {"targetNames": list(shapes)}; blob += b"\0" * (-len(blob) % 4); doc["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(doc, separators=(",", ":")).encode(); text += b" " * (-len(text) % 4)
    pathlib.Path(path).write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


CREDIT = "Body shaped from the MakeHuman base mesh hm08 and its targets (CC0). Clothes, hair and paint made for this game."


def make(name):
    import importlib
    T = time.time(); hero = importlib.import_module(name); studio.reset(); P, v, names, W, B = hero.build(); faces = hero.faces(v); print("built", round(time.time() - T), flush=True)
    head = (v[:NB][W[:NB, names.index("Head")] > 0.9].min(0) + v[:NB][W[:NB, names.index("Head")] > 0.9].max(0)) / 2; face = head + [0, -0.01, 0.09]
    parts = [p for p in P.all if p["name"] in hero.BUDGET]; s = solid(parts, hero.BUDGET, [(head, 0.16, 0.75), (face, 0.07, 0.6), (B["LeftHand"] + [0.06, -0.07, 0.03], 0.12, 0.2), (B["RightHand"] + [-0.06, -0.07, 0.03], 0.12, 0.2)], SIZE, hero.STRANDS)
    joints = bones(name); eye = (v[hero.EYES].max(0) + v[hero.EYES].min(0)) / 2; lift = {"LeftBrow": hero.brow(v), "RightBrow": hero.brow(v) * [-1, 1, 1], "Jaw": hero.jaw(v)}
    order = list(joints); at = {k: np.array(lift.get(k, q), float) for k, (_, q) in joints.items()}; rest = []
    for k in order:
        m = np.eye(4); m[:3, 3] = at[k]; rest.append(m)
    w = bind(s, v, W, names, {**B, **lift}, order, REGION | getattr(hero, "REGION", {})); colour, bump, lay = pictures(s); flip = s["uv"] * [1, -1] + [0, 1]; path = MODELS / f"{name}.glb"
    glb.write(path, s["v"], s["n"], flip, s["f"], w, order, [order.index(joints[k][0]) if joints[k][0] else -1 for k in order], rest, colour, bump, credit=CREDIT, uv2=np.full((len(s["v"]), 2), 1.5)); glb.add_tangents(path)
    on_face = np.isin(np.array(s["names"])[s["own"]], ["skin", "beard", "moustache", "teeth", "lower teeth"]); near, k = cKDTree(v[:NB]).query(s["v"], k=6); g = 1 / (near + 0.002) ** 2; g /= g.sum(1, keepdims=True)
    moves = {n: (d[:NB][k] * g[:, :, None]).sum(1) * on_face[:, None] for n, d in faces.items()}; owners = np.array(s["names"])[s["own"]]
    for n, d in faces.items():  # teeth move with the jaw they sit in, and draw apart in a shout
        for name_, group in (("teeth", "helper-upper-teeth"), ("lower teeth", "helper-lower-teeth")):
            at_ = np.unique(np.concatenate(part(group))); far, near_ = cKDTree(v[at_]).query(s["v"]); mine = owners == name_; moves[n][mine] = d[at_][near_[mine]]
            if n == "shout": edge = v[at_][:, 1].max() if "upper" in group else v[at_][:, 1].min(); moves[n][mine, 1] += 0.15 * (edge - s["v"][mine, 1])
    add_shapes(path, moves)
    skin = (np.array(s["names"])[s["who"]] == "skin").astype(float); thin = hero.thin(v, s["p"]) * skin
    lay_ = lay(np.stack([thin, s["rough"], skin * 0.4], 1)); picture(lay_).resize((SIZE // 2,) * 2, Image.LANCZOS).save(MODELS / f"{name}_surface.png", optimize=True)
    owner = np.array(s["names"])[s["who"]]; marks = np.stack([np.isin(owner, hero.DYE[0]) & (hero.dyed(s["p"], s["colour"]) if hasattr(hero, "dyed") else True), np.isin(owner, hero.DYE[1]), np.isin(owner, [*HAIR, *hero.STRANDS])], 1).astype(float)
    picture(lay(marks)).resize((512, 512), Image.NEAREST).save(MODELS / f"{name}_dye.png", optimize=True); grey = s["colour"] @ [0.2126, 0.7152, 0.0722]
    shades = [round(float(np.median(grey[marks[:, c] > 0.5])), 4) if (marks[:, c] > 0.5).any() else 0.2 for c in range(3)]; carried = 0
    for ending, (budget, hangs, *size) in hero.CARRIED.items():
        c = solid([p for p in P.all if p["name"] in budget], budget, [], *(size or [512]), hero.STRANDS); a, b, _ = pictures(c); hanging(MODELS / f"{name}_{ending}.glb", c, a, b, at[HOLD[ending]], hangs, dye_slots(hero, c, ending)); carried += len(c["f"])
    fit_file(name, eye - at["Head"], (v[hero.EYES].max(0) - v[hero.EYES].min(0)) / 2, shades, getattr(hero, "COLLIDE", {}))
    print(name, len(s["f"]), "triangles,", carried, "carried", round(time.time() - T), "s", flush=True)


def fit_file(name, eye, size, shades, collide):
    """What the game has to know about this body: see scripts/figure/hero_fit.gd. collide: {name: (bone, bone, radius)}."""
    three = lambda a: "Vector3(%s)" % ", ".join(f"{x:.4f}" for x in a); ends = ", ".join(f'["{a}", "{b}", {r}]' for a, b, r in collide.values())
    (MODELS / f"{name}_fit.tres").write_text(f"""[gd_resource type="Resource" script_class="HeroFit" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/figure/hero_fit.gd" id="1"]

[resource]
script = ExtResource("1")
eye_at = {three(eye)}
eye_size = {three(size)}
dye_shades = {three(shades)}
collide = [{ends}]
""")


def along(p, points):
    """How much each bone of a chain moves each point: whole in the middle of its stretch, shared near the joints."""
    points = np.array(points, float); far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))]; best, at = np.full(len(p), np.inf), np.zeros(len(p))
    for i in range(len(points) - 1):
        d = points[i + 1] - points[i]; t = np.clip((p - points[i]) @ d / (d @ d), 0, 1); away = np.linalg.norm(p - points[i] - np.outer(t, d), axis=1); near = away < best; best[near] = away[near]; at[near] = (far[i] + t * (far[i + 1] - far[i]))[near]
    middle = (far[1:] + far[:-1]) / 2; w = np.zeros((len(p), len(points)))
    for i in range(len(middle)):
        w[:, i] = np.interp(at, middle, np.eye(len(middle))[i])
    return w


def nearness(p, points, chains):
    """How much one of several chains through the same cloth moves each point, such as the left, middle and right of an apron."""
    def away(chain):
        chain = np.array(chain, float); d = np.diff(chain, axis=0); t = np.clip(((p[:, None] - chain[:-1]) * d).sum(2) / (d * d).sum(1), 0, 1); return np.linalg.norm(p[:, None] - chain[:-1] - t[:, :, None] * d, axis=2).min(1) + 1e-4
    return away(points) ** -3.0 / sum(away(c) ** -3.0 for c in chains)


def dye_slots(hero, s, ending):
    """Which locker colour each point of a carried model takes, for shaders/dyed.gdshader: 0 none, 1 main, 2 second, 3 hair. The quarter keeps it off the edge."""
    own = np.array(s["names"])[s["own"]]; main = np.isin(own, hero.DYE[0])
    if hasattr(hero, "dyed"): main &= hero.dyed(s["v"], s["colour"][cKDTree(s["p"]).query(s["v"])[1]])
    hair = ~np.isin(own, hero.DYE[0] + hero.DYE[1]) & (np.isin(own, HAIR) | (ending == "hair")); return np.column_stack([main + 2.0 * np.isin(own, hero.DYE[1]) + 3.0 * hair + 0.25, np.zeros(len(own))])


def hanging(path, s, colour, bump, pivot, hangs, slots=None):
    """A carried model on a skeleton of its own, so that the game can let parts of it swing. What hangs names is fixed to the first bone.
    hangs: {bone: (part names, side or 0 for both, top, ..., tip)}. Two places make one stiff piece, more make a chain that bends.
    Chains that name the same parts and side share them by nearness."""
    order, parents, at, own = ["Belt"], [-1], [np.array(pivot, float)], np.array(s["names"])[s["own"]]; weight = np.zeros((len(s["v"]), 1 + sum(len(h) - 2 for h in hangs.values())))
    for bone, (parts, side, *points) in hangs.items():
        k = len(order); order += [f"{bone}_{i + 1:02}" for i in range(len(points))]; parents += [0, *range(k, k + len(points) - 1)]; at += [np.array(q, float) for q in points]
        mine = np.isin(own, parts) & ((s["v"][:, 0] * side > 0) if side else True); share = nearness(s["v"][mine], points, [h[2:] for h in hangs.values() if h[:2] == (parts, side)])
        weight[np.ix_(mine, range(k, k + len(points)))] = along(s["v"][mine], points) * share[:, None]
    weight[weight.sum(1) == 0, 0] = 1; weight = np.pad(weight, ((0, 0), (0, max(0, 4 - weight.shape[1])))); rest = []  # the file wants four bones per point
    for q in at:
        m = np.eye(4); m[:3, 3] = q - at[0]; rest.append(m)
    glb.write(path, s["v"] - at[0], s["n"], s["uv"] * [1, -1] + [0, 1], s["f"], weight, order, parents, rest, colour, bump, credit="Made for this game.", uv2=slots); glb.add_tangents(path)


if __name__ == "__main__":
    for hero in sys.argv[1:] or ["chad"]:
        make(hero)
