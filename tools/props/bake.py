"""Paints a list of parts into one small texture tile, and packs all props into one model file."""
import io, json, struct
import numpy as np
import xatlas
from PIL import Image
from scipy import ndimage
from sdf import fbm, noise

TETRA = np.array([(1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1)], np.float32)


def join(parts):
    v, n, f, who, o = [], [], [], [], 0
    for i, part in enumerate(parts):
        tri = part.f
        # Leave out what nobody can see: faces buried in another part, or lying on the ground.
        c = part.v[tri]
        spots = np.concatenate([c, c[:, [0, 1, 2]] * .5 + c[:, [1, 2, 0]] * .5, c.mean(1, keepdims=True)], 1).reshape(-1, 3).astype(np.float32)
        buried = np.zeros(len(tri), bool)
        for j, other in enumerate(parts):
            if j != i:
                buried |= (other.d(spots).reshape(-1, 7) < -.002).all(1)
        floor = (c[:, :, 1] < .012).all(1) & (part.n[tri][:, :, 1] < -.8).all(1)
        tri = tri[~(buried | floor | (c[:, :, 1] < .001).all(1))]
        v.append(part.v); n.append(part.n); f.append(tri + o); who.append(np.full(len(tri), i)); o += len(part.v)
    return np.concatenate(v).astype(np.float32), np.concatenate(n).astype(np.float32), np.concatenate(f), np.concatenate(who)


def unwrap(v, n, f, size):
    atlas = xatlas.Atlas()
    atlas.add_mesh(v, f.astype(np.uint32), n)
    chart, pack = xatlas.ChartOptions(), xatlas.PackOptions()
    chart.max_cost = 4.
    pack.resolution, pack.padding, pack.bilinear = size, 3, True
    atlas.generate(chart, pack)
    vm, idx, uv = atlas[0]
    return vm, idx.astype(int), uv


