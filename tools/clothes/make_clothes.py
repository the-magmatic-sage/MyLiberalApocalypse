#!/usr/bin/env python3
"""Sculpts every hat, pair of glasses, and back and waist item in the mall, and packs them into one GLB.

    python3 tools/clothes/make_clothes.py [item ...]     needs numpy scikit-image fast-simplification

No pictures: each corner carries its colour, and its alpha is 0 where it glows. UV.x is how rough it is,
UV.y how far it may sway. Items are sculpted in metres around the middle of the head (or the chest and
hip bones), facing +z, with the hero's left at +x.
"""
import json, struct, sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "sculpt"))
from sdf import V, box, cone, cyl, ell, rot, smin, tor

ROOT = Path(__file__).resolve().parents[2]


class Item:
    def __init__(self, tris, step=.005):
        self.tris, self.step, self.parts, self.sway = tris, step, [], None

    def add(self, colour, *shapes, k=.0, cut=(), rough=.7, glow=False, paint=None):
        """`paint(points) -> colours` overrides the colour. Shapes blend within a part, never between parts."""
        self.parts.append(dict(colour=hexed(colour), shapes=shapes, k=k, cut=cut, rough=rough, glow=glow, paint=paint))
        return self

    def part(self, g, p):
        d = g["shapes"][0](p)
        for f in g["shapes"][1:]:
            d = smin(d, f(p), g["k"])
        for c in g["cut"]:
            d = np.maximum(d, -c(p))
        return d

    def all(self, p):
        return np.stack([self.part(g, p) for g in self.parts])


