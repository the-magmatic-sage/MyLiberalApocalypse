"""Builds every prop into assets/models/: props.glb, props_colour.png and props_bumps.png.

    python3 tools/props/make_props.py                        all of them, about 20 seconds
    python3 tools/props/make_props.py tv keg --out /tmp/a.glb    only these, in one file that opens anywhere

The shapes and sizes follow the Sketchfab packs credited in CREDITS_AND_DISCLOSURES.md. Each was rebuilt here:
chunkier, lighter, in the game's colours, with our own paint and lettering. None of the packs' pictures are used.
Metres, y up, standing on 0, front towards +z.
"""
import sys
from multiprocessing import Pool
import numpy as np
from solid import V, blob, box, disc, fbm, lathe, noise, prism, rgb, tube
from PIL import Image, ImageDraw, ImageFont
from bake import bake, pack, write

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
YELLOW, INK, CREAM, TEAL, WOOD, STEEL = "f2b632", "2c2a33", "efe3c6", "3d8f92", "a97b4d", "8f99a3"
RUST, CONCRETE, PLUM, NAVY = "9a5a34", "b9b0a2", "7a4a78", "33465c"


def spread(a, b, n): return [a + (b - a) * i / (n - 1) for i in range(n)]


# ---- paint ----
def mix(c, other, m): return c * (1 - m[:, None]) + rgb(other) * m[:, None]


def rusty(amount=.5, colour=RUST, size=3.):
    return lambda p, c: mix(c, colour, np.clip((fbm(p, size, 4) - 1 + amount) * 9, 0, 1) * .85)


def grain(axis=0, strength=.35, size=26.):
    k = np.full(3, size, np.float32); k[axis] = size * .09
    return lambda p, c: c * (1 - strength * .5 + strength * noise(p * k, 1., 3) )[:, None] * np.where(noise(p * k * .45, 1., 8) > .74, .72, 1.)[:, None]


def both(*pats):
    def go(p, c):
        for f in pats: c = f(p, c)
        return c
    return go


def stripes(colour, width=.17, lean=1., axis=0):
    return lambda p, c: mix(c, colour, (((p[:, axis] + lean * p[:, 1]) / width) % 2 < 1).astype(float))


def bands(colour, *rows): return lambda p, c: mix(c, colour, np.any([(p[:, 1] > a) & (p[:, 1] < b) for a, b in rows], 0).astype(float))


def letters(text, colour, at, right, up, width, out=None, fade=.25, art=None):
    """Stencils text (or a drawing) onto a surface. `at` is the middle, `width` in metres."""
    rows = text.split("\n")
    if art is None:
        font = ImageFont.truetype(FONT, 90)
        wide = max(int(font.getlength(r)) for r in rows) + 8
        img = Image.new("L", (wide, 100 * len(rows)))
        for i, r in enumerate(rows):
            ImageDraw.Draw(img).text(((wide - font.getlength(r)) / 2, i * 100 - 6), r, 255, font)
    else:
        img = Image.new("L", (400, 400)); art(ImageDraw.Draw(img))
    a = np.asarray(img, float) / 255
    at, right, up = V(*at), V(*right), V(*up)
    out = np.cross(right, up) if out is None else V(*out)

    def go(p, c):
        q = p - at
        x, y = (q @ right / width + .5) * a.shape[1], (.5 * a.shape[0] / a.shape[1] - q @ up / width) * a.shape[1]
        ok = (x >= 0) & (y >= 0) & (x < a.shape[1] - 1) & (y < a.shape[0] - 1) & (np.abs(q @ out) < .09)
        m = np.zeros(len(p)); m[ok] = a[y[ok].astype(int), x[ok].astype(int)]
        return mix(c, colour, m * np.where(fbm(p, 13., 6) > 1 - fade * 1.3, .25, 1.))
    return go


def front(text, colour, at, width, **k): return letters(text, colour, at, (1, 0, 0), (0, 1, 0), width, **k)
def top(text, colour, at, width, **k): return letters(text, colour, at, (1, 0, 0), (0, 0, -1), width, **k)


# ---- fences (after Erroratten, "Old | Street | Fences | Pack") ----
def barricade():
    parts = []
    for x in (-.95, .95):
        for s in (1, -1):
            parts.append(box((x, .55, s * .2), (.09, 1.14, .07), STEEL, (-s * 17, 0, 0), wear=.7, under=RUST))
        parts.append(box((x, 1.1, 0), (.13, .1, .16), STEEL, wear=.7, under=RUST))
    for y, z in ((.88, .165), (.56, .262)):
        paint = stripes(INK)
        parts.append(box((0, y, z), (2.25, .25, .055), YELLOW, (-17, 0, 0), .012, pat=paint, under=WOOD, wear=.9))
    parts.append(box((0, .3, -.33), (2.1, .2, .05), WOOD, (17, 0, 0), pat=grain()))
    parts.append(box((0, .8, -.18), (2.1, .2, .05), WOOD, (17, 0, 0), pat=grain()))
    for x in (-.95, .95):
        parts.append(disc((x, 1.14, 0), .075, .06, INK, 8))
        parts.append(lathe((x, 1.2, 0), [(.085, 0), (.085, .1), (.05, .16), (0, .17)], "ff9a2e", 8, glow=1))
    return parts, 256, {}


def frame(w, h, r, colour, **k): return tube([(-w, .12, 0), (-w, h - .16, 0), (-w + .16, h, 0), (w - .16, h, 0), (w, h - .16, 0), (w, .12, 0)], r, colour, 7, caps=False, **k)


