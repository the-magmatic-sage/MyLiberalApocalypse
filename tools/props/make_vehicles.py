"""Builds the cars, bikes and construction vehicles into assets/models/vehicles.glb and its two pictures.
The garden things (garden.py) share their sheet, because there was room.

    python3 tools/props/make_vehicles.py [names] [--out file.glb]

Same method as make_props.py. Body types of the cars follow "Generic passenger car pack" and the service
vehicles "Generic civil service vehicles pack", both by Comrade1280. The two-wheelers follow "Two-Wheeler Vehicles Pack Low-Poly" by SymetrikGames (all CC BY 4.0). The construction
vehicles and the camper are our own designs. No real makes: no badges, no copied grilles. No real
departments either, and no red cross or star of life: those are protected signs.
Front towards +z. Car bodies are baked almost white, and the game paints them (see `tint` in scripts/level/props.gd).
"""
import numpy as np
from make_props import (CONCRETE, CREAM, INK, NAVY, PLUM, RUST, STEEL, TEAL, WOOD, YELLOW, V, blob, both, box, disc, fbm,
                        front, grain, lathe, letters, mix, noise, prism, rgb, run, rusty, spread, top, tube)
from solid import polygon
from garden import GARDEN

WHITE, GLASS, RUBBER, CHROME, TAIL = "ece9e4", "1c3340", "2a2830", "c3c8cc", "9c2f2a"
LIME, LEAF, BLUE, AMBER = "c3c64a", "5d8a5c", "3f74c4", "f0962e"
T = 408  # the size of one large vehicle on the sheet
PAINT = dict(rough=.34, wear=.55, under="a8a29a", tint=True)
PLAIN = dict(rough=.4, wear=.6, under=RUST)


def side(outline, width, colour, x=0., **look):
    """A side view of (z, y) points, clockwise from the front bottom when seen from the left, `width` across."""
    o = np.array([(-z, y) for z, y in outline], float)
    area = sum(o[i - 1][0] * o[i][1] - o[i][0] * o[i - 1][1] for i in range(len(o)))
    return prism((x, 0, 0), o if area > 0 else o[::-1], width, colour, (0, 90, 0), **look)


def arch(z, r, floor, n=5):
    """The edge of a wheel arch, front to back."""
    a0 = np.arcsin(np.clip((floor - .36) / r, -1, 1))
    return [(z + r * np.cos(a), .36 + r * np.sin(a)) for a in np.linspace(a0, np.pi - a0, n)]


def wheel(x, z, r=.36, w=.24, hub=CHROME, sides=11):
    s = np.sign(x)
    def face(p, c):
        d = np.hypot(p[:, 1] - r, p[:, 2] - z)
        a = np.arctan2(p[:, 1] - r, p[:, 2] - z) / 2 / np.pi * 5 % 1
        c = mix(c, hub, (d < r * .62).astype(float))
        return mix(c, "4a4850", ((d < r * .52) & (d > r * .2) & (np.abs(a - .5) > .27)).astype(float))
    return lathe((x - s * w, r, z), [(r * .9, 0), (r, .03), (r, w - .05), (r * .9, w), (r * .62, w - .01), (r * .5, w - .045), (0, w - .03)], RUBBER, sides, (0, 0, -90 * s), 35,
                 pat=face, rough=.8, wear=.1, under="6a6570")


def cabin(outline, width, pillars, belt, roof, colour=WHITE, more=None, **look):
    """The glass and roof of a car as one block, with the windows painted in."""
    o = np.array(outline, float)
    def windows(p, c):
        q = p[:, [2, 1]].astype(float)
        d = polygon(q, o)
        flank = np.abs(p[:, 0]) > width / 2 - .012
        posts = np.min([np.abs(p[:, 2] - z) for z in pillars], 0) if pillars else np.full(len(p), 9.)
        pane = (flank & (d < -.065) & (posts > .04)) | (~flank & (np.abs(p[:, 0]) < width / 2 - .075) & (d > -.02))
        pane &= (p[:, 1] > belt + .05) & (p[:, 1] < roof - .06)
        if more: c = more(p, c)
        c = mix(c, GLASS, pane.astype(float))
        gleam = ((p[:, 2] + p[:, 1] * 1.1 + p[:, 0] * .5) % 1.1 < .16) & pane
        return mix(c, "4f7f90", gleam * .75)
    return side(outline, width, colour, pat=windows, **(PAINT | look))


def seams(*zs, low=.42, W=1.85, hood=None, boot=None, axles=(), r=.44, extra=None):
    """Door gaps, handles, bonnet and boot lines, and dark wheel arches."""
    def go(p, c):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        m = np.zeros(len(p), bool)
        for q in zs: m |= (np.abs(z - q) < .013) & (y > low)
        for q in zs[1:]: m |= (np.abs(z - q - .17) < .07) & (np.abs(y - low - .36) < .018)
        m |= (np.abs(y - low) < .011) & (z < max(zs)) & (z > min(zs))
        m &= x > W / 2 - .12
        if hood: m |= (z > hood) & (y > .7) & (np.abs(x - W / 2 + .24) < .013)
        if boot: m |= (z < boot) & (np.abs(x - W / 2 + .2) < .013) | (np.abs(z - boot) < .013) & (x < W / 2 - .2)
        c = c * np.where(m, .4, 1.)[:, None]
        for q in axles: c = mix(c, INK, (x > W / 2 - .1) * np.clip((r + .075 - np.hypot(z - q, y - .36)) * 60, 0, 1))
        return mix(c, "4a474f", (y < low - .03).astype(float))
    return both(extra, go) if extra else go


def flank(text, colour, W, y, z, size):
    """Lettering on both sides of a vehicle."""
    return both(letters(text, colour, (W / 2, y, z), (0, 0, -1), (0, 1, 0), size, fade=.1), letters(text, colour, (-W / 2, y, z), (0, 0, 1), (0, 1, 0), size, fade=.1))


def band(y0, y1, colour, W, x=.1):
    return lambda p, c: mix(c, colour, ((p[:, 1] > y0) & (p[:, 1] < y1) & (np.abs(p[:, 0]) > W / 2 - x)).astype(float))


def checks(y, colour, W, size=.09, other=None):
    def go(p, c):
        on = (np.abs(p[:, 1] - y) < size) & (np.abs(p[:, 0]) > W / 2 - .05)
        odd = (np.floor((p[:, 1] - y) / size) + np.floor(p[:, 2] / size)) % 2 < 1
        if other: c = mix(c, other, (on & ~odd).astype(float))
        return mix(c, colour, (on & odd).astype(float))
    return go


def lights(y, z, w, a, b):
    """A bar of warning lights across the roof."""
    return [box((0, y, z), (w, .07, .3), INK, bevel=.02), box((0, y + .07, z), (w * .22, .1, .2), CREAM, bevel=.02)] + \
        [box((s * w * .31, y + .08, z), (w * .36, .14, .26), k, bevel=.03, rough=.2, wear=0) for s, k in ((-1, a), (1, b))]


def squeeze(belt, lean, nose):
    """Leans the windows in and rounds the plan, so the body is not a box."""
    def go(p):
        x = p[:, 0] * (1 - lean * np.maximum(p[:, 1] - belt, 0)) * (1 - nose * np.maximum(np.abs(p[:, 2]) - 1.1, 0) ** 2)
        return np.stack([x, p[:, 1], p[:, 2] - .12 * np.sign(p[:, 2]) * np.maximum(np.abs(p[:, 2]) - 1.7, 0) * (p[:, 0] / .9) ** 2], 1)
    return go