def hexed(code):
    return np.array([int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def split(v, paint, levels=3):
    """Cuts faces exactly along painted lines. Returns faces of one colour each."""
    same = lambda a, b: np.abs(a - b).max(1) < .02
    done = []
    for level in range(levels + 1):
        if not len(v):
            break
        looks = [paint(v[:, i]) for i in range(3)]
        mids = [(v[:, i] + v[:, (i + 1) % 3]) / 2 for i in range(3)]
        between = [paint(m) for m in mids] + [paint(v.mean(1))]
        plain = same(looks[0], looks[1]) & same(looks[1], looks[2]) & np.all([same(looks[0], c) for c in between], axis=0)
        done.append(v[plain])
        rest = ~plain
        for i in range(3):  # Corner i has a colour of its own, and a line passes between it and the other two.
            j, k = (i + 1) % 3, (i + 2) % 3
            lone = rest & same(looks[j], looks[k]) & ~same(looks[i], looks[j]) & np.all([same(c, looks[i]) | same(c, looks[j]) for c in between], axis=0) & same(between[j], looks[j])
            if not lone.any():
                continue
            own, ends = looks[i][lone], []
            for other in (j, k):
                near, far = v[lone, i].copy(), v[lone, other].copy()
                for _ in range(10):
                    half = (near + far) / 2
                    mine = same(paint(half), own)[:, None]
                    near, far = np.where(mine, half, near), np.where(mine, far, half)
                ends.append((near + far) / 2)
            p, q, r = v[lone, i], v[lone, j], v[lone, k]
            done += [np.stack(t, 1) for t in ((p, *ends), (ends[0], q, r), (ends[0], r, ends[1]))]
            rest = rest & ~lone
        v, (a, b, c) = v[rest], [m[rest] for m in mids]
        if level < levels:
            v = np.concatenate([np.stack(t, 1) for t in ((v[:, 0], a, c), (a, v[:, 1], b), (c, b, v[:, 2]), (a, b, c))])
    return np.concatenate(done + [v])


def turned(f, e, at=(0, 0, 0)):
    """The shape turned by these degrees and then moved."""
    R, t = rot(e), V(*at)
    return lambda p: f((p - t) @ R)


def mirror(f):
    return lambda p: f(np.abs(p) * V(1, 0, 0) + p * V(0, 1, 1))


def lathe(points, r=.004, squash=1.0):
    """A rod that follows (radius, height) points, turned around the upright axis. squash < 1 is narrower in x."""
    pts = [np.array(q, np.float32) for q in points]
    def f(p):
        q = np.stack([np.hypot(p[:, 0] / squash, p[:, 2]), p[:, 1]], 1)
        d = np.full(len(p), 9., np.float32)
        for a, b in zip(pts, pts[1:]):
            ba = b - a
            h = np.clip((q - a) @ ba / (ba @ ba), 0, 1)
            d = np.minimum(d, np.linalg.norm(q - a - h[:, None] * ba, axis=1))
        return d - r
    return f


def plate(inside, depth, z=0.):
    """A flat cutout: `inside(x, y)` is a distance in the picture plane, `depth` its thickness."""
    def f(p):
        a, b = inside(p[:, 0], p[:, 1]), np.abs(p[:, 2] - z) - depth / 2
        return np.minimum(np.maximum(a, b), 0) + np.hypot(np.maximum(a, 0), np.maximum(b, 0)) - .002
    return f


def polygon(points):
    v = np.array(points, np.float32)
    def f(x, y):
        p = np.stack([x, y], 1)
        d, s = np.full(len(p), 9., np.float32), np.ones(len(p), np.float32)
        for a, b in zip(v, np.roll(v, 1, 0)):
            e, w = b - a, p - a
            d = np.minimum(d, np.linalg.norm(w - e * np.clip(w @ e / (e @ e), 0, 1)[:, None], axis=1))
            c = np.stack([p[:, 1] >= a[1], p[:, 1] < b[1], e[0] * w[:, 1] > e[1] * w[:, 0]])
            s = np.where(c.all(0) | (~c).all(0), -s, s)
        return d * s
    return f


def star(n, outer, inner, at=(0, 0), spin=90.):
    a = np.radians(spin) + np.arange(2 * n) * np.pi / n
    r = np.where(np.arange(2 * n) % 2 == 0, outer, inner)
    return polygon(np.stack([at[0] + r * np.cos(a), at[1] + r * np.sin(a)], 1))


def curved(f, radius, about=0.):
    """Bends a flat front piece back around the head, so glasses follow the face."""
    def g(p):
        q = p.copy()
        q[:, 2] = p[:, 2] + (p[:, 0] ** 2) / (2 * radius)
        return f(q)
    return g


# --- Head. The skull is about 0.115 wide to each side, 0.13 high and 0.14 deep. y = 0.055 is the hat line.

def cowboy_hat():
    it = Item(2600)
    def brim(p):
        r = np.hypot(p[:, 0] / .92, p[:, 2] / 1.1)
        lift = .62 * np.maximum(np.abs(p[:, 0]) - .09, 0) ** 1.25 - .03 * np.maximum(np.abs(p[:, 2]) - .1, 0) / .1
        edge = r - .235
        y = np.abs(p[:, 1] - .062 - lift) - .004
        return (np.minimum(np.maximum(edge, y), 0) + np.hypot(np.maximum(edge, 0), np.maximum(y, 0)) - .004) * .7
    crown = lambda p: smin(ell((0, .07, 0), (.128, .05, .15))(p), cone((0, .08, 0), (0, .155, 0), .125, .1)(p) * .9, .03)
    it.add("a8682f", brim, rough=.85)
    it.add("b87636", crown, cut=[ell((0, .285, .02), (.03, .07, .13)), mirror(ell((.16, .25, .06), (.06, .06, .07)))], rough=.85)
    it.add("3a1d12", lathe([(.149, .07), (.144, .092)], .008, .865), rough=.5)
    it.add("ffd23c", ell((0, .084, .156), (.018, .02, .009)), rough=.25)
    return it


def traffic_cone():
    it = Item(1700)
    wide = lambda y: np.interp(y, [.075, .365], [.135, .02])
    it.add("ff6a13", lathe([(.02, .365), (.135, .075)], .01), lathe([(0, .368), (.02, .368)], .008), rough=.55)
    for low, high in ((.15, .215), (.262, .3)):
        it.add("f6f2e6", lathe([(wide(low), low), (wide(high), high)], .0125), rough=.3)
    it.add("ff6a13", box((0, .062, 0), (.34, .022, .34), rd=.01), cut=[cyl((0, 0, 0), (0, .09, 0), .12)], rough=.6)
    it.add("2a2622", box((0, .047, 0), (.35, .012, .35), rd=.005), cut=[cyl((0, 0, 0), (0, .09, 0), .125)], rough=.9)
    return it


def foil_hat():
    it = Item(1500, .0045)
    rng = np.random.default_rng(4)
    ways = rng.normal(size=(34, 3)); ways /= np.linalg.norm(ways, axis=1)[:, None]
    far = rng.uniform(.93, 1.02, 34)
    def crumple(p):  # Flat facets cut from a bell, like pressed foil
        bell = lambda q: np.hypot(q[:, 0], q[:, 2]) - np.interp(q[:, 1], [.03, .06, .12, .2, .27], [.16, .14, .125, .07, .012])
        facets = ((p * V(1, .9, 1)) @ ways.T - far * .15).max(1)
        return np.maximum(bell(p) * .8, np.maximum(facets, .045 - p[:, 1] + .006 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9)) - .02) + .0025 * np.sin(p[:, 0] * 90) * np.sin(p[:, 1] * 70 + 2) * np.sin(p[:, 2] * 80)
    it.add("aab2bf", crumple, rough=.3)
    it.add("c9ced8", cone((0, .15, 0), (.012, .31, -.006), .016, .006), ell((.012, .315, -.006), (.014, .014, .014)), rough=.2)
    it.add("ff3a2a", ell((.012, .333, -.006), (.011, .011, .011)), rough=.3, glow=True)
    return it


def gold_crown():
    it = Item(2400, .0045)
    def band(p):
        a = np.arctan2(p[:, 0], p[:, 2]); r = np.hypot(p[:, 0] / .9, p[:, 2])
        top = .125 + .075 * np.abs(((a / (2 * np.pi) * 7) % 1) * 2 - 1) ** 1.3
        d = np.maximum(np.maximum(np.abs(r - .142 - .12 * np.maximum(p[:, 1] - .08, 0)) - .006, p[:, 1] - top), .055 - p[:, 1])
        return d * .6
    it.add("ffc428", band, lathe([(.146, .062), (.146, .066)], .01, .9), rough=.22)
    for i in range(7):
        a = 2 * np.pi * (i + .5 + .0) / 7
        tip = a + np.pi / 7
        it.add(("e0301e", "35b6ff", "4ee08a")[i % 3], ell((.136 * np.sin(a), .094, .152 * np.cos(a)), (.015, .018, .015)), rough=.1)
        it.add("fff0b0", ell((.148 * np.sin(tip), .206, .164 * np.cos(tip)), (.0125, .0125, .0125)), rough=.2)
    it.add("a3122c", ell((0, .07, 0), (.118, .08, .13)), rough=.95)
    return it


def propeller_cap():
    it = Item(2000)
    def slices(p):
        a = np.arctan2(p[:, 0], p[:, 2]) / (2 * np.pi) * 6
        return np.stack([hexed(c) for c in ("e0301e", "ffc81f", "2f7fe0", "3fbf5a", "ffc81f", "2f7fe0")])[np.floor(a + .5).astype(int) % 6]
    it.add("e0301e", ell((0, .045, -.002), (.13, .125, .15)), cut=[box((0, -.06, 0), (.5, .2, .5))], paint=slices, rough=.85)
    peak = lambda p: np.maximum(ell((0, .05, .17), (.105, .1, .11))(p), np.abs(p[:, 1] - .05 + .9 * np.maximum(p[:, 2] - .12, 0) ** 1.4) - .005)
    it.add("2f7fe0", peak, rough=.7)
    it.add("f6f2e6", cyl((0, .16, 0), (0, .205, 0), .006), ell((0, .172, 0), (.018, .01, .018)), rough=.4)
    for s in (1, -1):
        blade = box((0, 0, 0), (.13, .006, .036), rd=.003)
        it.add("ff73b8" if s > 0 else "ffc81f", turned(blade, (22 * s, 25, 0), (.065 * s * np.cos(np.radians(25)), .2, -.065 * s * np.sin(np.radians(25)))), rough=.35)
    it.add("e0301e", ell((0, .208, 0), (.014, .012, .014)), rough=.3)
    return it


# --- Face. Eyes are at y = -0.012, 0.042 to each side, and the front of the face at z = 0.1 there. Glasses sit at 0.125.

FRONT = .123


def arms(it, colour, y=.0, r=.004):
    it.add(colour, mirror(cone((.086, y, FRONT - .016), (.113, y - .002, .05), r, r)), mirror(cone((.113, y - .002, .05), (.114, y - .02, -.03), r, r)), rough=.4)


def aviators():
    it = Item(1500, .0035)
    drop = lambda x, y: (np.hypot((np.abs(x) - .047 - .12 * (y + .014)) / .042, (y + .014) / .036) - 1) * .036
    def shine(p):
        return np.stack([np.interp(p[:, 1], [-.045, .012], [a, b]) for a, b in zip(hexed("ffb347"), hexed("26344f"))], 1)
    it.add("26344f", curved(plate(drop, .004, FRONT), .2), rough=.08, paint=shine)
    it.add("f2c14a", curved(plate(lambda x, y: np.abs(drop(x, y)) - .0022, .007, FRONT), .2), rough=.2)
    it.add("f2c14a", cone((-.014, .004, FRONT), (.014, .004, FRONT), .0025, .0025), cone((-.02, -.008, FRONT), (.02, -.008, FRONT), .0025, .0025), rough=.2)
    arms(it, "f2c14a", .0, .003)
    return it


def pixel_shades():
    it = Item(700, .004)
    rows = ["111111111111111", ".111111.111111.", "..1111...1111..", "...11.....11..."]
    white = {(1, 2), (1, 3), (2, 3), (2, 4), (1, 9), (1, 10), (2, 10), (2, 11)}
    px = .0158
    dark, light = [], []
    for r, row in enumerate(rows):
        for c, on in enumerate(row):
            if on == "1":
                (light if (r, c) in white else dark).append(box(((c - 7) * px, .012 - r * px, FRONT + .004), (px + .0008, px + .0008, .016), rd=.0012))
    it.add("0b0b0d", *dark, rough=.25)
    it.add("f4f4f4", *light, rough=.3)
    it.add("0b0b0d", mirror(box((.117, .012, .05), (.0158, .0158, .14), rd=.001)), rough=.3)
    return it


def star_glasses():
    it = Item(1900, .0035)
    both = lambda f: lambda x, y: f(np.abs(x), y)
    shape = both(star(5, .052, .027, (.05, -.006)))
    it.add("ff3d8b", curved(plate(lambda x, y: np.abs(shape(x, y)) - .0045, .01, FRONT + .002), .3), rough=.25)
    it.add("ffd94a", curved(plate(shape, .003, FRONT + .001), .3), rough=.1)
    it.add("ff3d8b", cone((-.016, 0, FRONT), (.016, 0, FRONT), .004, .004), rough=.25)
    arms(it, "ff3d8b", .004)
    return it


def disguise():
    it = Item(2600, .0035)
    ring = lambda x, y: np.abs(np.hypot((np.abs(x) - .041) / 1.1, y + .012) - .031) - .0035
    it.add("111013", curved(plate(ring, .008, FRONT + .002), .3), cone((-.01, -.006, FRONT + .004), (.01, -.006, FRONT + .004), .004, .004), rough=.3)
    it.add("f0b08c", ell((0, -.028, FRONT + .02), (.021, .034, .028)), ell((0, -.045, FRONT + .034), (.025, .02, .024)), mirror(ell((.018, -.048, FRONT + .022), (.013, .012, .014))), k=.012, rough=.55)
    hair = lambda p: .0025 * np.sin(p[:, 0] * 420 + p[:, 1] * 160)
    stache = mirror(cone((.006, -.074, FRONT + .018), (.056, -.088, FRONT - .012), .016, .005))
    it.add("1c1310", lambda p: (stache(p) + hair(p)) * .8, rough=.9)
    brow = mirror(cone((.018, .032, FRONT + .008), (.068, .04, FRONT - .012), .0105, .005))
    it.add("1c1310", lambda p: (brow(p) + hair(p)) * .8, rough=.9)
    arms(it, "111013")
    return it


# --- Back. Around the chest bone: the back surface of the body is at z = -0.17, the shoulders at y = 0.2.

BACK = -.185


def straps(it, colour, r=.011):
    path = [(.13, -.16, -.15), (.15, .06, -.19), (.145, .2, -.1), (.14, .225, .0), (.135, .15, .135), (.15, .0, .185), (.19, -.14, .1)]
    for a, b in zip(path, path[1:]):
        it.add(colour, mirror(cone(a, b, r, r)), rough=.9)


def fizz_pack():
    it = Item(3600, .006)
    for s, liquid, label in ((1, "e0301e", "f6f2e6"), (-1, "3fbf5a", "ffc81f")):
        x = .088 * s
        bottle = lathe([(.0, .17), (.02, .17), (.028, .14), (.07, .07), (.074, -.14), (.06, -.17), (0, -.17)], .008)
        solid = lambda p, f=bottle: np.minimum(f(p), np.where((p[:, 1] < .15) & (p[:, 1] > -.17), np.hypot(p[:, 0], p[:, 2]) - np.interp(p[:, 1], [-.14, .07, .14, .17], [.074, .07, .028, .02]), 9))
        it.add(liquid, turned(lambda p, f=solid: f(p), (0, 0, 180), (x, -.01, BACK - .078)), rough=.12)
        it.add(label, turned(lathe([(.079, -.05), (.079, .045)], .004), (0, 0, 180), (x, -.01, BACK - .078)), rough=.6)
        it.add("f6f2e6", cyl((x, -.18, BACK - .078), (x, -.215, BACK - .078), .03, .004), rough=.4)
        it.add("8d949e", turned(lathe([(.028, 0), (.05, -.055)], .005), (0, 0, 0), (x, -.2, BACK - .078)), rough=.3)
        it.add("ffb020", cone((x, -.22, BACK - .078), (x, -.3, BACK - .085), .032, .008), rough=.5, glow=True)
    it.add("c9cdd3", box((0, .05, BACK - .078), (.32, .03, .1), rd=.01), box((0, -.11, BACK - .078), (.32, .03, .1), rd=.01), rough=.9)
    it.add("3a3a42", box((0, -.03, BACK - .01), (.2, .26, .03), rd=.012), rough=.8)
    straps(it, "3a3a42")
    return it


def cardboard_wings():
    it = Item(2600, .005)
    outline = [(.02, .1), (.1, .23), (.24, .34), (.4, .38), (.52, .33), (.5, .25), (.47, .2), (.46, .12), (.4, .1), (.37, .02), (.3, .02), (.26, -.06), (.2, -.04), (.14, -.1), (.02, -.08)]
    # Three layers of feathers, each cut from a smaller box.
    for size, lift, colour in ((1., 0., "d6a565"), (.74, .015, "b98444"), (.48, .03, "e3bb82")):
        flat = plate(lambda x, y, k=size: polygon(np.array(outline) * k + [(1 - k) * .03, (1 - k) * .13])(np.abs(x), y), .011, 0)
        it.add(colour, lambda p, f=flat, up=lift: f(np.stack([p[:, 0], p[:, 1], p[:, 2] - (BACK - .02 - up) + .28 * np.abs(p[:, 0])], 1)) * .9, rough=.95)
    it.add("c9cdd3", *[turned(box((0, 0, 0), (.16, .04, .006), rd=.002), (0, 0, e), (0, y, BACK - .035)) for e, y in ((35, .03), (-30, .02))], rough=.5)
    straps(it, "c9a06a", .008)
    return it


def bear_pack():
    it = Item(3600, .006)
    fuzz = lambda f: lambda p: f(p) + .0022 * np.sin(p[:, 0] * 210) * np.sin(p[:, 1] * 190) * np.sin(p[:, 2] * 230)
    z = BACK - .085
    it.add("b5793f", fuzz(ell((0, -.07, z), (.115, .125, .092))), fuzz(ell((0, .13, z), (.108, .098, .09))), mirror(ell((.085, .2, z + .01), (.04, .04, .024))),
           mirror(cone((.1, .0, z), (.165, -.07, z - .02), .038, .034)), mirror(cone((.06, -.16, z - .02), (.085, -.18, z - .09), .046, .042)), k=.02, rough=.97)
    it.add("e8c48f", ell((0, -.07, z - .062), (.075, .088, .045)), ell((0, .105, z - .078), (.045, .036, .036)), mirror(ell((.086, .2, z - .012), (.023, .023, .012))), mirror(ell((.086, -.181, z - .13), (.028, .03, .008))), rough=.95)
    it.add("17130f", mirror(ell((.04, .15, z - .082), (.013, .015, .01))), ell((0, .122, z - .112), (.016, .011, .009)), rough=.12)
    it.add("e0301e", mirror(ell((.035, .03, z - .09), (.036, .024, .016), (0, 0, 15))), ell((0, .03, z - .096), (.014, .014, .014)), rough=.6)
    straps(it, "8a5a2e")
    return it


def cape():
    it = Item(2600, .007)
    def sheet(p):
        t = np.clip((.21 - p[:, 1]) / .78, 0, 1)
        wide = .17 + .17 * t
        fold = .02 * t * np.cos(p[:, 0] * 34) + .1 * t ** 1.5
        d = np.abs(p[:, 2] - (BACK - .022) + fold - .35 * np.maximum(np.abs(p[:, 0]) - .1, 0) * (1 - t)) - .0065
        d = np.maximum(d, np.abs(p[:, 0]) - wide)
        return np.maximum(d, np.maximum(p[:, 1] - .215, -.57 + .012 * np.cos(p[:, 0] * 34) - p[:, 1])) * .8
    def colours(p):
        t = (.21 - p[:, 1]) / .78
        edge = (np.abs(np.abs(p[:, 0]) - .17 - .17 * t) < .018) | (p[:, 1] < -.545)
        inner = p[:, 2] > BACK - .022 - (.02 * t * np.cos(p[:, 0] * 34) + .1 * np.clip(t, 0, 1) ** 1.5) + .35 * np.maximum(np.abs(p[:, 0]) - .1, 0) * (1 - t)
        return np.where(edge[:, None], hexed("ffc428"), np.where(inner[:, None], hexed("6e0f24"), hexed("c81e36")))
    it.add("c81e36", sheet, paint=colours, rough=.8)
    it.add("ffc428", mirror(ell((.14, .205, .06), (.026, .026, .014))), rough=.22)
    for a, b in zip([(.14, .2, .06), (.08, .165, .15), (.0, .15, .175)], [(.08, .165, .15), (.0, .15, .175)]):
        it.add("ffc428", mirror(cone(a, b, .006, .006)), rough=.22)
    it.add("c81e36", mirror(cone((.15, .2, BACK + .03), (.145, .222, .05), .016, .012)), rough=.8)
    it.sway = lambda p: np.clip((.12 - p[:, 1]) / .7, 0, 1) ** 1.4
    return it


# --- Waist. Around the hips bone: the belt is at y = 0.04, the body 0.22 wide to each side and 0.17 deep.

def duck_float():
    it = Item(3600, .007)
    it.add("ffd21f", tor((0, .02, 0), .315, .085, sq=(1, .92)), rough=.18)
    it.add("ffd21f", cone((0, .07, .3), (0, .2, .34), .062, .05), ell((0, .265, .36), (.078, .074, .082)), k=.04, rough=.18)
    it.add("ff7a1a", ell((0, .25, .445), (.04, .014, .038)), ell((0, .232, .435), (.032, .01, .03)), k=.006, rough=.25)
    it.add("17130f", mirror(ell((.05, .288, .412), (.013, .017, .013))), rough=.1)
    it.add("ffffff", mirror(ell((.05, .295, .424), (.005, .005, .004))), rough=.2)
    it.add("ffe680", mirror(ell((.37, .05, -.04), (.035, .055, .12), (18, 0, -14))), rough=.2)
    it.add("ffd21f", cone((0, .07, -.33), (0, .16, -.42), .05, .016), rough=.18)
    return it


def champion_belt():
    it = Item(3000, .005)
    it.add("1b1713", lathe([(.232, .015), (.232, .07)], .009, 1.12), rough=.55)
    front = lambda f: curved(f, .16)
    z = .236
    it.add("ffc428", front(plate(lambda x, y: (np.hypot(x / .1, (y - .042) / .082) - 1) * .08, .018, z)), rough=.2)
    it.add("ffe79a", front(plate(lambda x, y: np.abs((np.hypot(x / .088, (y - .042) / .07) - 1) * .07) - .004, .026, z)), rough=.2)
    it.add("e0301e", front(plate(star(5, .05, .022, (0, .042)), .026, z)), rough=.15)
    it.add("ffc428", *[mirror(turned(plate(lambda x, y: (np.hypot(x / .036, (y - .042) / .046) - 1) * .036, .016, 0), (0, a, 0), (q[0], 0, q[1]))) for a, q in ((58, (.205, .142)),)], rough=.2)
    it.add("35b6ff", mirror(turned(ell((0, .042, .01), (.014, .014, .01)), (0, 58, 0), (.205, 0, .142))), rough=.1)
    return it


ITEMS = [cowboy_hat, traffic_cone, foil_hat, gold_crown, propeller_cap, aviators, pixel_shades, star_glasses, disguise,
         fizz_pack, cardboard_wings, bear_pack, cape, duck_float, champion_belt]


def build(item):
    import fast_simplification
    from skimage.measure import marching_cubes
    lo, hi, rough = V(-.62, -.66, -.62), V(.62, .5, .62), .02
    def grid(lo, hi, step):
        axes = [np.arange(a, b + step, step, dtype=np.float32) for a, b in zip(lo, hi)]
        shape = [len(a) for a in axes]
        p = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
        d = np.concatenate([item.all(c).min(0) for c in np.array_split(p, max(1, len(p) // 400000))])
        return p, d.reshape(shape), axes
    p, d, _ = grid(lo, hi, rough)
    near = p[d.ravel() < rough * 1.2]
    lo, hi = near.min(0) - rough, near.max(0) + rough
    _, d, axes = grid(lo, hi, item.step)
    v, f, _, _ = marching_cubes(d, 0., spacing=(item.step,) * 3)
    v = (v + lo).astype(np.float32)
    f = f[:, ::-1]
    if len(f) > item.tris:
        v, f = fast_simplification.simplify(v, f.astype(np.int32), target_count=item.tris, agg=3)
    v = v.astype(np.float32)
    # Each face belongs to one part, so colours meet in a hard line.
    def slope(fn, p, e=.0015):
        g = np.stack([fn(p + e * V(*k)) - fn(p - e * V(*k)) for k in np.eye(3)], 1)
        return g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)
    for _ in range(2):
        v = v - slope(lambda q: item.all(q).min(0), v) * np.clip(item.all(v).min(0), -.004, .004)[:, None]
    middle = v[f].mean(1)
    side = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    flip = (side * slope(lambda q: item.all(q).min(0), middle)).sum(1).sum() < 0
    if flip:
        f = f[:, ::-1]
    owner = item.all(middle).argmin(0)
    out = dict(p=[], n=[], c=[], uv=[], i=[])
    count = 0
    for o in np.unique(owner):
        g = item.parts[o]
        faces = f[owner == o]
        if g["paint"] is not None:
            smooth = g["paint"].__name__ == "shine"
            tris = v[faces] if smooth else split(v[faces], g["paint"])
            corner = tris.reshape(-1, 3)
            normal = slope(lambda q: item.part(g, q), corner)
            colour = g["paint"](corner) if smooth else np.repeat(g["paint"](tris.mean(1)), 3, 0)
            _, first, index = np.unique(np.round(np.c_[corner, colour] * 5000), axis=0, return_index=True, return_inverse=True)
            corner, normal, colour = corner[first], normal[first], colour[first]
        else:
            used, index = np.unique(faces, return_inverse=True)
            corner, normal = v[used], slope(lambda q: item.part(g, q), v[used])
            colour = np.repeat(g["colour"][None], len(corner), 0)
        ao = sum(np.clip(item.all(corner + normal * h).min(0) / h, 0, 1) * w for h, w in ((.012, .3), (.03, .4), (.06, .3)))
        shade = colour * (1 if g["glow"] else (.68 + .32 * ao)[:, None])
        sway = item.sway(corner) if item.sway else np.zeros(len(corner))
        out["p"].append(corner); out["n"].append(normal)
        out["c"].append(np.c_[shade, np.full(len(corner), 0. if g["glow"] else 1.)])
        out["uv"].append(np.c_[np.full(len(corner), g["rough"]), sway]); out["i"].append(index.reshape(-1) + count)
        count += len(corner)
    return {k: np.concatenate(a).astype(np.uint32 if k == "i" else np.float32) for k, a in out.items()}


def write(meshes, path):
    views, accs, blob, nodes, parts = [], [], b"", [], []
    def put(a, kind, target):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=target))
        acc = dict(bufferView=len(views) - 1, componentType=5125 if a.dtype == np.uint32 else 5126, count=len(a), type=kind)
        if target == 34962 and kind == "VEC3":
            acc.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        accs.append(acc); blob += a.tobytes()
        return len(accs) - 1
    for name, m in meshes.items():
        at = dict(POSITION=put(m["p"], "VEC3", 34962), NORMAL=put(m["n"], "VEC3", 34962), COLOR_0=put(m["c"], "VEC4", 34962), TEXCOORD_0=put(m["uv"], "VEC2", 34962))
        parts.append(dict(name=name, primitives=[dict(attributes=at, indices=put(m["i"], "SCALAR", 34963))]))
        nodes.append(dict(name=name, mesh=len(parts) - 1))
    head = dict(asset=dict(version="2.0", generator="tools/clothes/make_clothes.py"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=parts, accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    text = json.dumps(head, separators=(",", ":")).encode(); text += b" " * (-len(text) % 4); blob += b"\0" * (-len(blob) % 4)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)


if __name__ == "__main__":
    made = {}
    for make in ITEMS:
        made[make.__name__] = build(make())
        print(make.__name__, len(made[make.__name__]["i"]) // 3, "faces", flush=True)
    write(made, ROOT / "assets/clothes/clothes.glb")