def rails():
    look = dict(pat=rusty(.42), wear=.6, under=RUST)
    parts = [frame(1.1, 1.15, .042, "c9ced0", **look), tube([(-1.1, .26, 0), (1.1, .26, 0)], .032, "c9ced0", 6, False, **look)]
    for x in spread(-.9, .9, 8):
        parts.append(tube([(x, .27, 0), (x, 1.13, 0)], .021, "c9ced0", 5, False, **look))
    for x in (-1.1, 1.1):
        parts += [box((x, .03, 0), (.12, .05, .74), STEEL, wear=.7, under=RUST), box((x, .1, 0), (.07, .12, .16), STEEL)]
    parts.append(box((.1, .74, .05), (1.0, .42, .03), CREAM, (0, 0, -3), pat=front("QUEUE HERE\nFOR FREEDOM", INK, (.1, .74, .06), .86), under=STEEL))
    return parts, 256, {}


def sheet_fence():
    ribs = lambda p: .016 * np.sin(p[:, 0] * 42)
    look = dict(wear=.7, under=RUST, pat=rusty(.4))
    parts = [frame(1.1, 1.25, .042, STEEL, **look), tube([(-1.1, .24, 0), (1.1, .24, 0)], .035, STEEL, 6, False, **look),
             box((0, .74, 0), (2.14, .96, .035), TEAL, bump=ribs, pat=both(rusty(.47), front("COMPLY\nQUIETLY", CREAM, (0, .76, .02), 1.3, fade=.24)), rough=.5, wear=.8, under=RUST)]
    for x in (-1.1, 1.1):
        parts += [box((x, .03, 0), (.12, .05, .74), STEEL, wear=.7, under=RUST), box((x, .1, 0), (.07, .12, .16), STEEL)]
    return parts, 256, {"warp": lambda p: p + np.stack([0 * p[:, 0], 0 * p[:, 0], .05 * np.sin(p[:, 0] * 2.6) * p[:, 1] ** 2], 1)}


# ---- outdoors (after sam, "Post-Apocalyptic objects") ----
def gas_bottle():
    body = lathe((0, 0, 0), [(.2, .0), (.25, .06), (.27, .14), (.27, .78), (.24, .9), (.16, .98), (.09, 1.0)], CREAM, 12, rough=.4, wear=.8, under=RUST,
                 pat=both(rusty(.38), bands(TEAL, (.3, .62)), front("PROPANE", CREAM, (0, .46, .27), .34, fade=.05)))
    return [body, disc((0, 0, 0), .22, .06, INK), lathe((0, .98, 0), [(.07, 0), (.07, .08), (.045, .1), (.045, .17), (0, .17)], "c99a3c", 8, rough=.35),
            box((0, 1.2, 0), (.2, .05, .05), "b5483c", (0, 30, 0), .012),
            tube([(.17, .93, 0), (.17, 1.13, 0), (.12, 1.17, .12), (-.12, 1.17, .12), (-.17, 1.13, 0), (-.17, .93, 0)], .022, STEEL, 5, False, wear=.8, under=RUST)], 256, {}


def skip():
    look = dict(wear=.8, under=RUST, rough=.6)
    side = [(-1.2, .16), (1.2, .16), (1.45, 1.2), (-1.45, 1.2)]
    parts = [prism((0, 0, 0), side, 1.5, TEAL, pat=both(rusty(.42), front("FREE SPEECH DROP-OFF", CREAM, (0, .72, .75), 1.9)), **look)]
    for z in (-.77, .77):
        parts.append(box((0, 1.2, z), (3.0, .12, .12), TEAL, pat=rusty(.5), **look))
        for x in (-1.02, 1.02):
            parts.append(box((x, .66, z), (.1, 1.0, .09), TEAL, (0, 0, -6 * np.sign(x)), pat=rusty(.5), **look))
    for x in (-1.46, 1.46):
        parts += [box((x, 1.2, 0), (.12, .12, 1.64), TEAL, pat=rusty(.5), **look), disc((x * .8, 0, .5), .1, .18, INK, 8), disc((x * .8, 0, -.5), .1, .18, INK, 8)]
    parts.append(blob((0, 1.14, 0), (1.35, .24, .7), "8f8375", 10, 4, lump=.35, seed=4, flat=True))
    parts += [box((-.6, 1.36, .1), (.62, .1, .5), WOOD, (14, 30, 18), pat=grain()), box((.5, 1.4, -.15), (1.3, .09, .16), WOOD, (4, 35, 12), pat=grain()),
              box((.25, 1.36, .3), (.4, .3, .34), "c79a63", (12, 20, 8)), blob((.95, 1.36, .1), (.3, .28, .28), INK, 8, 5, lump=.2, rough=.35),
              blob((-1.05, 1.32, -.25), (.28, .26, .26), INK, 8, 5, lump=.2, seed=3, rough=.35)]
    return parts, 512, {}


def rubble():
    parts = [blob((0, .0, 0), (1.05, .3, .9), "94877a", 11, 4, lump=.3, seed=2, flat=True)]
    for i, (x, z, s, a) in enumerate([(-.45, .2, .3, 20), (.35, -.25, .36, 50), (.1, .4, .2, 70), (-.25, -.45, .24, 110), (.68, .25, .2, 35), (-.75, -.1, .17, 5)]):
        parts.append(blob((x, .22, z), (s, s * .62, s * .8), CONCRETE, 6, 4, (8 * i, a, 12), .45, i + 5, True))
    parts.append(box((.1, .38, 0), (.95, .13, .55), CONCRETE, (10, 24, 15), .02, under="d6cfc2"))
    for x, z, a in ((.42, .1, .25), (.3, -.05, .1)):
        parts.append(tube([(x, .4, z), (x + .18, .66, z + a), (x + .34, .72, z + a * 1.6)], .016, RUST, 5))
    for i, (x, z, a) in enumerate([(-.3, .62, 20), (-.72, .42, 75), (.62, .55, -30), (.85, -.3, 50), (-.5, .05, 10)]):
        parts.append(box((x, .09 if i < 4 else .36, z), (.27, .1, .13), "b0654a", (6 * i, a, 9), pat=rusty(.3, "d8cdb4"), under="d8a98c"))
    return parts, 256, {}