def trim(L, W, y, plate, sticker=None, lamps=.2, grille=.9, bar=CHROME):
    """Lamps, grille, bumpers, mirrors and number plates of a car."""
    f, b = L / 2, -L / 2
    parts = [box((0, .45, f), (W * .98, .17, .15), bar, bevel=.03, **PLAIN), box((0, .47, b), (W * .98, .17, .15), bar, bevel=.03, **PLAIN),
             box((0, y, f - .01), (grille, .17, .07), INK, pat=lambda p, c: mix(c, CHROME, ((p[:, 1] * 24) % 1 < .35).astype(float)), rough=.4, wear=0),
             box((0, .47, b - .08), (.42, .13, .02), CREAM, pat=letters(plate, INK, (0, .47, b - .09), (-1, 0, 0), (0, 1, 0), .36, fade=0), wear=0)]
    for s in (-1, 1):
        parts += [box((s * (W / 2 - .2), y, f - .01), (lamps, .17, .08), "fff3cf", bevel=.02, rough=.22, wear=0), box((s * (W / 2 - .17), y + .03, b + .01), (.24, .17, .07), TAIL, bevel=.02, rough=.25, wear=0),
                  box((s * (W / 2 - .05), y - .01, f - .05), (.13, .13, .1), "e8973a", bevel=.02, rough=.25, wear=0)]
    if sticker:
        parts.append(box((-W * .22, .7, b - .005), (.62, .17, .02), YELLOW, pat=letters(sticker, INK, (-W * .22, .7, b - .015), (-1, 0, 0), (0, 1, 0), .56, fade=0), wear=0))
    return parts


def mirrors(W, y, z): return [box((s * (W / 2 + .06), y, z), (.16, .13, .1), INK, bevel=.02, rough=.4) for s in (-1, 1)]


def wheels(W, *zs, **k): return [wheel(s * W / 2, z, **k) for s in (-1, 1) for z in zs]


def under(L, W): return box((0, .38, 0), (W * .8, .2, L * .9), INK, wear=0)


LOW = [(2.25, .34), (2.27, .62), (2.15, .82), (1.1, .93), (-1.35, .95), (-2.15, .9), (-2.27, .66), (-2.25, .34)] + arch(-1.4, .44, .34)[::-1] + arch(1.4, .44, .34)[::-1]
TALL = [(1.05, .9), (.35, 1.42), (-.75, 1.44), (-1.5, .92)]


def sedan(colour=WHITE, livery=None, roof=None, plate="HOA 412", sticker="HONK IF\nOFFENDED", **look):
    L, W = 4.5, 1.85
    look = look or PAINT
    paint = seams(.95, -.05, -.95, W=W, hood=1.12, boot=-1.55, axles=(1.4, -1.4), extra=both(livery, rusty(.2)) if livery else rusty(.24))
    parts = [side(LOW, W, colour, pat=paint, **look), cabin(TALL, W - .14, (-.1, -.85), .93, 1.44, colour, roof, **look), under(L, W)]
    parts += trim(L, W, .72, plate, sticker) + mirrors(W, 1.0, .75) + wheels(W, 1.4, -1.4)
    return parts, T, {"warp": squeeze(.93, .28, .07)}


def hatchback():
    L, W = 3.7, 1.75
    low = [(1.85, .34), (1.87, .66), (1.7, .88), (.95, 1.0), (-1.7, 1.02), (-1.85, .7), (-1.83, .34)] + arch(-1.15, .43, .34)[::-1] + arch(1.15, .43, .34)[::-1]
    glass = [(1.1, .98), (.4, 1.56), (-1.1, 1.58), (-1.68, 1.0)]
    parts = [side(low, W, WHITE, pat=seams(.85, -.15, -.85, W=W, hood=1.1, axles=(1.15, -1.15), r=.43, extra=rusty(.2)), **PAINT), cabin(glass, W - .12, (-.15, -.95), 1.0, 1.58), under(L, W)]
    parts += trim(L, W, .76, "NO FUN", "MY OTHER CAR\nIS A PROTEST", lamps=.26, grille=.6, bar="55525c") + mirrors(W, 1.07, .8) + wheels(W, 1.15, -1.15, hub=CREAM)
    for x in (-.5, .5): parts.append(tube([(x, 1.62, .25), (x, 1.62, -1.0)], .025, INK, 5))
    board = lambda p, c: mix(mix(c, TEAL, (np.abs(p[:, 0] - .05) < .07).astype(float)), PLUM, (np.abs(p[:, 2] + .95) < .1).astype(float))
    parts += [blob((.05, 1.68, -.35), (.33, .05, 1.2), YELLOW, 10, 4, (0, 6, 0), pat=board, rough=.35), box((.05, 1.75, -1.3), (.03, .18, .2), PLUM, (0, 6, 0))]
    return parts, T, {"warp": squeeze(1.0, .25, .1)}


def suv():
    L, W = 4.7, 1.98
    low = [(2.35, .42), (2.37, .8), (2.25, 1.03), (1.15, 1.12), (-2.28, 1.13), (-2.36, .8), (-2.34, .42)] + arch(-1.45, .5, .42)[::-1] + arch(1.45, .5, .42)[::-1]
    glass = [(1.12, 1.1), (.55, 1.72), (-2.05, 1.74), (-2.27, 1.1)]
    parts = [side(low, W, WHITE, pat=seams(1.0, 0., -1.0, low=.52, W=W, hood=1.15, axles=(1.45, -1.45), r=.5, extra=rusty(.2)), **PAINT), cabin(glass, W - .13, (-.02, -1.05), 1.13, 1.74), under(L, W)]
    parts += trim(L, W, .88, "TAX 2040", "PROUD PARENT\nOF A PODCAST", lamps=.3, grille=1.0) + mirrors(W, 1.2, .9) + wheels(W, 1.45, -1.45, r=.4, w=.27)
    for x in (-.66, .66): parts.append(tube([(x, 1.74, .3), (x, 1.81, .2), (x, 1.81, -1.75), (x, 1.74, -1.85)], .03, INK, 5, False))
    return parts, T, {"warp": squeeze(1.13, .2, .06)}


def minivan():
    L, W = 4.7, 1.95
    low = [(2.35, .36), (2.37, .68), (2.2, .9), (1.6, 1.05), (-2.3, 1.06), (-2.36, .75), (-2.34, .36)] + arch(-1.5, .44, .36)[::-1] + arch(1.5, .44, .36)[::-1]
    glass = [(1.7, 1.02), (.85, 1.75), (-2.1, 1.8), (-2.3, 1.04)]
    wood = lambda p, c: np.where(((np.abs(p[:, 0]) > W / 2 - .01) & (np.abs(p[:, 1] - .78) < .13))[:, None], grain(2)(p, np.repeat(rgb("9a6a3e")[None], len(p), 0)), c)
    rail = lambda p, c: c * np.where((np.abs(p[:, 0]) > .5) & (np.abs(p[:, 1] - .95) < .012) & (p[:, 2] < -.2), .4, 1.)[:, None]
    parts = [side(low, W, WHITE, pat=seams(1.1, .15, -1.0, W=W, hood=1.72, axles=(1.5, -1.5), extra=both(wood, rail, rusty(.2))), **PAINT), cabin(glass, W - .12, (.95, .05, -1.1), 1.06, 1.8), under(L, W)]
    parts += trim(L, W, .78, "SNACKS", "BABY ON BOARD\nOPINIONS TOO", grille=.8) + mirrors(W, 1.15, 1.2) + wheels(W, 1.5, -1.5)
    parts += [box((.05, 1.95, -.6), (1.1, .28, 1.5), INK, (0, 3, 0), .08, rough=.45), box((.05, 1.95, -.6), (1.14, .05, 1.54), CHROME, (0, 3, 0))]
    return parts, T, {"warp": squeeze(1.06, .2, .07)}