def bake(parts, size, warp=None, soft=.012, dirt=1., seed=0):
    """Returns vertices, normals, tangents, uv (0 to 1, v runs down), faces, colour and normal pictures, tinted vertices."""
    v, n, f, who = join(parts)
    vm, idx, uv = unwrap(v, n, f, size)
    key = {tuple(sorted(t)): w for t, w in zip(f, who)}
    who = np.array([key[tuple(sorted(vm[t]))] for t in idx])
    v, n, f = v[vm], n[vm], idx
    way = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    wrong = (way * n[f].mean(1)).sum(1) < 0
    f[wrong] = f[wrong][:, [0, 2, 1]]
    # tangents: T runs with u, B runs up the picture
    d1, d2 = uv[f[:, 1]] - uv[f[:, 0]], uv[f[:, 2]] - uv[f[:, 0]]
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    det = np.where(np.abs(det) < 1e-12, 1e-12, det)
    flow = ((v[f[:, 1]] - v[f[:, 0]]) * d2[:, 1:] - (v[f[:, 2]] - v[f[:, 0]]) * d1[:, 1:]) / det[:, None]
    t = np.zeros_like(v); hand = np.ones(len(v), np.float32)
    for i in range(3):
        np.add.at(t, f[:, i], flow / (np.linalg.norm(flow, axis=1, keepdims=True) + 1e-9))
        hand[f[:, i]] = -np.sign(det)
    t -= n * (t * n).sum(1, keepdims=True)
    t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    # every picture point learns its place on the prop
    S = size
    pos, nn, tt = (np.zeros((S, S, 3), np.float32) for _ in range(3))
    part, hd, done = np.zeros((S, S), int), np.ones((S, S), np.float32), np.zeros((S, S), bool)
    at = uv * S - .5
    for k, tri in enumerate(f):
        q = at[tri]
        lo, hi = np.maximum(np.floor(q.min(0)).astype(int) - 1, 0), np.minimum(np.ceil(q.max(0)).astype(int) + 1, S - 1)
        X, Y = (a.ravel() for a in np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1)))
        A, B, C = q
        de = (B[1] - C[1]) * (A[0] - C[0]) + (C[0] - B[0]) * (A[1] - C[1])
        if abs(de) < 1e-9: continue
        w0 = ((B[1] - C[1]) * (X - C[0]) + (C[0] - B[0]) * (Y - C[1])) / de
        w1 = ((C[1] - A[1]) * (X - C[0]) + (A[0] - C[0]) * (Y - C[1])) / de
        W = np.stack([w0, w1, 1 - w0 - w1], 1)
        inside = (W > -1e-4).all(1)
        near = (W > -1.2 / max(1., np.sqrt(abs(de)))).all(1) & ~done[Y, X]
        m = inside | near
        W, X, Y = W[m].astype(np.float32), X[m], Y[m]
        pos[Y, X], nn[Y, X], tt[Y, X], part[Y, X], hd[Y, X] = W @ v[tri], W @ n[tri], W @ t[tri], who[k], hand[tri[0]]
        done[Y[inside[m]], X[inside[m]]] = True
    done = np.linalg.norm(nn, axis=2) > 0
    p, N, T, own, hd = pos[done], nn[done], tt[done], part[done], hd[done]
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    everything = lambda q: np.min([a.d(q) for a in parts], 0)
    # soft bevels and worn edges, from each part's own shape
    sn, edge = N.copy(), np.zeros(len(p))
    for i, a in enumerate(parts):
        m = own == i
        if not m.any(): continue
        q = p[m]
        for _ in range(2):  # from the flat faces onto the true curve
            q = q - N[m] * np.clip(a.d(q), -.02, .02)[:, None]
        d = np.stack([a.d(q + soft * k) for k in TETRA])
        g = (d[:, :, None] * TETRA[:, None]).sum(0)
        sn[m] = g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)
        edge[m] = (d.mean(0) - a.d(q)) / soft
    lost = (sn * N).sum(1) < .3
    sn[lost] = N[lost]
    ao = np.ones(len(p))
    for h, w in ((.03, .3), (.08, .3), (.2, .28), (.45, .2)):
        ao -= w * np.clip(h - everything((p + N * h).astype(np.float32)), 0, h) / h
    ground = np.clip(p[:, 1] / .25, 0, 1)
    ao = np.clip(ao, .2, 1)
    col, rough = np.zeros((len(p), 3)), np.zeros(len(p))
    P = p.astype(np.float32)
    broad, fine, chip = fbm(P, 3.2, seed + 1), fbm(P, 15., seed + 2), fbm(P, 9., seed + 3)
    for i, a in enumerate(parts):
        m = own == i
        if not m.any(): continue
        c = np.repeat(a.colour[None], m.sum(), 0)
        if a.pat: c = a.pat(P[m], c)
        r = np.full(m.sum(), a.rough)
        if a.glow:
            col[m], rough[m] = c, 0.
            continue
        # a painted look: broad warm and cool patches, then fine strokes
        c = c * (.86 + .3 * broad[m])[:, None] * (.9 + .2 * fine[m])[:, None]
        c = c * (1 + np.array([.05, 0, -.06]) * (broad[m] - .5)[:, None] * 2)
        rub = np.clip((edge[m] * 2.2 + (chip[m] - .5) * 1.5 - .28) * 5, 0, 1) * a.wear * (edge[m] > .04)
        c = c * (1 - rub[:, None]) + a.under * rub[:, None]
        r = r * (1 - rub) + .55 * rub
        col[m], rough[m] = c, np.clip(r + (fine[m] - .5) * .2, .22, 1)
    lit = rough > 0
    grime = np.clip((1 - ao) * 1.5 + (chip - .55) * .9, 0, 1) * .55 * dirt + (1 - ground) * .35 * dirt * (.4 + chip)
    grime = np.clip(grime, 0, .75)[:, None]
    shade = (.42 + .58 * ao)[:, None] * (.93 + .1 * np.clip(sn[:, 1:2], -1, 1))
    worn = (col * (1 - grime) + np.array([.23, .17, .13]) * grime) * shade
    col = np.where(lit[:, None], worn, col)
    rough = np.where(lit, np.clip(rough + grime[:, 0] * .3, .22, 1), 0)
    for i, a in enumerate(parts):
        m = own == i
        if a.bump and m.any():  # fine relief: height as a function of place
            q, e = P[m], .006
            g = np.stack([a.bump(q + e * k) for k in np.eye(3, dtype=np.float32)], 1) - a.bump(q)[:, None]
            sn[m] -= (g - N[m] * (g * N[m]).sum(1, keepdims=True)) / e
    sn -= (np.stack([fbm(P + .01 * k, 15., seed + 2) for k in np.eye(3, dtype=np.float32)], 1) - fine[:, None]) * .5
    T = T - N * (T * N).sum(1, keepdims=True)
    T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
    B = np.cross(N, T) * hd[:, None]
    bent = np.stack([(sn * T).sum(1), (sn * B).sum(1), np.maximum((sn * N).sum(1), .2)], 1)
    bent /= np.linalg.norm(bent, axis=1, keepdims=True)
    near = ndimage.distance_transform_edt(~done, return_distances=False, return_indices=True)

    def picture(a):
        o = np.zeros((S, S, a.shape[1])); o[done] = a
        return (np.clip(o[near[0], near[1]], 0, 1) * 255 + .5).astype(np.uint8)
    colour = picture(np.concatenate([col, rough[:, None]], 1))
    if warp:
        e = 1e-3
        J = np.stack([(warp(v + e * k) - warp(v - e * k)) / (2 * e) for k in np.eye(3)], 2)
        v = warp(v.astype(float)).astype(np.float32)
        n = np.einsum("nij,nj->ni", np.linalg.inv(J).transpose(0, 2, 1), n); n /= np.linalg.norm(n, axis=1, keepdims=True)
        t = np.einsum("nij,nj->ni", J, t); t -= n * (t * n).sum(1, keepdims=True); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    tint = np.zeros(len(v), np.float32)
    tint[f.ravel()] = np.repeat([parts[w].tint for w in who], 3)
    return v, n, np.concatenate([t, hand[:, None]], 1), uv, f, colour, picture(bent * .5 + .5), tint