def crossing_sign():
    def man(d):  # our own walker, late for a meeting about walking
        d.ellipse((170, 62, 226, 118), fill=255)
        d.line((196, 120, 186, 226), fill=255, width=44)
        d.line((188, 222, 244, 322), fill=255, width=28); d.line((186, 222, 134, 318), fill=255, width=28)
        d.line((196, 140, 262, 176), fill=255, width=20); d.line((190, 140, 140, 196), fill=255, width=20)
        d.rectangle((258, 128, 316, 196), fill=255); d.line((270, 196, 270, 232), fill=255, width=9)
    rim = lambda p, c: mix(c, INK, ((np.abs(p[:, 0]) + np.abs(p[:, 1] - 2.02) > .53) & (np.abs(p[:, 0]) + np.abs(p[:, 1] - 2.02) < .58)).astype(float))
    plate = both(rim, letters("", INK, (0, 2.0, .05), (1, 0, 0), (0, 1, 0), .82, art=man), rusty(.33))
    parts = [tube([(0, 0, 0), (0, .8, 0), (0, 1.6, 0), (0, 2.42, 0)], .045, STEEL, 7, pat=rusty(.5), wear=.7, under=RUST),
             box((0, 2.02, .055), (.88, .88, .035), YELLOW, (0, 0, 45), .01, pat=plate, wear=.9, under=STEEL, rough=.45),
             box((0, 1.28, .055), (.72, .26, .03), CREAM, pat=front("MARCH ONLY", INK, (0, 1.28, .07), .62), wear=.7, under=STEEL),
             disc((0, 0, 0), .16, .09, CONCRETE, 8)]
    return parts, 256, {"warp": lambda p: p + np.stack([.05 * p[:, 1] ** 2, -.02 * p[:, 1] ** 2, -.06 * p[:, 1] ** 2], 1)}


def pole():
    parts = [lathe((0, 0, 0), [(.19, 0), (.13, 6.9), (0, 6.95)], "7d5f45", 8, pat=grain(1, .5, 14.)), disc((0, 0, 0), .32, .22, CONCRETE, 8, .05),
             box((0, 6.1, .12), (2.5, .17, .15), "7d5f45", pat=grain()), box((0, 5.35, .12), (1.7, .15, .13), "7d5f45", pat=grain()),
             lathe((.0, 4.0, -.42), [(.0, 0), (.25, .0), (.28, .05), (.28, .8), (.22, .88), (0, .9)], STEEL, 10, pat=rusty(.35), wear=.6, under=RUST), box((0, 4.4, -.15), (.16, .5, .2), STEEL),
             box((0, 1.7, .17), (.42, .55, .02), CREAM, (0, 0, 5), pat=front("LOST\nOPINION\nREWARD", INK, (0, 1.72, .18), .34), wear=.3),
             box((.05, 1.05, .175), (.3, .4, .02), "e7b7c4", (0, 0, -7), pat=front("HAVE\nYOU\nSEEN\nDAVE", INK, (.05, 1.05, .185), .19), wear=.3)]
    for x, y in ((-1.1, 6.18), (-.5, 6.18), (.5, 6.18), (1.1, 6.18), (-.7, 5.42), (.7, 5.42)):
        parts.append(lathe((x, y, .12), [(.03, 0), (.09, .04), (.05, .09), (.08, .13), (.05, .2), (0, .22)], "dfe7e2", 7, rough=.3))
    return parts, 256, {}


def bucket():
    look = dict(pat=rusty(.36), wear=.7, under=RUST, rough=.45)
    return [lathe((0, 0, 0), [(0, .0), (.17, 0), (.235, .42), (.255, .42), (.255, .46), (.215, .46), (.16, .08), (0, .08)], "a8b2b8", 12, **look),
            tube([(-.25, .43, 0), (-.25, .3, .2), (-.14, .16, .32), (.14, .16, .32), (.25, .3, .2), (.25, .43, 0)], .014, INK, 5),
            lathe((0, .07, 0), [(0, .2), (.2, .2), (.2, .25), (0, .25)], "6d7f8c", 10, rough=.25)], 128, {}


def logs():
    def cut(y, z):
        return lambda p, c: np.where((np.abs(p[:, 0]) > .735)[:, None], rgb("dcb47c") * (.72 + .28 * np.sin(np.hypot(p[:, 1] - y, p[:, 2] - z) * 120) ** 2)[:, None], grain(0, .6, 20.)(p, c))
    bark = lambda p: .02 * noise(p * V(5, 30, 30), 1., 2)
    parts = []
    for i, (y, z, r) in enumerate([(.2, -.21, .2), (.2, .21, .21), (.54, 0, .19)]):
        parts.append(lathe((.75, y, z), [(0, 0), (r, .0), (r * .96, .75), (r * 1.02, 1.5), (0, 1.5)], "6f5038", 9, (0, 0, 90), 40, i * .3, pat=cut(y, z), bump=bark, wear=.3, under="c49a6c"))
    return parts, 256, {}


def blocks():
    hole = lambda y, x0, z0, a: None
    parts = []
    for i, (x, y, z, a) in enumerate([(-.36, .12, .02, 4), (.1, .12, -.04, -3), (.5, .12, .05, 9), (-.14, .36, .0, 12), (.3, .36, .0, -6), (.05, .6, .02, 30)]):
        c = np.array([x, y, z]); t = np.radians(a)
        right = V(np.cos(t), 0, -np.sin(t))
        def paint(p, k, c=c, right=right):
            u = (p - c) @ right
            inside = (np.abs(np.abs(u) - .1) < .07) & (np.abs((p - c)[:, 0] * right[2] - (p - c)[:, 2] * right[0]) < .068) & (p[:, 1] > c[1] + .112)
            return mix(k, "3c3732", inside.astype(float))
        parts.append(box(c, (.42, .23, .22), CONCRETE, (0, a, 0), .012, pat=paint, bump=lambda p: .004 * noise(p, 60., 3), rough=.95, under="d9d2c6"))
    return parts, 128, {}