def pickup():
    L, W = 5.1, 2.0
    low = [(2.55, .46), (2.57, .86), (2.42, 1.1), (1.15, 1.17), (-.55, 1.17), (-.55, .72), (-2.5, .72), (-2.5, .46)] + arch(-1.6, .5, .46)[::-1] + arch(1.65, .5, .46)[::-1]
    bed = [(-.5, .5), (-.5, 1.17), (-2.52, 1.17), (-2.52, .5)] + arch(-1.6, .5, .5)[::-1]
    glass = [(1.15, 1.14), (.6, 1.76), (-.3, 1.78), (-.52, 1.14)]
    parts = [side(low, W, WHITE, pat=seams(1.0, .0, low=.56, W=W, hood=1.17, axles=(1.65, -1.6), r=.5, extra=rusty(.28)), **PAINT), cabin(glass, W - .14, (.02,), 1.17, 1.78), under(L, W)]
    parts += [side(bed, .1, WHITE, s * (W / 2 - .05), pat=rusty(.28), **PAINT) for s in (-1, 1)]
    parts += [box((0, .9, -2.5), (W, .56, .09), WHITE, pat=both(rusty(.25), letters("TEXAS MADE", "b5483c", (0, .95, -2.55), (-1, 0, 0), (0, 1, 0), 1.3, fade=.2)), **PAINT)]
    parts += trim(L, W, .93, "YEEHAW", lamps=.3, grille=1.05) + mirrors(W, 1.27, .9) + wheels(W, 1.65, -1.6, r=.42, w=.28)
    parts += [box((.35, .95, -1.1), (.6, .42, .6), WOOD, (0, 12, 0), pat=grain()), box((-.4, .82, -1.5), (.5, .2, 1.3), "c79a63", (0, -6, 0), .04), lathe((.35, .73, -1.95), [(0, 0), (.2, 0), (.2, .62), (0, .62)], TEAL, 9, **PLAIN),
              tube([(-.7, 1.25, -.75), (-.7, 1.85, -.75), (.7, 1.85, -.75), (.7, 1.25, -.75)], .05, INK, 6, False)]
    for x in (-.35, .35): parts.append(box((x, 1.95, -.7), (.24, .17, .12), "fff3cf", bevel=.03, rough=.22))
    return parts, T, {"warp": squeeze(1.17, .2, .05)}


def wreck():
    low, glass, L, W = LOW, TALL, 4.5, 1.85
    ash = lambda p, c: mix(mix(c, RUST, np.clip((fbm(p, 1.6, 4) - .4) * 3, 0, .75)), "8f877e", np.clip((fbm(p, 3., 9) - .58) * 4, 0, .5))
    look = dict(rough=.95, wear=.7, under="8d5a3a", pat=ash)
    dark = lambda p, c: np.where((polygon(p[:, [2, 1]].astype(float), np.array(glass)) < -.06)[:, None] & (p[:, 1:2] > .98), rgb("14110f"), ash(p, c))
    parts = [side(low, W, "3a322e", **look), side(glass, W - .14, "3a322e", **(look | {"pat": dark})), under(L, W),
             box((0, 1.03, 1.6), (1.5, .05, 1.1), "4a3c34", (-32, 4, 3), **look), box((1.15, .75, .1), (.06, .6, .95), "4a3c34", (0, 38, 4), **look), box((.1, .12, 2.7), (1.7, .16, .14), STEEL, (0, 14, 5), **PLAIN)]
    parts += [lathe((s * (W / 2 - .2), .27, z), [(0, 0), (.22, 0), (.25, .03), (.25, .16), (.2, .18), (0, .14)], RUST, 9, (0, 0, -90 * s), rough=.9) for s in (-1, 1) for z in (1.4, -1.4)]
    sink = squeeze(.93, .2, .07)
    def warp(p):
        q = sink(p); dent = .16 * np.exp(-((p[:, 2] + .3) ** 2 + (p[:, 0] - .4) ** 2) * 2.2) * np.clip(p[:, 1] - .9, 0, 1) * 2
        return q + np.stack([.05 * np.sin(p[:, 2] * 3) * p[:, 1], -dent - .07 * np.clip(p[:, 1], 0, .5) * 2, 0 * p[:, 0]], 1)
    return parts, T, {"warp": warp}


# ---- construction, our own designs ----
def cab(z, w, l, low, high, colour, **look):
    """An upright truck cab, its windows painted in."""
    o = [(z + l / 2, low), (z + l / 2, low + (high - low) * .5), (z + l / 2 - .16, high), (z - l / 2, high), (z - l / 2, low)]
    return cabin(o, w, (z - l / 2 + .14,), low + (high - low) * .46, high, **(PLAIN | dict(tint=False) | look)), o


def recolour(part, colour):
    old = part.pat; part.pat = lambda p, c: old(p, np.repeat(rgb(colour)[None], len(p), 0)); part.colour = rgb(colour)
    return part


def truck(colour, plate, sticker):
    block, _ = cab(2.55, 2.3, 1.5, .62, 2.55, colour)
    parts = [recolour(block, colour), box((0, .72, -.4), (1.1, .3, 6.3), INK), box((0, .62, 3.34), (2.3, .42, .16), INK, bevel=.04, **PLAIN),
             box((0, 1.08, 3.32), (1.5, .42, .06), INK, pat=lambda p, c: mix(c, CHROME, ((p[:, 1] * 12) % 1 < .3).astype(float))), box((0, 2.74, 3.08), (2.1, .36, .2), CREAM if colour != CREAM else LEAF, (-14, 0, 0), .04, pat=front(sticker, INK if colour != CREAM else CREAM, (0, 2.74, 3.18), 1.85, fade=0), **PLAIN)]
    for s in (-1, 1):
        parts += [box((s * .92, .64, 3.42), (.3, .2, .05), "fff3cf", bevel=.02, rough=.22, wear=0), box((s * 1.28, 1.85, 3.15), (.14, .42, .2), INK, bevel=.03), box((s * 1.0, .75, -3.5), (.26, .18, .08), TAIL, rough=.25, wear=0)]
    parts.append(box((0, .75, -3.56), (.5, .16, .03), CREAM, pat=letters(plate, INK, (0, .75, -3.58), (-1, 0, 0), (0, 1, 0), .44, fade=0)))
    parts += [lathe((-.95, 1.0, 1.55), [(.07, 0), (.07, 2.0), (.05, 2.05), (0, 1.95)], CHROME, 7, **PLAIN)]
    return parts + wheels(2.35, 2.35, -1.5, -2.55, r=.5, w=.34, hub=CREAM)


def mixer():
    swirl = lambda p, c: mix(c, TEAL, (((np.arctan2(p[:, 0], p[:, 1] - 2.0) / 2 / np.pi * 3) + p[:, 2] * .28) % 1 < .42).astype(float))
    drum = [(0, 0), (.62, 0), (.8, .25), (1.18, 1.3), (1.18, 2.2), (.62, 3.9), (.66, 3.98), (.5, 3.98), (.42, 3.5), (0, 3.4)]
    parts = truck(YELLOW, "WET 1", "MIXED MESSAGES")
    parts += [lathe((0, 1.72, 1.35), drum, CREAM, 14, (-78, 0, 0), pat=both(swirl, rusty(.3)), rough=.4, wear=.6, under=RUST), box((0, 1.25, 1.35), (1.3, 1.0, .25), INK), box((0, 1.5, -2.7), (1.2, 1.3, .2), INK),
              side([(-3.0, 2.75), (-3.0, 2.6), (-3.75, 1.5), (-3.85, 1.55), (-3.3, 2.8)], .62, YELLOW, **PLAIN), side([(-3.1, 3.3), (-3.2, 2.7), (-3.5, 2.75), (-3.65, 3.3)], 1.0, YELLOW, **PLAIN)]
    return parts, T, {}