def pack(props, side):
    """Places square tiles, biggest first. `props` is {name: bake result}."""
    sheet, bumps = np.zeros((side, side, 4), np.uint8), np.full((side, side, 3), (128, 128, 255), np.uint8)
    big = max(p[5].shape[0] for p in props.values())
    free = [(0, 0, side)] if side % big == 0 else [(x, y, big) for y in range(0, side - big + 1, big) for x in range(0, side - big + 1, big)]
    for name in sorted(props, key=lambda k: (-props[k][5].shape[0], k)):
        v, n, t, uv, f, colour, bump, tint = props[name]
        s = colour.shape[0]
        free.sort(key=lambda a: (a[2], a[1], a[0]))
        x, y, room = next(a for a in free if a[2] >= s)
        free.remove((x, y, room))
        while room > s:
            room //= 2
            free += [(x + room, y, room), (x, y + room, room), (x + room, y + room, room)]
        sheet[y:y + s, x:x + s], bumps[y:y + s, x:x + s] = colour, bump
        props[name] = (v, n, t, (uv * s + (x, y)) / side, f, tint)
    print("room left in the sheet: %d%%" % (100 * sum(a[2] ** 2 for a in free) / side ** 2))
    return props, Image.fromarray(sheet, "RGBA"), Image.fromarray(bumps, "RGB")


def write(path, props, sheet, bumps, credit, whole=False):
    """The game loads the two pictures by itself. `whole` puts them in the file, to open it anywhere."""
    data, views, access = bytearray(), [], []

    def put(a, kind, comp, target, bounds=False):
        data.extend(b"\0" * (-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": a.nbytes, "target": target})
        data.extend(a.tobytes())
        access.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(a) if kind != "SCALAR" else a.size, "type": kind}
                      | ({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if bounds else {}))
        return len(access) - 1

    def picture(img):
        b = io.BytesIO(); img.save(b, "PNG", optimize=True)
        data.extend(b"\0" * (-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(b.getvalue())})
        data.extend(b.getvalue())
        return {"bufferView": len(views) - 1, "mimeType": "image/png"}
    F = lambda a: np.ascontiguousarray(a, np.float32)
    meshes = []
    tinted = any(p[5].any() for p in props.values())
    for name, (v, n, t, uv, f, tint) in props.items():
        shade = {}
        if tinted:  # white, with what takes paint marked in the alpha
            c = np.full((len(v), 4), 255, np.uint8); c[:, 3] = tint * 255
            shade = {"COLOR_0": put(c, "VEC4", 5121, 34962)}
            access[-1]["normalized"] = True
        meshes.append({"name": name, "primitives": [{"material": 0, "indices": put(f.astype(np.uint16).ravel(), "SCALAR", 5123, 34963), "attributes": {
            "POSITION": put(F(v), "VEC3", 5126, 34962, True), "NORMAL": put(F(n), "VEC3", 5126, 34962),
            "TANGENT": put(F(t), "VEC4", 5126, 34962), "TEXCOORD_0": put(F(uv), "VEC2", 5126, 34962)} | shade}]})
    paint = {"metallicFactor": 0, "roughnessFactor": .7}
    looks = {}
    if whole:
        looks = {"images": [picture(sheet), picture(bumps)], "textures": [{"source": 0}, {"source": 1}]}
        paint["baseColorTexture"] = {"index": 0}
    out = {"asset": {"version": "2.0", "generator": "tools/props", "extras": {"credit": credit}}, "scene": 0,
           "scenes": [{"nodes": list(range(len(meshes)))}], "nodes": [{"name": m["name"], "mesh": i} for i, m in enumerate(meshes)],
           "meshes": meshes, "materials": [{"name": "props", "pbrMetallicRoughness": paint} | ({"normalTexture": {"index": 1}} if whole else {})],
           "accessors": access, "bufferViews": views} | looks
    data.extend(b"\0" * (-len(data) % 4))
    out["buffers"] = [{"byteLength": len(data)}]
    text = json.dumps(out, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as file:
        file.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(data)) + struct.pack("<II", len(text), 0x4E4F534A) + text
                   + struct.pack("<II", len(data), 0x004E4942) + data)