# ---- house clearance (after AlbertPP, "PS1 Style objects pack") ----
def oil_drum():
    o = [(0, 0), (.37, 0), (.38, .03), (.38, .32), (.4, .35), (.4, .38), (.38, .41), (.38, .7), (.4, .73), (.4, .76), (.38, .79), (.38, 1.06), (.39, 1.1), (.35, 1.1), (.34, 1.06), (0, 1.06)]
    return [lathe((0, 0, 0), o, TEAL, 14, rough=.45, wear=.9, under=RUST, pat=both(bands(CREAM, (.41, .7)), rusty(.4), front("USED\nTALKING\nPOINTS", INK, (0, .555, .38), .32, fade=.05))),
            disc((.2, 1.05, .1), .045, .04, STEEL, 8), disc((-.18, 1.05, -.14), .03, .035, STEEL, 7)], 256, {}


def keg():
    o = [(0, 0), (.27, 0), (.34, .25), (.365, .5), (.34, .75), (.27, 1.0), (.25, 1.0), (.25, .96), (0, .96)]
    staves = lambda p, c: c * np.where(np.abs(((np.arctan2(p[:, 0], p[:, 2]) / 2 / np.pi * 14) % 1) - .5) > .455, .5, 1.)[:, None]
    parts = [lathe((0, 0, 0), o, WOOD, 14, pat=both(grain(1, .5), staves), wear=.3)]
    for y, r in ((.1, .305), (.3, .357), (.68, .359), (.88, .31)):
        parts.append(lathe((0, y, 0), [(r - .03, 0), (r, 0), (r, .055), (r - .03, .055)], "555a62", 14, pat=rusty(.5), rough=.45, wear=.7, under=RUST))
    return parts, 256, {}


def spool():
    planks = lambda p, c: c * np.where(np.abs((p[:, 0] / .15 % 1) - .5) > .46, .45, 1.)[:, None] * (.82 + .36 * noise(np.floor(p[:, :1] / .15) * V(1, 1, 1), 3.7))[:, None]
    wire = lambda p: .02 * np.abs(np.sin(p[:, 1] * 75))
    parts = [disc((0, 0, 0), .62, .09, WOOD, 16, pat=both(grain(2), planks), wear=.6), disc((0, .67, 0), .62, .09, WOOD, 16, pat=both(grain(2), planks), wear=.6),
             disc((0, .09, 0), .4, .58, INK, 12, bump=wire, rough=.4, wear=0), disc((0, .755, 0), .09, .015, INK, 8)]
    parts += [disc((.3 * np.sin(a), .755, .3 * np.cos(a)), .03, .03, STEEL, 6) for a in (.5, 2.6, 4.7)]
    parts.append(tube([(.36, .5, .2), (.56, .2, .35), (.72, .03, .3), (.8, .03, .05), (.66, .03, -.1)], .026, INK, 5, rough=.4, wear=0))
    return parts, 256, {}


def tv():
    def face(p, c):
        x, y = p[:, 0] + .13, p[:, 1] - .68
        wave = .55 + .45 * np.sin(y * 150)
        c = rgb("7fd6e6") * (.45 + .55 * wave)[:, None]
        for ex in (-.14, .14): c = mix(c, "0c2a38", (np.hypot((x - ex) / .05, (y - .06) / .075) < 1).astype(float))
        smile = (np.abs(np.hypot(x, y + .0) - .17) < .022) & (y < -.05)
        return mix(c, "0c2a38", smile.astype(float))
    parts = [box((0, .68, 0), (1.05, .78, .6), "8a5a36", bevel=.03, pat=grain(0, .5), rough=.45, wear=.5), box((0, .68, -.34), (.7, .5, .16), INK, bevel=.03),
             box((-.13, .68, .295), (.72, .64, .05), INK, bevel=.02, rough=.35), box((-.13, .68, .312), (.6, .5, .04), "7fd6e6", bevel=.015, pat=face, glow=1),
             box((.39, .68, .295), (.2, .64, .04), "c9b28a", bevel=.01, pat=lambda p, c: c * np.where((p[:, 1] < .62) & ((p[:, 1] * 30) % 1 < .45), .45, 1.)[:, None])]
    for y in (.88, .74):
        parts.append(lathe((.39, y, .31), [(.055, 0), (.045, .05), (0, .05)], INK, 8, (90, 0, 0), rough=.35))
    for x in (-.4, .4):
        for z in (-.2, .2): parts.append(tube([(x, .32, z), (x * 1.12, .0, z * 1.25)], .03, "5b3d28", 5))
    parts += [tube([(0, 1.08, -.05), (-.34, 1.62, -.1)], .013, STEEL, 4), tube([(0, 1.08, -.05), (.24, 1.66, -.02)], .013, STEEL, 4), blob((0, 1.08, -.05), (.1, .06, .08), INK, 8, 4)]
    return parts, 256, {}


def computer():
    beige = "d9cba6"
    vents = lambda p, c: c * np.where((np.abs(p[:, 0] - .42) < .1) & (p[:, 1] < .3) & (p[:, 1] > .1) & (p[:, 2] > .2) & ((p[:, 1] * 32) % 1 < .5), .45, 1.)[:, None]
    def words(p, c):
        c = rgb("1c4f63") * (.75 + .25 * np.sin(p[:, 1] * 190))[:, None]
        return front("ERROR:\nFACTS\nFOUND", "d9fbff", (-.22, .49, .31), .34, fade=0)(p, c)
    parts = [box((.42, .4, 0), (.3, .8, .62), beige, bevel=.015, pat=vents, wear=.5), box((.42, .68, .312), (.23, .07, .015), INK), box((.42, .56, .312), (.23, .05, .015), "b9ab88"),
             disc((.5, .4, .3), .018, .02, "7dff9a", 6, glow=1),
             box((-.22, .5, .1), (.64, .56, .4), beige, bevel=.03, wear=.5), box((-.22, .5, -.17), (.46, .4, .26), beige, bevel=.04), box((-.22, .49, .295), (.52, .42, .03), INK, bevel=.01),
             box((-.22, .49, .303), (.45, .36, .03), "1c4f63", bevel=.01, pat=words, glow=1), disc((-.22, .15, .05), .11, .1, beige, 8), box((-.22, .1, .06), (.46, .09, .4), beige, bevel=.02),
             box((-.24, .035, .52), (.62, .05, .22), beige, (4, 8, 0), .012, pat=lambda p, c: c * np.where(((p[:, 0] * 17) % 1 < .16) | ((p[:, 2] * 19) % 1 < .18), .5, 1.)[:, None])]
    return parts, 256, {}