def dump_truck():
    parts = truck(TEAL, "DIRT 9", "HOT TAKES")
    sides = [(1.55, 1.05), (1.75, 2.35), (-3.75, 2.35), (-3.45, 1.05)]
    look = PLAIN | dict(pat=rusty(.34))
    parts += [side(sides, .1, YELLOW, s * 1.17, **look) for s in (-1, 1)]
    parts += [box((0, 1.1, -.95), (2.4, .12, 5.0), YELLOW, **look), box((0, 1.72, 1.64), (2.4, 1.3, .1), YELLOW, (-8.5, 0, 0), **look), box((0, 1.7, -3.58), (2.4, 1.3, .1), YELLOW, (-13, 0, 0), pat=both(rusty(.3), letters("LOAD OF\nFACTS", INK, (0, 1.75, -3.69), (-1, 0, 0), (0, 1, 0), 1.3)), rough=.4),
              blob((0, 1.75, -1.0), (1.12, .95, 2.45), "9a7352", 11, 6, lump=.25, seed=5, flat=True)]
    for z in spread(1.2, -3.1, 5):
        for s in (-1, 1): parts.append(box((s * 1.25, 1.7, z), (.09, 1.3, .13), YELLOW, **look))
    return parts, T, {}


def excavator():
    tread = lambda p, c: c * np.where(((p[:, 2] + np.where(p[:, 1] > .4, .04, 0)) * 7 % 1 < .28), .5, 1.)[:, None]
    belt = [(1.6, .3), (1.45, .08), (1.2, 0), (-1.2, 0), (-1.45, .08), (-1.6, .3), (-1.6, .5), (-1.45, .72), (-1.2, .8), (1.2, .8), (1.45, .72), (1.6, .5)]
    parts = []
    for s in (-1, 1):
        parts.append(side(belt, .52, RUBBER, s * 1.0, pat=tread, rough=.85, wear=.5, under="77737c"))
        for z in (-1.15, -.4, .4, 1.15): parts.append(lathe((s * 1.22, .4, z), [(.24, 0), (.24, .06), (.12, .08), (0, .08)], STEEL, 8, (0, 0, -90 * s), **PLAIN))
    paint = PLAIN | dict(pat=rusty(.3))
    parts += [box((0, .55, 0), (1.5, .4, 1.6), INK), disc((0, .72, 0), .75, .22, INK, 12), box((0, 1.02, -.25), (2.3, .2, 2.9), YELLOW, bevel=.04, **paint),
              box((.0, 1.52, -1.25), (2.3, .9, 1.0), YELLOW, bevel=.1, **(PLAIN | dict(pat=both(rusty(.3), letters("DIG YOUR\nOWN HOLE", INK, (0, 1.52, -1.75), (-1, 0, 0), (0, 1, 0), 1.3))))), box((.55, 1.45, -.2), (1.1, .7, 1.2), YELLOW, bevel=.06, pat=lambda p, c: c * np.where((p[:, 1] < 1.65) & (p[:, 1] > 1.25) & ((p[:, 1] * 11) % 1 < .45) & (np.abs(p[:, 2] + .2) < .45), .45, 1.)[:, None], rough=.4, under=RUST)]
    o = [(1.05, 1.1), (1.05, 1.9), (.8, 2.6), (-.45, 2.6), (-.5, 1.1)]
    parts.append(recolour(cabin(o, .95, (.1,), 1.45, 2.6, tint=False), YELLOW)); parts[-1].v[:, 0] -= .62
    shape, pat = parts[-1].d, parts[-1].pat
    parts[-1].d = lambda p: shape(p + V(.62, 0, 0)); parts[-1].pat = lambda p, c: pat(p + V(.62, 0, 0), c)
    boom = [(.35, 1.25), (.75, 1.15), (1.45, 2.85), (3.3, 3.0), (3.45, 2.75), (3.35, 3.35), (1.3, 3.35)]
    boom = [(.3, 1.3), (.75, 1.2), (1.6, 2.75), (3.3, 2.65), (3.35, 2.95), (1.35, 3.25)]
    stick = [(3.1, 3.1), (3.5, 3.15), (3.95, 1.25), (3.7, 1.15)]
    bucket = [(3.95, 1.45), (3.55, 1.35), (3.0, .95), (2.75, .42), (2.95, .12), (3.25, .1), (3.1, .45), (3.35, .85), (3.85, 1.0)]
    parts += [side(boom, .34, YELLOW, .15, **paint), side(stick, .26, YELLOW, .15, **paint), side(bucket, .95, STEEL, .15, pat=rusty(.45), wear=.8, under="d8dbde")]
    parts += [tube([(.15 + s * .28, 1.35, 1.0), (.15 + s * .22, 2.6, 1.75)], .06, CHROME, 6, rough=.25) for s in (-1, 1)] + [tube([(.15, 3.4, 1.9), (.15, 3.35, 3.2)], .06, CHROME, 6, rough=.25)]
    parts += [box((.15 + x, .1, 3.3), (.1, .09, .22), CREAM, (12, 0, 0)) for x in (-.38, -.13, .13, .38)] + [lathe((.85, 1.95, -1.3), [(.07, 0), (.07, .55), (0, .5)], INK, 7), lathe((-.62, 2.6, -.1), [(.1, 0), (.1, .08), (.07, .16), (0, .17)], "ff9a2e", 8, glow=1)]
    return parts, T, {}


def forklift():
    paint = PLAIN | dict(pat=rusty(.28))
    hazard = lambda p, c: mix(c, INK, ((p[:, 2] < -.9) & (((p[:, 0] + p[:, 1]) / .2) % 2 < 1)).astype(float))
    body = [(.75, .3), (.75, .75), (.35, .78), (.25, .62), (-.35, .62), (-.45, 1.05), (-1.05, 1.0), (-1.15, .8), (-1.15, .3)]
    parts = [side(body, 1.25, YELLOW, pat=both(hazard, rusty(.28)), **PLAIN), box((0, .98, -.05), (.62, .14, .55), INK, bevel=.04), box((0, 1.28, -.38), (.62, .55, .14), INK, (-10, 0, 0), .04), box((0, .8, -.05), (.5, .3, .45), INK),
             box((0, 2.3, -.1), (1.3, .09, 1.35), YELLOW, bevel=.03, pat=both(rusty(.25), top("CERTIFIED", INK, (0, 2.345, -.1), 1.05, fade=.1)), **PLAIN)]
    for x in (-.56, .56): parts += [tube([(x, .75, .68), (x, 2.28, .42)], .045, INK, 6, False), tube([(x, 1.0, -.95), (x, 2.28, -.62)], .045, INK, 6, False)]
    for x in (-.36, .36): parts.append(box((x, 1.3, .98), (.12, 2.4, .16), INK, rough=.5, wear=.7, under=STEEL))
    for y in (.45, 1.3, 2.42): parts.append(box((0, y, .98), (.84, .12, .12), INK, wear=.7, under=STEEL))
    parts.append(box((0, .55, 1.1), (1.05, .5, .07), STEEL, **PLAIN))
    for x in (-.32, .32): parts += [box((x, .5, 1.18), (.15, .8, .07), STEEL, wear=.8, under="dfe3e6"), box((x, .13, 1.72), (.15, .06, 1.1), STEEL, wear=.8, under="dfe3e6")]
    for i in range(3): parts.append(box((-.42 + i * .42, .3, 1.75), (.2, .04, 1.1), WOOD, pat=grain(2)))
    for z in (1.3, 2.2): parts.append(box((0, .24, z), (1.1, .08, .14), WOOD, pat=grain()))
    parts += [box((.02, .55, 1.72), (.85, .46, .8), "c79a63", (0, 6, 0), pat=front("LOOSE\nSCREWS", "7a3426", (.06, .55, 2.12), .55), under="e6c89a"), tube([(0, .78, .5), (0, 1.15, .32)], .03, INK, 5),
              tube([(.17 * np.sin(a), 1.17 + .07 * np.cos(a), .32 + .15 * np.cos(a)) for a in np.linspace(0, 2 * np.pi, 8)], .022, INK, 4, False),
              lathe((.45, 2.34, -.5), [(.08, 0), (.08, .08), (.05, .14), (0, .15)], "ff9a2e", 7, glow=1)]
    return parts + wheels(1.35, .55, r=.3, w=.26, hub=CREAM, sides=10) + wheels(1.25, -.75, r=.24, w=.22, hub=CREAM, sides=10), T, {}


