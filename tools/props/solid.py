"""Hard-surface parts: each one has a light mesh for the game and an exact shape to bake paint from.

A part's mesh stays low-poly and crisp. Its paint (worn edges, grime in corners, soft bevels in the
normal map) is worked out from the exact shapes of every part in the prop, so parts shade each other.
"""
import sys, os
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sculpt"))
from sdf import fbm, noise, rot  # noqa: E402

V = lambda *a: np.array(a, np.float32)


def rgb(text):
    return np.array([int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def polygon(q, pts):
    """Signed distance from 2D points to a closed outline, minus inside."""
    d = ((q - pts[0]) ** 2).sum(1)
    sign = np.ones(len(q))
    for i in range(len(pts)):
        a, b = pts[i], pts[i - 1]
        e, w = b - a, q - a
        h = np.clip((w @ e) / (e @ e), 0, 1)
        d = np.minimum(d, ((w - h[:, None] * e) ** 2).sum(1))
        up, down = q[:, 1] >= a[1], q[:, 1] < b[1]
        left = e[0] * w[:, 1] > e[1] * w[:, 0]
        sign = np.where((up & down & left) | (~up & ~down & ~left), -sign, sign)
    return sign * np.sqrt(d)


class Mesh:
    def __init__(self):
        self.v, self.n, self.f = [], [], []

    def face(self, pts, normals):
        """A flat fan. `normals` is one normal for all corners, or one each."""
        o = len(self.v)
        normals = np.broadcast_to(np.asarray(normals, float), (len(pts), 3))
        self.v += [np.asarray(p, float) for p in pts]
        self.n += list(normals)
        mean = normals.sum(0)
        for i in range(1, len(pts) - 1):
            t = (o, o + i, o + i + 1)
            a, b, c = (self.v[k] for k in t)
            way = np.cross(b - a, c - a)
            if way @ way < 1e-14:
                continue
            self.f.append(t if way @ mean > 0 else (t[0], t[2], t[1]))


class Part:
    def __init__(self, mesh, shape, at, turn, colour, **look):
        R = rot(turn).astype(float)
        at = np.array(at, float)
        v, n = np.array(mesh.v) @ R.T + at, np.array(mesh.n) @ R.T
        self.v, self.n, self.f = v, n / np.linalg.norm(n, axis=1, keepdims=True), np.array(mesh.f)
        self.d = lambda p: shape((p - at) @ R)
        self.colour = rgb(colour)
        self.rough, self.glow = look.get("rough", .8), look.get("glow", 0.)
        self.pat, self.bump = look.get("pat"), look.get("bump")
        self.wear, self.under = look.get("wear", .5), rgb(look.get("under", "d8cdb4"))
        self.tint = look.get("tint", False)  # takes the colour each car is given in the game


def box(at, size, colour, turn=(0, 0, 0), bevel=0., open_bottom=False, **look):
    h = np.array(size, float) / 2
    m = Mesh()
    k = h - bevel
    corner = {}
    for axis in range(3):
        for side in (-1, 1):
            n = np.zeros(3); n[axis] = side
            u, w = (axis + 1) % 3, (axis + 2) % 3
            pts = []
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = np.zeros(3); p[axis], p[u], p[w] = side * h[axis], a * k[u], b * k[w]
                s = np.zeros(3, int); s[axis], s[u], s[w] = side, a, b
                corner[tuple(s), axis] = (p, n); pts.append(p)
            if not (open_bottom and axis == 1 and side < 0):
                m.face(pts, n)
    if bevel > 0:
        for axis in range(3):
            u, w = (axis + 1) % 3, (axis + 2) % 3
            for a in (-1, 1):
                for b in (-1, 1):
                    s = [np.zeros(3, int), np.zeros(3, int)]
                    for i, c in enumerate((-1, 1)): s[i][axis], s[i][u], s[i][w] = c, a, b
                    four = [corner[tuple(s[0]), u], corner[tuple(s[1]), u], corner[tuple(s[1]), w], corner[tuple(s[0]), w]]
                    m.face([x[0] for x in four], [x[1] for x in four])
        for a in (-1, 1):
            for b in (-1, 1):
                for c in (-1, 1):
                    three = [corner[(a, b, c), i] for i in range(3)]
                    m.face([x[0] for x in three], [x[1] for x in three])

    def shape(p):
        q = np.abs(p) - k
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - bevel
    return Part(m, shape, at, turn, colour, **look)


def lathe(at, outline, colour, sides=12, turn=(0, 0, 0), smooth=50, phase=0., **look):
    """Turns an outline of (radius, height) points, listed from the bottom up the outside."""
    pts = np.array(outline, float)
    m = Mesh()
    way = np.diff(pts, axis=0)
    way = np.stack([way[:, 1], -way[:, 0]], 1) / (np.linalg.norm(way, axis=1, keepdims=True) + 1e-9)
    ends = []
    for i in range(len(way)):
        pair = []
        for j, other in ((i, i - 1), (i + 1, i + 1)):
            n = way[i]
            if 0 <= other < len(way) and way[i] @ way[other] > np.cos(np.radians(smooth)):
                n = way[i] + way[other]
            pair.append(n / np.linalg.norm(n))
        ends.append(pair)
    a = (np.arange(sides + 1) + phase) / sides * 2 * np.pi
    ring = np.stack([np.sin(a), np.zeros(sides + 1), np.cos(a)], 1)
    up = V(0, 1, 0)
    for i in range(len(way)):
        for s in range(sides):
            quad = [(ring[s], i, 0), (ring[s + 1], i, 0), (ring[s + 1], i + 1, 1), (ring[s], i + 1, 1)]
            if pts[i, 0] < 1e-6: quad.pop(1)
            elif pts[i + 1, 0] < 1e-6: quad.pop(2)
            m.face([r * pts[j, 0] + up * pts[j, 1] for r, j, _ in quad], [r * ends[i][e][0] + up * ends[i][e][1] for r, _, e in quad])
    closed = pts if abs(pts[0, 0]) < 1e-6 and abs(pts[-1, 0]) < 1e-6 else np.concatenate([pts, [[0, pts[-1, 1]], [0, pts[0, 1]]]])
    closed = closed[np.linalg.norm(closed - np.roll(closed, 1, 0), axis=1) > 1e-6]
    return Part(m, lambda p: polygon(np.stack([np.hypot(p[:, 0], p[:, 2]), p[:, 1]], 1), closed), at, turn, colour, **look)


def disc(at, r, h, colour, sides=12, edge=.0, **look):
    o = [(0, 0), (r, 0), (r, h), (0, h)] if not edge else [(0, 0), (r - edge, 0), (r, edge), (r, h - edge), (r - edge, h), (0, h)]
    return lathe(at, o, colour, sides, **look)


def prism(at, outline, length, colour, turn=(0, 0, 0), **look):
    """An outline in x and y (anticlockwise), pushed out along z."""
    pts = np.array(outline, float)
    m = Mesh()
    for i in range(len(pts)):
        a, b = pts[i - 1], pts[i]
        e = b - a
        n = np.array([e[1], -e[0], 0]) / np.linalg.norm(e)
        m.face([(*a, -length / 2), (*b, -length / 2), (*b, length / 2), (*a, length / 2)], n)
    left = list(range(len(pts)))
    while len(left) > 2:  # cut ears off until nothing is left
        for i in range(len(left)):
            a, b, c = pts[left[i - 1]], pts[left[i]], pts[left[(i + 1) % len(left)]]
            turned = lambda p, q, r: (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
            inside = any(turned(a, b, pts[k]) >= 0 and turned(b, c, pts[k]) >= 0 and turned(c, a, pts[k]) >= 0
                         for k in left if k not in (left[i - 1], left[i], left[(i + 1) % len(left)]))
            if turned(a, b, c) > 0 and not inside or len(left) == 3:
                for z in (-1, 1):
                    m.face([(*a, z * length / 2), (*b, z * length / 2), (*c, z * length / 2)], (0, 0, z))
                left.pop(i)
                break
        else:
            break

    def shape(p):
        d, z = polygon(p[:, :2], pts), np.abs(p[:, 2]) - length / 2
        return np.minimum(np.maximum(d, z), 0) + np.hypot(np.maximum(d, 0), np.maximum(z, 0))
    return Part(m, shape, at, turn, colour, **look)


def tube(path, r, colour, sides=6, caps=True, **look):
    pts = np.array(path, float)
    m = Mesh()
    way = np.diff(pts, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.cross(way[0], [0, 1, 0] if abs(way[0][1]) < .9 else [1, 0, 0])
    rings = []
    for i in range(len(pts)):
        t = way[min(i, len(way) - 1)] + way[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        side = side - t * (side @ t); side /= np.linalg.norm(side)
        other = np.cross(t, side)
        # A corner is wider across its bend, so the pipe keeps its thickness.
        grow = 1 / max(.5, abs(t @ way[min(i, len(way) - 1)]))
        a = np.arange(sides + 1) / sides * 2 * np.pi
        out = np.cos(a)[:, None] * side + np.sin(a)[:, None] * other
        rings.append((pts[i] + out * r * (1 + (grow - 1) * .5), out, t))
    for (p0, n0, _), (p1, n1, _) in zip(rings, rings[1:]):
        for s in range(sides):
            m.face([p0[s], p0[s + 1], p1[s + 1], p1[s]], [n0[s], n0[s + 1], n1[s + 1], n1[s]])
    if caps:
        m.face(list(rings[0][0][:-1]), -rings[0][2])
        m.face(list(rings[-1][0][:-1]), rings[-1][2])

    def shape(p):
        d = np.full(len(p), 9.)
        for a, b in zip(pts, pts[1:]):
            e = b - a
            h = np.clip((p - a) @ e / (e @ e), 0, 1)
            d = np.minimum(d, np.linalg.norm(p - a - h[:, None] * e, axis=1) - r)
        return d
    return Part(m, shape, (0, 0, 0), (0, 0, 0), colour, **look)


def blob(at, size, colour, sides=8, rows=5, turn=(0, 0, 0), lump=0., seed=0, flat=False, **look):
    """An egg, or with `lump` a rock."""
    s = np.array(size, float)
    m = Mesh()

    def spot(i, r):
        up, a = np.pi * r / rows - np.pi / 2, 2 * np.pi * i / sides
        u = np.array([np.sin(a) * np.cos(up), np.sin(up), np.cos(a) * np.cos(up)])
        u = np.where(np.abs(u) < 1e-9, 0, u)
        return u * s * (1 + lump * (noise((u * 1.7)[None].astype(np.float32), 1., seed)[0] - .5) * 2), u / s
    for r in range(rows):
        for i in range(sides):
            four = [spot(i, r), spot(i + 1, r), spot(i + 1, r + 1), spot(i, r + 1)]
            if r == 0: four.pop(1)
            if r == rows - 1: four.pop(2)
            p = [x[0] for x in four]
            n = np.array([x[1] / np.linalg.norm(x[1]) for x in four])
            if flat:
                c = np.cross(p[1] - p[0], p[2] - p[0])
                n = c / np.linalg.norm(c) * np.sign(c @ n.mean(0))
            m.face(p, n)

    def shape(p):
        u = p / s
        u = u / (np.linalg.norm(u, axis=1, keepdims=True) + 1e-9)
        k = 1 + lump * (noise((u * 1.7).astype(np.float32), 1., seed) - .5) * 2
        q = p / k[:, None]
        k0, k1 = np.linalg.norm(q / s, axis=1), np.linalg.norm(q / s ** 2, axis=1) + 1e-6
        return k0 * (k0 - 1) / k1
    return Part(m, shape, at, turn, colour, **look)