def power_box():
    def bolt(d): d.polygon([(200, 20), (380, 350), (20, 350)], outline=255, width=26); d.polygon([(220, 110), (160, 225), (200, 225), (180, 315), (246, 200), (204, 200)], fill=255)
    look = dict(wear=.7, under=RUST, rough=.5)
    green = "6f8a6c"
    parts = [box((0, .05, 0), (1.3, .1, .8), CONCRETE, bevel=.02), box((0, .78, 0), (1.15, 1.36, .62), green, bevel=.02, pat=rusty(.34), **look), box((0, 1.49, 0), (1.27, .09, .74), green, bevel=.02, pat=rusty(.4), **look)]
    for s in (-1, 1):
        art = letters("", INK, (-.285, 1.1, .33), (1, 0, 0), (0, 1, 0), .3, art=bolt) if s < 0 else front("DANGER\nSTRONG\nOPINIONS", INK, (.285, 1.08, .33), .38)
        plate = lambda p, c, s=s: mix(c, YELLOW, ((np.abs(p[:, 0] - s * .285) < .215) & (np.abs(p[:, 1] - 1.09) < .19)).astype(float))
        slots = lambda p, c, s=s: c * np.where((np.abs(p[:, 0] - s * .285) < .17) & (p[:, 1] < .5) & (p[:, 1] > .25) & ((p[:, 1] * 22) % 1 < .5), .4, 1.)[:, None]
        parts += [box((s * .285, .78, .315), (.53, 1.24, .04), green, bevel=.012, pat=both(rusty(.3), plate, art, slots), **look), box((s * .07, .78, .35), (.035, .18, .04), INK, bevel=.008)]
    return parts, 256, {}


def first_aid():
    def heart(d):  # a heart, because the red cross is a protected sign
        d.ellipse((40, 60, 210, 230), fill=255); d.ellipse((190, 60, 360, 230), fill=255); d.polygon([(54, 185), (346, 185), (200, 365)], fill=255)
    green = lambda p, c: mix(c, TEAL, (np.abs(p[:, 0]) < .2).astype(float) * (np.abs(p[:, 1] - .25) < .17))
    return [box((0, .25, 0), (.66, .46, .24), CREAM, bevel=.03, pat=both(green, letters("", CREAM, (0, .25, .12), (1, 0, 0), (0, 1, 0), .27, art=heart, fade=0), top("FIRST AID", INK, (0, .48, .06), .42, fade=0)), wear=.8, under=STEEL, rough=.45),
            box((0, .25, 0), (.68, .025, .26), INK, wear=0), tube([(-.12, .47, 0), (-.12, .56, 0), (.12, .56, 0), (.12, .47, 0)], .02, INK, 5),
            box((-.2, .37, .13), (.07, .09, .03), STEEL, bevel=.008), box((.2, .37, .13), (.07, .09, .03), STEEL, bevel=.008)], 128, {}


def pizza():
    spots = [(.0, .07), (.1, -.07), (-.1, -.05), (.03, .17), (-.14, .09), (.16, .07), (-.02, -.17)]
    def cheese(p, c):
        q = p[:, [0, 2]] - V(0, .02)
        for s in spots: c = mix(c, "b03a28", (np.hypot(*(q - V(*s)).T) < .042).astype(float))
        r = np.hypot(*q.T); c = mix(c, "b87a3c", (r > .225).astype(float))
        a = (np.arctan2(q[:, 1], q[:, 0]) / 2 / np.pi * 8) % 1
        return c * np.where((np.abs(a - .5) > .47), .6, 1.)[:, None]
    card = "d2a871"
    return [box((0, .015, 0), (.62, .03, .62), card), box((0, .05, .3), (.62, .07, .02), card), box((-.3, .05, 0), (.02, .07, .62), card), box((.3, .05, 0), (.02, .07, .62), card),
            box((0, .33, -.42), (.62, .6, .025), card, (-22, 0, 0), pat=letters("EAT THE\nRICH CRUST", "a23b2c", (0, .33, -.41), (1, 0, 0), (0, .927, -.375), .5)),
            disc((0, .03, .02), .255, .03, "f0bf55", 14, .012, pat=cheese, rough=.5, wear=0)], 128, {"dirt": .5}


def tapes():
    titles = [("HOA MEETING 2039", CREAM), ("LAWN CRIMES II", YELLOW), ("MY TRUTH (4 HR)", "e7b7c4"), ("DO NOT WATCH", CREAM)]
    parts = []
    for i, (text, colour) in enumerate(titles):
        y, a, x = .045 + i * .088, [6, -8, 14, -3][i], [.0, .015, -.01, .02][i]
        t = np.radians(a); right, out = V(np.cos(t), 0, -np.sin(t)), V(np.sin(t), 0, np.cos(t))
        c = V(x, y, 0)
        def paint(p, k, c=c, right=right, out=out, colour=colour, text=text):
            q = p - c
            k = mix(k, colour, ((np.abs(q @ right) < .19) & (np.abs(q[:, 1]) < .027) & (q @ out > .12)).astype(float))
            reel = np.minimum(np.hypot(q @ right - .1, q @ out), np.hypot(q @ right + .1, q @ out))
            k = mix(k, "8f99a3", ((reel < .055) & (reel > .02) & (q[:, 1] > .03)).astype(float))
            return letters(text, INK, c + out * .135, right, (0, 1, 0), .34, fade=0)(p, k)
        parts.append(box(c, (.46, .08, .27), INK, (0, a, 0), .008, pat=paint, rough=.4, wear=.2, under=STEEL))
    return parts, 128, {"dirt": .5}