# ---- service vehicles, all from invented departments ----

def police():
    """The Tone Police."""
    W = 1.85
    doors = lambda p, c: mix(c, CREAM, ((p[:, 2] < .95) & (p[:, 2] > -.95)).astype(float))
    livery = both(doors, flank("TONE POLICE", INK, W, .7, 0., 1.55), letters("WATCH YOUR TONE", CREAM, (0, .92, -1.85), (-1, 0, 0), (0, 0, 1), 1.1, fade=0))
    roof = both(lambda p, c: mix(c, CREAM, np.ones(len(p))), top("11", INK, (0, 1.44, -.5), .5, fade=0))
    parts, size, more = sedan("3a3846", livery, roof, "SHHH", None, **PLAIN)
    parts += lights(1.46, -.02, 1.15, BLUE, AMBER) + [tube([(s * .45, .3, 2.34), (s * .45, .88, 2.36)], .035, INK, 5) for s in (-1, 1)] + [tube([(-.6, .66, 2.37), (.6, .66, 2.37)], .035, INK, 5)]
    return parts, size, more


def taxi():
    livery = both(checks(.84, INK, 1.85, .05, CREAM), flank("GUILT TRIPS", INK, 1.85, .62, 0., 1.4))
    parts, size, more = sedan(YELLOW, livery, None, "FARE 1", "HOW IS MY\nAPOLOGY", **PLAIN)
    return parts + [box((0, 1.53, -.1), (.8, .2, .26), CREAM, bevel=.04, pat=both(front("TAXI", INK, (0, 1.53, .03), .5, fade=0), letters("TAXI", INK, (0, 1.53, -.23), (-1, 0, 0), (0, 1, 0), .5, fade=0)), wear=0)], size, more


def van_front(W, colour, top_y=2.1, more=None):
    """The nose and cab shared by the ambulance and the mail van."""
    low = [(2.6, .42), (2.62, .8), (2.5, 1.02), (1.75, 1.2), (.6, 1.2), (.6, .42)] + arch(1.75, .47, .42)[::-1]
    glass = [(1.8, 1.16), (1.05, top_y), (.55, top_y), (.55, 1.16)]
    paint = seams(1.45, .66, low=.5, W=W, hood=1.8, axles=(1.75,), r=.47, extra=both(more, rusty(.2)) if more else rusty(.2))
    return [side(low, W, colour, pat=paint, **PLAIN), cabin(glass, W - .1, (), 1.2, top_y, colour, **PLAIN)]


def ambulance():
    """Emotional Aid, with a heart in place of any real sign."""
    W, B = 1.95, 2.25
    def heart(p, c):
        for z0, x0 in ((-2.0, 1), (-2.0, -1)):
            u, v = (p[:, 2] - z0) / .34, (p[:, 1] - 2.05) / .34 + .1
            on = ((u ** 2 + v ** 2 - .55) ** 3 - u ** 2 * v ** 3 < 0) & (np.abs(p[:, 0]) > B / 2 - .03)
            c = mix(c, PLUM, on.astype(float))
        u, v = p[:, 0] / .5, -(p[:, 2] + 1.15) / .5 + .1
        return mix(c, PLUM, (((u ** 2 + v ** 2 - .55) ** 3 - u ** 2 * v ** 3 < 0) & (p[:, 1] > 2.6)).astype(float))
    livery = both(band(1.02, 1.4, TEAL, B, 9), heart, flank("EMOTIONAL AID", CREAM, B, 1.21, -1.0, 2.5), flank("DEEP BREATHS", INK, B, 1.95, -.45, 1.5), letters("FEELINGS\nFIRST", INK, (0, 2.0, -2.72), (-1, 0, 0), (0, 1, 0), 1.3, fade=.1), rusty(.16))
    back = [(.62, .5), (.62, 2.5), (.5, 2.66), (-2.6, 2.66), (-2.72, 2.55), (-2.72, .5)] + arch(-1.6, .47, .5)[::-1]
    parts = van_front(W, CREAM, more=band(.86, 1.06, TEAL, W)) + [side(back, B, CREAM, pat=livery, **PLAIN), under(5.1, W)] + trim(5.2, W, .78, "ICU2", None) + mirrors(W, 1.35, 1.35) + wheels(W + .1, 1.75, -1.6, r=.4, w=.27)
    parts += lights(2.14, .95, 1.3, BLUE, AMBER) + [box((s * .85, 2.45, .64), (.3, .16, .05), BLUE if s < 0 else AMBER, rough=.25, wear=0) for s in (-1, 1)]
    return parts, T, {}


def mail_van():
    W = 1.95
    livery = both(lambda p, c: mix(c, YELLOW, (np.abs(p[:, 1] - 1.02 - np.maximum(-p[:, 2] - 1.4, 0) * .5) < .07) * (np.abs(p[:, 0]) > W / 2 - .05)), flank("UNREAD MAIL", CREAM, W, 1.55, -.9, 2.3), top("RETURN\nTO SENDER", CREAM, (0, 2.2, -1.0), 1.4, fade=.1), letters("YOU WON'T\nLIKE IT", CREAM, (0, 1.6, -2.62), (-1, 0, 0), (0, 1, 0), 1.2, fade=.1), rusty(.2))
    back = [(.72, .42), (.72, 2.1), (.55, 2.2), (-2.5, 2.2), (-2.62, 2.05), (-2.62, .42)] + arch(-1.6, .47, .42)[::-1]
    parts = van_front(W, NAVY, more=lambda p, c: mix(c, YELLOW, (np.abs(p[:, 1] - 1.02) < .07) * (np.abs(p[:, 0]) > W / 2 - .05))) + [side(back, W, NAVY, pat=livery, **PLAIN), under(5.1, W)]
    parts += trim(5.2, W, .78, "SPAM", None) + mirrors(W, 1.35, 1.35) + wheels(W, 1.75, -1.6, r=.4, w=.26, hub=CREAM)
    parts += [box((.3, .12, -3.05), (.34, .02, .24), CREAM, (0, 25, 0)), box((-.35, .1, -3.2), (.34, .02, .24), "d8c9a4", (0, -35, 0))]
    return parts, T, {"warp": squeeze(1.2, .06, .02)}