# ---- roadworks (after Paul Cheeseburger's "Street Objects Pack 2", itself after vmatthew's "Street Asset Pack") ----
def jersey():
    o = [(-.36, 0), (.36, 0), (.36, .14), (.2, .36), (.13, 1.0), (-.13, 1.0), (-.2, .36), (-.36, .14)]
    words = letters("THIS WALL IS\nA SAFE SPACE", "a83a72", (0, .68, .165), (1, 0, 0), (0, 1, 0), 1.5, fade=.1)
    crack = lambda p, c: c * np.where(np.abs(fbm(p, 2.2, 9) - .5) < .006, .5, 1.)[:, None]
    ends = lambda p, c: mix(c, YELLOW, ((np.abs(p[:, 0]) > .94) & (((p[:, 1] + p[:, 0]) / .17) % 2 < 1)).astype(float) * .85)
    parts = [prism((0, 0, 0), o, 2.3, CONCRETE, (0, 90, 0), pat=both(crack, ends, words), bump=lambda p: .006 * fbm(p, 24., 2), rough=.95, wear=.9, under="ddd6ca")]
    for x in (-.6, .6): parts.append(tube([(x - .09, .98, 0), (x - .09, 1.09, 0), (x + .09, 1.09, 0), (x + .09, .98, 0)], .022, RUST, 5, False))
    return parts, 256, {}


def water_barrier():
    o = [(-.36, 0), (.36, 0), (.36, .16), (.24, .3), (.15, .7), (.15, 1.05), (-.15, 1.05), (-.15, .7), (-.24, .3), (-.36, .16)]
    parts = [prism((0, 0, 0), o, 1.5, TEAL, (0, 90, 0), rough=.4, wear=.7, under="a9d4cf", pat=front("EMOTIONAL\nSUPPORT", CREAM, (0, .86, .15), .95))]
    for x in (-.5, 0, .5):
        for s in (-1, 1): parts.append(box((x, .4, s * .215), (.1, .58, .1), TEAL, (-s * 13, 0, 0), .02, rough=.4, under="a9d4cf"))
    parts += [disc((-.4, 1.04, 0), .09, .05, INK, 8), box((.77, .62, 0), (.1, .5, .16), TEAL, bevel=.02, rough=.4), box((0, .08, .365), (.5, .09, .03), "274f52"), box((0, .08, -.365), (.5, .09, .03), "274f52")]
    return parts, 256, {}


def hydrant():
    look = dict(rough=.4, wear=.9, under="b0654a")
    parts = [lathe((0, 0, 0), [(0, 0), (.24, 0), (.24, .07), (.17, .09), (.155, .14), (.15, .62), (.2, .65), (.2, .72), (.17, .74)], YELLOW, 10, **look),
             lathe((0, .73, 0), [(.17, 0), (.175, .06), (.13, .17), (.05, .22), (.05, .3), (0, .3)], TEAL, 10, **look)]
    for s in (-1, 1): parts.append(lathe((s * .1, .5, 0), [(.08, 0), (.08, .1), (.105, .11), (.105, .18), (.04, .2), (.04, .24), (0, .24)], TEAL, 8, (0, 0, -s * 90), **look))
    parts.append(lathe((0, .46, .08), [(.11, 0), (.11, .1), (.135, .11), (.135, .18), (.05, .2), (.05, .24), (0, .24)], TEAL, 8, (90, 0, 0), **look))
    for a in range(6): parts.append(disc((.2 * np.sin(a * 1.047), .07, .2 * np.cos(a * 1.047)), .025, .03, STEEL, 5))
    return parts, 256, {}


def carton():
    card = "c79a63"
    look = dict(wear=.5, under="e6c89a", rough=.95)
    return [box((0, .24, .29), (.78, .48, .025), card, pat=front("FRAGILE\n(EGO)", "7a3426", (0, .15, .3), .42, fade=.1), **look), box((0, .24, -.29), (.78, .48, .025), card, **look),
            box((-.38, .24, 0), (.025, .48, .58), card, **look), box((.38, .24, 0), (.025, .48, .58), card, **look), box((0, .2, 0), (.75, .05, .56), "5d4630", wear=0),
            box((0, .46, .41), (.77, .02, .27), card, (28, 0, 0), **look), box((0, .5, -.42), (.77, .02, .27), card, (18, 0, 0), **look),
            box((-.5, .45, 0), (.27, .02, .56), card, (0, 0, 25), **look), box((.49, .52, 0), (.27, .02, .56), card, (0, 0, 20), **look),
            box((-.1, .32, .05), (.3, .26, .24), PLUM, (10, 25, 15), .02), lathe((.2, .2, -.05), [(0, 0), (.09, 0), (.11, .34), (0, .34)], CREAM, 8, (0, 0, -12)),
            box((.1, .3, .16), (.2, .2, .05), TEAL, (20, 10, 30))], 256, {}