def fire_truck():
    """Puts out hot takes. Lime, because red means danger in this game."""
    W = 2.4
    def shutters(p, c):
        y, z = p[:, 1], p[:, 2]
        on = (np.abs(p[:, 0]) > W / 2 - .03) & (y > 1.15) & (y < 2.05) & ((np.abs(z - .55) < .6) | (np.abs(z + 2.75) < .55))
        return mix(mix(c, "a9b1b9", on.astype(float)), "6c737c", (on & ((y * 9) % 1 < .25)).astype(float))
    livery = both(shutters, band(.82, 1.0, CREAM, W), flank("HOT TAKES", INK, W, 2.25, -1.1, 2.3), flank("DEPT", INK, W, 1.6, -1.1, 1.1), rusty(.16))
    back = [(1.35, .5), (1.35, 2.45), (-3.5, 2.45), (-3.5, .5)] + arch(-1.95, .58, .5)[::-1]
    front_ = [(3.6, .5), (3.6, 1.5), (3.45, 2.5), (1.4, 2.5), (1.4, .5)] + arch(2.45, .58, .5)[::-1]
    nose = cabin(front_, W, (1.75, 2.75), 1.45, 2.5, LIME, both(lambda p, c: mix(c, CREAM, (p[:, 1] > 1.42).astype(float)), band(.82, 1.0, CREAM, W), top("99", INK, (0, 2.5, 2.1), .8, fade=0)), **PLAIN)
    parts = [nose, side(back, W, LIME, pat=livery, **PLAIN), box((0, .6, 0), (1.6, .35, 6.6), INK), box((0, .58, 3.72), (2.45, .34, .3), CHROME, bevel=.05, **PLAIN), box((0, 1.08, 3.6), (1.2, .42, .08), INK, pat=lambda p, c: mix(c, CHROME, ((p[:, 1] * 12) % 1 < .35).astype(float))),
             box((0, .95, -3.52), (2.3, .5, .06), YELLOW, pat=lambda p, c: mix(c, INK, (((np.abs(p[:, 0]) + p[:, 1]) / .3) % 1 < .5).astype(float))), box((0, 1.75, -3.53), (1.6, .8, .04), CREAM, pat=letters("COOL\nIT", INK, (0, 1.75, -3.56), (-1, 0, 0), (0, 1, 0), .9, fade=0))]
    for s in (-1, 1):
        parts += [box((s * .9, 1.05, 3.62), (.3, .26, .08), "fff3cf", bevel=.02, rough=.22, wear=0), box((s * 1.0, 1.3, -3.55), (.2, .3, .08), TAIL, rough=.25, wear=0), box((s * 1.28, 1.95, 3.35), (.14, .42, .2), INK, bevel=.03)]
    for x in (.25, .8): parts.append(box((x, 2.72, -1.1), (.07, .1, 5.0), CHROME, (1.5, 0, 0), **PLAIN))
    for z in spread(1.1, -3.3, 9): parts.append(box((.52, 2.72 + (z + 1.1) * -.026, z), (.5, .05, .06), CHROME, rough=.4))
    parts += [lathe((-.6, 2.44, -1.9), [(0, 0), (.42, 0), (.42, .1), (.16, .12), (.16, .3), (.42, .32), (.42, .42), (0, .42)], "c7a46a", 10, rough=.9), box((-.6, 2.52, .2), (.7, .2, 1.3), "a9b1b9", bevel=.03, **PLAIN)]
    parts += lights(2.55, 3.05, 1.6, BLUE, AMBER) + wheels(W, 2.45, -1.95, r=.5, w=.34, hub=CREAM)
    return parts, T, {}


def garbage_truck():
    parts = truck(CREAM, "P.U.", "BAD IDEAS")
    hopper = [(1.6, .95), (1.6, 2.55), (1.2, 2.85), (-2.3, 2.85), (-3.3, 2.4), (-3.75, 1.5), (-3.6, .8)]
    livery = both(rusty(.3), flank("BAD IDEAS", CREAM, 2.36, 2.05, -.6, 2.6), flank("PICKED UP DAILY", CREAM, 2.36, 1.45, -.6, 2.4), top("RECYCLED\nOPINIONS", CREAM, (0, 2.85, -.5), 1.9, fade=.1))
    parts += [side(hopper, 2.3, LEAF, pat=livery, **PLAIN), box((0, 1.5, -3.72), (1.9, .95, .2), INK, (-22, 0, 0)), box((0, .78, -3.75), (2.3, .1, .45), STEEL, **PLAIN)]
    for z in (1.1, -1.95): parts += [box((0, 1.9, z), (2.44, 1.94, .14), LEAF, bevel=.03, pat=rusty(.35), **PLAIN)]
    for x, y, c, k in ((-.5, 1.55, INK, 1), (.15, 1.45, "55525c", 2), (.6, 1.6, PLUM, 3)): parts.append(blob((x, y, -3.75), (.34, .34, .32), c, 8, 6, lump=.15, seed=k, rough=.35))
    return parts, T, {}


def tow_truck():
    parts = truck(PLUM, "GOTCHA", "CANCELLED")
    deck = lambda p, c: c * np.where((p[:, 2] * 3.2) % 1 < .09, .75, 1.)[:, None]
    hazard = lambda p, c: mix(c, INK, (((p[:, 2] + p[:, 1]) / .36) % 1 < .5).astype(float))
    parts += [box((0, 1.12, -1.1), (2.4, .14, 5.5), "77737f", pat=both(deck, top("TOWED FOR\nYOUR OPINION", YELLOW, (0, 1.19, -1.6), 2.1, fade=.1)), rough=.7, wear=.6, under=STEEL), box((0, 1.7, 1.62), (2.4, 1.1, .12), YELLOW, bevel=.03, pat=rusty(.25), **PLAIN)]
    parts += [box((s * 1.2, 1.18, -1.1), (.12, .22, 5.5), YELLOW, pat=hazard, **PLAIN) for s in (-1, 1)]
    parts += [lathe((-.2, 1.38, 1.2), [(0, 0), (.2, 0), (.2, .04), (.11, .05), (.11, .35), (.2, .36), (.2, .4), (0, .4)], STEEL, 9, (0, 0, -90), **PLAIN), tube([(0, 1.3, 1.1), (.05, 1.24, .2), (.12, 1.22, -.7)], .025, INK, 4), box((0, .8, -3.75), (2.2, .16, .2), INK)]
    return parts + lights(2.62, 2.5, 1.5, AMBER, AMBER), T, {}


def coach(L, W, H, colour, sill, top_sill, more, posts=1.05, nose=0.):
    """A bus body along z: windows in a row, a windscreen and a door."""
    f, b = L / 2 - nose, -L / 2
    o = [(f, .5), (f, sill), (f - .12, H - .15), (f - .3, H), (b + .2, H), (b, H - .2), (b, .5)]
    def panes(p, c):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        c = more(p, c)
        row = (x > W / 2 - .03) & (y > sill) & (y < top_sill) & (((z - f) % posts) > .11) & (z < f - .15) & (z > b + .25)
        end = (x < W / 2 - .14) & (y > sill - (.25 if not nose else 0)) & (y < top_sill + .03) & ((z > f - .28) | (z < b + .05))
        end &= (z < 0) | (x > .025)
        c = mix(c, GLASS, (row | end).astype(float))
        return mix(c, "4f7f90", ((row | end) & ((z + y + p[:, 0] * .5) % 1.7 < .2)) * .75)
    return o, lambda arches: side(o + sum((arch(z, .57, .5)[::-1] for z in sorted(arches)), []), W, colour, pat=panes, **PLAIN)


def school_bus():
    L, W, H = 8.2, 2.35, 2.8
    livery = both(band(1.28, 1.34, INK, W), band(.92, .98, INK, W), flank("UNLEARNING UNIVERSITY", INK, W, 1.13, -1.2, 4.2), top("NO WRONG\nANSWERS", INK, (0, H, -1.3), 2.0, fade=.15), letters("UNSCHOOL BUS", INK, (0, 2.62, -L / 2), (-1, 0, 0), (0, 1, 0), 1.7, fade=0), rusty(.2))
    _, body = coach(L, W, H, YELLOW, 1.5, 2.25, livery, 1.0, 1.35)
    hood = [(4.1, .55), (4.12, 1.15), (3.95, 1.42), (2.7, 1.62), (2.7, .55)] + arch(3.2, .55, .55)[::-1]
    grille = lambda p, c: mix(c, CHROME, ((p[:, 1] * 12) % 1 < .35).astype(float))
    parts = [body((-2.1,)), side(hood, 1.9, YELLOW, pat=seams(3.9, 2.75, low=.6, W=1.9, axles=(3.2,), r=.55, extra=rusty(.25)), **PLAIN), box((0, .95, 4.1), (.95, .5, .06), INK, pat=grille), box((0, .55, 4.15), (2.3, .26, .16), INK, bevel=.04, **PLAIN), box((0, .55, -4.15), (2.3, .26, .14), INK, bevel=.04, **PLAIN), box((0, .6, -.5), (1.6, .3, 6.8), INK),
             box((1.34, 1.75, .9), (.42, .42, .04), CREAM, pat=front("GO?", INK, (1.34, 1.75, .92), .32, fade=0)), box((0, 2.62, 2.66), (1.5, .24, .06), CREAM, pat=front("UNSCHOOL", INK, (0, 2.62, 2.69), 1.2, fade=0))]
    for s in (-1, 1): parts += [box((s * .72, 1.0, 4.08), (.26, .26, .08), "fff3cf", bevel=.02, rough=.22, wear=0), box((s * .98, 2.62, 2.66), (.2, .2, .1), AMBER, rough=.25, wear=0), box((s * .95, 1.35, -4.1), (.22, .22, .06), TAIL, rough=.25), box((s * 1.2, 1.75, 3.0), (.1, .34, .2), INK), tube([(s * 1.2, 1.7, 2.95), (s * .95, 1.35, 3.3)], .025, INK, 4)]
    parts += [box((0, H + .04, z), (.7, .1, .6), "d9a226", bevel=.03) for z in (1.2, -3.2)]
    return parts + wheels(2.2, 3.2, -2.1, r=.48, w=.32, hub=CREAM), T, {}