def bin_bag():
    fold = lambda p: .03 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + p[:, 1] * 7 + 3 * noise(p, 4., 1)) * np.clip(p[:, 1] * 2, .2, 1)
    look = dict(bump=fold, rough=.3, wear=.25, under="7f8794")
    return [lathe((0, 0, 0), [(.0, .0), (.3, .0), (.38, .1), (.4, .25), (.34, .44), (.2, .6), (.08, .68)], "3a3a48", 10, **look), lathe((0, .66, 0), [(.08, 0), (.05, .05), (.1, .15), (0, .12)], "3a3a48", 7, smooth=90, rough=.3),
            lathe((0, .69, 0), [(.05, 0), (.075, .0), (.075, .035), (.05, .035)], YELLOW, 7)], 128, \
        {"warp": lambda p: p * (1 + .16 * (noise(p.astype(np.float32) * 2.2, 1., 3) - .5))[:, None] * V(1, 1, 1) + np.stack([.12 * p[:, 1] ** 2, 0 * p[:, 0], .05 * p[:, 1]], 1)}


def litter_bin():
    look = dict(wear=.7, under=STEEL, rough=.5)
    slats = lambda p, c: c * np.where((np.abs(p[:, 1] - .5) < .33) & ((((p[:, 0] if False else p[:, 0] + p[:, 2]) / .09) % 1) < .22), .45, 1.)[:, None]
    parts = [box((0, .49, 0), (.56, .84, .56), NAVY, bevel=.02, pat=both(slats, front("BAD TAKES", CREAM, (0, .6, .285), .44)), **look)]
    for x in (-.3, .3):
        for z in (-.3, .3): parts.append(box((x, .61, z), (.06, 1.22, .06), INK, **look))
    parts += [box((0, 1.24, 0), (.74, .07, .74), INK, bevel=.02, **look), blob((0, .92, 0), (.25, .12, .25), CREAM, 8, 4, lump=.4, flat=True), box((.1, 1.0, .1), (.2, .16, .05), "c79a63", (20, 30, 20)),
              lathe((-.12, .95, .06), [(0, 0), (.05, 0), (.06, .18), (0, .18)], TEAL, 7, (10, 0, 20))]
    return parts, 256, {}


def traffic_drum():
    o = [(0, .08), (.3, .08), (.295, .3), (.28, .32), (.275, .55), (.262, .57), (.255, .8), (.24, .82), (.235, 1.0), (.2, 1.05), (0, 1.05)]
    return [disc((0, 0, 0), .42, .09, INK, 12, .02, rough=.9), lathe((0, 0, 0), o, "e0672c", 12, rough=.45, wear=.6, under="f0a070", pat=bands(CREAM, (.32, .55), (.82, .97))),
            tube([(-.1, 1.04, 0), (-.1, 1.13, 0), (.1, 1.13, 0), (.1, 1.04, 0)], .022, INK, 5, False)], 256, {}


def cone():
    return [box((0, .025, 0), (.5, .05, .5), INK, bevel=.01, rough=.9), lathe((0, .04, 0), [(.19, 0), (.185, .04), (.05, .72), (.035, .75), (0, .75)], "e0672c", 10, rough=.45, wear=.5, under="f0a070", pat=bands(CREAM, (.28, .46), (.56, .64)))], \
        128, {"warp": lambda p: p + np.stack([.05 * np.maximum(p[:, 1] - .2, 0) ** 2, 0 * p[:, 0], 0 * p[:, 0]], 1)}


def bottles():
    o = [(0, 0), (.055, 0), (.06, .02), (.06, .2), (.025, .3), (.022, .38), (.03, .39), (.03, .41), (0, .41)]
    tag = lambda text, colour: lambda p, c: mix(c, colour, ((p[:, 1] > .06) & (p[:, 1] < .17)).astype(float))
    can = lambda p, c: mix(c, CREAM, (np.abs(p[:, 0] - .2) < .03).astype(float))
    return [lathe((0, 0, 0), o, "4f7d4a", 8, rough=.25, wear=.2, pat=tag("", CREAM)), lathe((-.13, 0, .09), o, "8a5a2c", 8, rough=.25, wear=.2, pat=tag("", YELLOW)),
            lathe((.1, .058, .16), o, "4f7d4a", 8, (0, 35, 84), rough=.25, wear=.2), lathe((.26, .05, -.06), [(0, 0), (.04, 0), (.05, .012), (.05, .15), (.04, .165), (0, .165)], PLUM, 8, (0, 0, 90), rough=.35, pat=can),
            lathe((.03, 0, -.14), [(0, 0), (.04, 0), (.05, .012), (.05, .15), (.04, .165), (0, .165)], TEAL, 8, rough=.35)], 128, {}


# ---- things on the planning table, twice life size so they read from above ----
def compass():  # after Balen96, "Compass"
    def dial(p, c):
        r, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], -p[:, 2])
        c = mix(c, INK, ((r > .125) & (r < .15) & ((a / 2 / np.pi * 24) % 1 < .22)).astype(float))
        needle = np.abs(p[:, 0] * np.cos(.6) + p[:, 2] * np.sin(.6)) + .16 * np.abs(-p[:, 0] * np.sin(.6) + p[:, 2] * np.cos(.6)) < .018
        north = (p[:, 0] * np.sin(.6) - p[:, 2] * np.cos(.6)) > 0
        return mix(mix(c, "b5483c", (needle & north).astype(float)), INK, (needle & ~north).astype(float))
    brass = dict(rough=.3, wear=.9, under="f1d488")
    return [lathe((0, 0, 0), [(0, 0), (.19, 0), (.2, .015), (.2, .07), (.185, .085), (.165, .085), (.165, .06), (0, .06)], "b0873a", 16, **brass), disc((0, .052, 0), .168, .012, CREAM, 16, pat=dial, rough=.4, wear=0),
            lathe((0, .25, -.27), [(0, 0), (.19, 0), (.2, .012), (.2, .035), (.18, .035), (.17, .02), (0, .02)], "b0873a", 16, (72, 0, 0), **brass), box((0, .08, -.2), (.13, .05, .06), "8f6b2c", bevel=.01, **brass),
            tube([(-.045, .04, .19), (-.06, .04, .27), (.06, .04, .27), (.045, .04, .19)], .014, "b0873a", 5, False, **brass)], 128, {"dirt": .4, "soft": .006}


def journal():  # after Jeant_220, "Leather journal"
    hide = dict(rough=.55, wear=.9, under="c98a62", bump=lambda p: .006 * fbm(p, 40., 2))
    pages = lambda p, c: c * (.82 + .18 * np.sin(p[:, 1] * 700))[:, None]
    words = top("HOA RULES\nVOL. 47\nOF 212", "e8c15a", (-.06, .12, 0), .24, fade=0)
    return [box((0, .012, 0), (.46, .024, .6), "7c3540", bevel=.006, **hide), box((.012, .06, 0), (.42, .08, .56), CREAM, pat=pages, wear=0), box((0, .108, 0), (.46, .024, .6), "7c3540", bevel=.006, pat=words, **hide),
            box((-.222, .06, 0), (.03, .1, .6), "7c3540", bevel=.008, **hide), box((.16, .124, .0), (.16, .016, .075), "5d2630", bevel=.004, **hide), box((.235, .065, 0), (.016, .12, .075), "5d2630", **hide), disc((.13, .13, 0), .018, .012, "d8b04c", 8, rough=.3),
            tube([(.05, .07, .28), (.06, .05, .34), (.09, .02, .38)], .01, "b5483c", 4)], 128, {"dirt": .4, "soft": .006}


def map_board():  # after denoises, "Map with compass"
    stops = [(-.42, .2), (-.3, .1), (.02, -.02), (.3, -.1), (.44, -.18)]  # Texas, Texas, Tennessee, New Jersey, New York
    def chart(p, c):
        x, z = p[:, 0], p[:, 2]
        land = fbm(np.stack([x, 0 * x, z], 1).astype(np.float32), 3.4, 12) + .25 * (.45 - np.abs(x + .05)) + .2 * (.3 - np.abs(z)) > .5
        c = np.where(land[:, None], rgb("b9c07a"), rgb("8fc0c4")) * (.9 + .2 * fbm(p, 12., 3))[:, None]
        c = c * np.where((np.abs((x / .16 % 1) - .5) > .475) | (np.abs((z / .16 % 1) - .5) > .475), .86, 1.)[:, None]
        for a, b in zip(stops, stops[1:]):
            a, b = V(*a), V(*b); q = np.stack([x, z], 1)
            h = (q - a) @ (b - a) / ((b - a) @ (b - a))
            d = np.linalg.norm(q - a - np.clip(h, 0, 1)[:, None] * (b - a), axis=1)
            c = mix(c, "b5483c", ((d < .011) & ((np.clip(h, 0, 1) * np.linalg.norm(b - a) / .05) % 1 < .62)).astype(float))
        for s in stops: c = mix(c, "b5483c", (np.hypot(x - s[0], z - s[1]) < .026).astype(float))
        return top("SAVE EVERYONE", INK, (-.27, .035, -.29), .42, fade=0)(p, c)
    parts = [box((0, .015, 0), (1.2, .03, .8), "8a5a36", bevel=.008, pat=grain(), wear=.6), box((.0, .034, 0), (1.1, .012, .7), CREAM, pat=chart, wear=0, rough=.85)]
    for x, z in ((-.52, -.32), (.52, -.32), (.52, .32), (-.52, .32)): parts.append(disc((x, .035, z), .026, .025, "d8b04c", 7, rough=.3))
    parts += [blob((-.42, .07, .2), (.032, .032, .032), "b5483c", 7, 4, rough=.3), blob((.44, .07, -.18), (.032, .032, .032), YELLOW, 7, 4, rough=.3), tube([(.1, .055, .3), (.4, .055, .2)], .014, YELLOW, 6)]
    return parts, 256, {"dirt": .35, "soft": .006}


PROPS = [barricade, rails, sheet_fence, gas_bottle, skip, rubble, crossing_sign, pole, bucket, logs, blocks, oil_drum, keg, spool, tv, computer, power_box, first_aid, pizza, tapes,
         jersey, water_barrier, hydrant, carton, bin_bag, litter_bin, traffic_drum, cone, bottles, compass, journal, map_board]
CREDIT = "Our own models and paint, after CC BY 4.0 packs by Erroratten, sam, AlbertPP, Paul Cheeseburger (after vmatthew), Balen96, Jeant_220 and denoises on Sketchfab"


SHARP = {"barricade", "sheet_fence", "power_box", "tv", "computer", "oil_drum", "jersey", "water_barrier", "map_board", "carton"}


def build(job):
    make, scale, seed = job
    parts, size, more = make()
    return make.__name__, bake(parts, size * scale * (2 if make.__name__ in SHARP else 1), seed=seed * 7, **more)


def run(makers, out, credit):
    args = sys.argv[1:]
    whole = "--out" in args
    if whole: out = args[args.index("--out") + 1]
    names = [a for a in args if a != out and not a.startswith("--")]
    jobs = [(p, 2 if "--large" in args else 1, i) for i, p in enumerate(makers) if not names or p.__name__ in names]
    with Pool(4) as pool:
        props = dict(pool.map(build, jobs, 1))
    for name, p in props.items(): print("%-14s %4d triangles  %s" % (name, len(p[4]), " x ".join("%.2f" % a for a in np.ptp(p[0], 0))))
    print("total", sum(len(p[4]) for p in props.values()))
    need = sum(p[5].shape[0] ** 2 for p in props.values())
    side = 256
    while side * side < need: side *= 2
    print("sheet", side)
    try: props, sheet, bumps = pack(dict(props), side)
    except StopIteration: props, sheet, bumps = pack(dict(props), side * 2)
    write(out, props, sheet, bumps, credit, whole)
    if not whole:
        sheet.save(out.replace(".glb", "_colour.png"), optimize=True)
        bumps.save(out.replace(".glb", "_bumps.png"), optimize=True)


if __name__ == "__main__":
    run(PROPS, "assets/models/props.glb", CREDIT)