def city_bus():
    L, W, H = 8.8, 2.45, 2.85
    livery = both(band(.5, 1.0, NAVY, W, 9), band(1.04, 1.12, TEAL, W, 9), flank("PRIVATE REGRETS", CREAM, W, .76, .05, 2.9), top("ROUTE 404", NAVY, (0, H, -.2), 2.1, fade=.15), rusty(.16))
    _, body = coach(L, W, H, CREAM, 1.35, 2.3, livery, 1.25)
    parts = [body((-2.45, 2.55)), box((0, .6, 0), (1.6, .3, 8), INK), box((0, .58, 4.45), (2.4, .28, .14), INK, bevel=.04, **PLAIN), box((0, .58, -4.45), (2.4, .28, .14), INK, bevel=.04, **PLAIN),
             box((0, 2.56, 4.33), (1.9, .3, .1), INK, pat=front("NOT MY STOP", "ffb84a", (0, 2.56, 4.38), 1.6, fade=0), wear=0), box((0, 1.5, -4.42), (1.7, .75, .05), YELLOW, pat=letters("THIS BUS\nIS A SAFE SPACE", INK, (0, 1.5, -4.45), (-1, 0, 0), (0, 1, 0), 1.5, fade=0)),
             box((0, H + .12, -2.9), (1.5, .28, 1.5), "d8d2c6", bevel=.06, pat=lambda p, c: c * np.where(((p[:, 0] * 9) % 1 < .3) & (p[:, 1] > H + .2), .6, 1.)[:, None]), box((0, H + .05, 2.2), (.7, .12, .7), "d8d2c6", bevel=.03)]
    for s in (-1, 1): parts += [box((s * .88, .88, 4.4), (.4, .18, .06), "fff3cf", bevel=.02, rough=.22, wear=0), box((s * 1.02, 1.3, -4.42), (.2, .5, .06), TAIL, rough=.25), box((s * 1.36, 1.95, 4.35), (.14, .45, .22), INK, bevel=.03), tube([(s * 1.3, 2.2, 4.35), (s * 1.05, 2.45, 4.25)], .025, INK, 4)]
    return parts + wheels(2.28, 2.55, -2.45, r=.48, w=.32, hub=STEEL), T, {}


# ---- two wheels ----
def ring(z, r, t, x=0., n=12): return tube([(x, r + t + r * np.sin(a), z + r * np.cos(a)) for a in np.linspace(0, 2 * np.pi, n + 1)], t, RUBBER, 5, False, rough=.85, wear=.1)


def lean(angle, turn=0.):
    a = np.radians(angle)
    return lambda p: np.stack([p[:, 0] * np.cos(a) + p[:, 1] * np.sin(a), -p[:, 0] * np.sin(a) * .0 + p[:, 1] * np.cos(a), p[:, 2]], 1)


def motorbike():
    parts = []
    for z, w in ((.78, .09), (-.72, .12)):
        parts.append(lathe((-w, .35, z), [(.2, 0), (.3, 0), (.35, .04), (.35, 2 * w - .04), (.3, 2 * w), (.2, 2 * w)], RUBBER, 12, (0, 0, -90), rough=.85, wear=.1))
        parts.append(lathe((-.03, .35, z), [(0, 0), (.22, 0), (.22, .06), (0, .06)], CHROME, 10, (0, 0, -90), pat=lambda p, c, z=z: c * np.where((np.arctan2(p[:, 1] - .35, p[:, 2] - z) / 2 / np.pi * 6) % 1 < .6, .4, 1.)[:, None], rough=.3))
    steel = dict(rough=.3, wear=.5, under=RUST)
    for x in (-.11, .11): parts.append(tube([(x, .35, .78), (x, .98, .48)], .03, CHROME, 6, **steel))
    parts += [blob((0, .85, .17), (.19, .17, .36), WHITE, 9, 6, pat=lambda p, c: mix(c, INK, (np.abs(p[:, 0]) < .035).astype(float)), **PAINT), box((0, .82, -.35), (.28, .12, .6), INK, (4, 0, 0), .05), box((0, .87, -.68), (.22, .1, .3), INK, (18, 0, 0), .04),
              box((0, .48, .05), (.3, .36, .44), "565560", bevel=.05, pat=lambda p, c: c * np.where((p[:, 1] * 22) % 1 < .4, .55, 1.)[:, None], **steel), box((0, .72, -.75), (.2, .05, .5), WHITE, (-14, 0, 0), .02, **PAINT), box((0, .74, .8), (.16, .04, .42), WHITE, (14, 0, 0), .015, **PAINT),
              tube([(.18, .42, .18), (.2, .25, -.05), (.2, .3, -.85)], .05, CHROME, 7, **steel), tube([(-.42, 1.05, .3), (-.2, 1.1, .47), (.2, 1.1, .47), (.42, 1.05, .3)], .024, INK, 5), tube([(-.08, .5, -.1), (-.13, .35, -.72)], .03, INK, 5), tube([(.08, .5, -.1), (.13, .35, -.72)], .03, INK, 5),
              lathe((0, .93, .5), [(0, 0), (.1, .02), (.12, .1), (.1, .13), (0, .13)], "fff3cf", 9, (90, 0, 0), rough=.25), tube([(-.1, .3, -.1), (-.3, .04, -.16)], .018, INK, 4)]
    return parts, T // 2, {"warp": lean(-7)}


def bicycle():
    parts = []
    for z in (.55, -.55):
        parts.append(ring(z, .31, .028))
        for a in (0, 60, 120): parts.append(box((0, .338, z), (.012, .6, .016), CHROME, (a, 0, 0), rough=.3, wear=0))
        parts.append(disc((0, .31, z), .045, .055, STEEL, 6))
    frame = dict(**PAINT)
    b, s, h = (0, .32, -.05), (0, .82, -.2), (0, .8, .36)
    for path in ([b, s], [s, h], [b, h], [b, (0, .338, -.55)], [(0, .74, -.17), (0, .338, -.55)], [(0, .88, .34), (0, .338, .55)]): parts.append(tube(path, .026, WHITE, 6, **frame))
    parts += [box((0, .87, -.22), (.15, .05, .27), INK, (4, 0, 0), .02), tube([(-.28, .94, .2), (-.24, .98, .32), (.24, .98, .32), (.28, .94, .2)], .018, INK, 5), disc((.03, .32, -.05), .09, .02, STEEL, 8), box((.09, .2, -.05), (.1, .025, .07), INK), box((-.09, .44, -.05), (.1, .025, .07), INK),
              box((0, .8, .58), (.34, .22, .24), "b98a52", (0, 0, 0), .02, pat=lambda p, c: c * np.where((((p[:, 0] + p[:, 2]) * 22) % 1 < .3) | ((p[:, 1] * 22) % 1 < .3), .55, 1.)[:, None], under="e0bd88"), box((0, .6, -.84), (.1, .07, .03), TAIL)]
    return parts, T // 2, {"warp": lean(-9)}


def scooter():
    return [box((0, .13, -.08), (.17, .05, .72), WHITE, bevel=.015, **PAINT), box((0, .158, -.1), (.13, .01, .55), INK), tube([(0, .15, .28), (0, .24, .4), (0, 1.05, .28)], .032, WHITE, 7, **PAINT), tube([(-.25, 1.04, .26), (.25, 1.04, .26)], .024, INK, 6),
            box((0, 1.07, .28), (.1, .05, .08), "7dff9a", bevel=.01, glow=1), box((0, .22, -.44), (.1, .03, .2), INK, (25, 0, 0)), box((0, .62, .36), (.13, .2, .05), YELLOW, (-9, 0, 0), .01, pat=front("RENT\nME", INK, (0, .62, .39), .1, fade=0))] + \
        [lathe((-.035, .1, z), [(0, 0), (.08, 0), (.1, .015), (.1, .055), (.08, .07), (0, .07)], RUBBER, 10, (0, 0, -90), wear=0) for z in (.42, -.48)], T // 4, {"warp": lean(-8)}


def hoverboard():
    parts = [lathe((s * .21, .1, 0), [(0, 0), (.08, 0), (.1, .02), (.1, .09), (.07, .11), (0, .1)], RUBBER, 11, (0, 0, -90 * s), wear=.1) for s in (-1, 1)]
    for s in (-1, 1): parts += [box((s * .12, .12, 0), (.18, .07, .2), WHITE, (0, 0, s * 3), .025, **PAINT), box((s * .12, .16, 0), (.13, .015, .15), INK, (0, 0, s * 3)), box((s * .11, .12, .1), (.08, .025, .02), "8fe6ff", glow=1), lathe((s * .2, .105, 0), [(.118, 0), (.118, .1), (.1, .11)], WHITE, 11, (0, 0, -90 * s), **PAINT)]
    return parts + [lathe((-.05, .12, 0), [(0, 0), (.04, 0), (.04, .1), (0, .1)], STEEL, 8, (0, 0, -90))], T // 4, {}


def camper():
    """Chad's stolen van."""
    L, W = 5.1, 2.25
    body = [(2.5, .45), (2.55, .95), (2.45, 1.3), (1.95, 2.35), (1.7, 2.62), (-2.45, 2.62), (-2.55, 2.4), (-2.55, .45)] + arch(-1.55, .5, .45)[::-1] + arch(1.6, .5, .45)[::-1]
    def livery(p, c):
        c = mix(c, TEAL, (p[:, 1] < 1.12 + .0 * p[:, 2]).astype(float))
        wave = p[:, 1] - 1.28 - .09 * np.sin(p[:, 2] * 2.1)
        c = mix(c, "e0902f", (np.abs(wave) < .045).astype(float)); c = mix(c, "b5483c", (np.abs(wave + .1) < .045).astype(float))
        flank = np.abs(p[:, 0]) > W / 2 - .012
        y, z = p[:, 1], p[:, 2]
        pane = flank & (((np.abs(y - 1.95) < .27) & ((np.abs(z + 1.55) < .6) | (np.abs(z + .1) < .55))) | ((np.abs(y - 1.9) < .3) & (z > 1.0) & (z < 1.72 - (y - 1.6) * .35)))
        c = mix(c, GLASS, pane.astype(float)); c = mix(c, "4f7f90", (pane & ((z + y) % .9 < .13)) * .75)
        curtain = flank & (np.abs(y - 2.13) < .09) & ((np.abs(z + 1.55) < .6) | (np.abs(z + .1) < .55)); c = mix(c, "b5483c", curtain * (.6 + .4 * ((z * 9) % 1 < .5)))
        screen = ~flank & (np.abs(p[:, 0]) < W / 2 - .12) & (y > 1.42) & (y < 2.28) & (np.abs(z) > 1.5); c = mix(c, GLASS, screen.astype(float)); c = mix(c, "4f7f90", (screen & ((p[:, 0] + y) % .9 < .13)) * .75)
        door = flank & (((np.abs(z - .62) < .011) | (np.abs(z - 1.75) < .011)) & (y < 2.3) & (y > .55)); return rusty(.26)(p, c * np.where(door, .45, 1.)[:, None])
    parts = [side(body, W, CREAM, pat=livery, rough=.35, wear=.6, under=RUST), under(L, W), box((0, .58, 2.6), (2.25, .2, .2), CHROME, bevel=.04, **PLAIN), box((0, .58, -2.62), (2.25, .2, .16), CHROME, bevel=.04, **PLAIN),
             box((0, 1.0, 2.53), (1.1, .2, .05), INK, pat=lambda p, c: mix(c, CHROME, ((p[:, 1] * 20) % 1 < .35).astype(float))), box((.0, 2.76, -.9), (1.4, .28, 1.9), "b5743f", bevel=.05, pat=letters("NOT STOLEN", CREAM, (0, 2.9, -.9), (-1, 0, 0), (0, 0, 1), 1.25, fade=.1), rough=.5, wear=.5),
             lathe((0, 1.55, -2.55), [(0, 0), (.34, 0), (.4, .05), (.4, .2), (.3, .24), (0, .22)], RUBBER, 12, (-90, 0, 0), pat=lambda p, c: mix(c, CREAM, (np.hypot(p[:, 0], p[:, 1] - 1.55) < .26).astype(float))), box((0, .8, -2.57), (.5, .16, .03), CREAM, pat=letters("CHAD 1", INK, (0, .8, -2.59), (-1, 0, 0), (0, 1, 0), .42, fade=0))]
    for s in (-1, 1):
        parts += [lathe((s * .78, 1.0, 2.48), [(.2, 0), (.2, .07), (.17, .09), (0, .1)], "fff0b0", 10, (90, 0, 0), glow=1), box((s * .95, 1.15, -2.56), (.16, .42, .06), TAIL, bevel=.02, rough=.25), box((s * 1.22, 1.75, 1.85), (.2, .3, .1), INK, bevel=.03), tube([(s * .85, 2.66, .5), (s * .85, 2.72, .4), (s * .85, 2.72, -2.2), (s * .85, 2.66, -2.3)], .035, CHROME, 5, False)]
    parts += [box((.45, 2.82, .45), (.55, .4, .4), "c79a63", (0, 14, 0), under="e6c89a"), lathe((-.4, 2.62, .45), [(0, 0), (.16, 0), (.16, .5), (0, .5)], "5f8a5a", 8, pat=rusty(.3)), lathe((.55, 2.7, -2.1), [(0, 0), (.14, 0), (.14, .35), (.09, .42), (0, .42)], CREAM, 8)]
    return parts + wheels(W, 1.6, -1.55, r=.42, w=.28, hub=CREAM), T, {"warp": squeeze(1.3, .06, .03)}


VEHICLES = [sedan, hatchback, suv, minivan, pickup, wreck, mixer, dump_truck, excavator, forklift, police, taxi, ambulance, mail_van, fire_truck, garbage_truck, tow_truck, school_bus, city_bus, motorbike, bicycle, scooter, hoverboard, camper]
CREDIT = "Our own models and paint. Cars and service vehicles after Comrade1280, two-wheelers after SymetrikGames, garden tools after gozdemrl (CC BY 4.0, Sketchfab)"

if __name__ == "__main__":
    run(VEHICLES + GARDEN, "assets/models/vehicles.glb", CREDIT)
