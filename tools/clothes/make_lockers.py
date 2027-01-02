#!/usr/bin/env python3
"""Sculpts the things only one hero can wear, three each, and packs them into one GLB.

    python3 tools/clothes/make_lockers.py     see make_clothes.py for what it needs and how items are measured
"""
import numpy as np
from make_clothes import BACK, FRONT, ROOT, Item, V, arms, box, build, cone, curved, cyl, ell, hexed, lathe, mirror, plate, polygon, star, straps, tor, turned, write


# --- Chad, the foreman

def gold_hardhat():
    it = Item(2200, .0045)
    ridge = lambda p: np.maximum(ell((0, .05, -.004), (.139, .139, .162))(p), np.minimum(np.abs(p[:, 0]), np.abs(np.abs(p[:, 0]) - .055)) - .011)
    it.add("ffc428", ell((0, .05, -.004), (.131, .129, .154)), ridge, k=.006, cut=[box((0, -.05, 0), (.6, .21, .6))], rough=.16)
    it.add("ffc428", lambda p: np.maximum(ell((0, .058, .03), (.155, .05, .205))(p), np.abs(p[:, 1] - .058) - .0055), rough=.16)
    it.add("1d2f6f", curved(plate(star(5, .034, .015, (0, .112)), .012, .153), .2), rough=.3)
    return it


def stop_sign():
    it = Item(1500, .005)
    a = np.radians(22.5 + 45 * np.arange(8)); z = BACK - .035
    eight = lambda r: polygon(np.stack([r * np.cos(a), .03 + r * np.sin(a)], 1))
    it.add("f6f2e6", plate(eight(.275), .012, z), rough=.35)
    it.add("d3161b", plate(eight(.25), .018, z), rough=.35)
    # NOPE, in strokes. The back is seen from behind, so it is written from +x to -x.
    strokes = {"N": [(0, 0, 0, 2), (0, 2, 1, 0), (1, 0, 1, 2)], "O": [(0, 0, 0, 2), (0, 2, 1, 2), (1, 2, 1, 0), (1, 0, 0, 0)], "P": [(0, 0, 0, 2), (0, 2, 1, 2), (1, 2, 1, 1), (1, 1, 0, 1)], "E": [(0, 0, 0, 2), (0, 2, 1, 2), (0, 1, .8, 1), (0, 0, 1, 0)]}
    for i, letter in enumerate("NOPE"):
        put = lambda u, w, i=i: (.187 - i * .104 - u * .062, -.035 + w * .065, z - .012)
        it.add("f6f2e6", *[cone(put(a_, b), put(c, d), .0115, .0115) for a_, b, c, d in strokes[letter]], rough=.35)
    it.add("9aa1ab", box((0, -.06, z + .02), (.03, .5, .016), rd=.004), rough=.4)
    straps(it, "ff7410")
    return it


def caution_tape():
    it = Item(2600, .0055)
    def bars(p):
        t = np.arctan2(p[:, 0], p[:, 2]) * .25 + p[:, 1] * .9
        return np.where((np.floor(t / .055) % 2 == 0)[:, None], hexed("ffd21f"), hexed("17161a"))
    for y, tilt in ((.035, 4), (.0, -5), (.07, -3)):
        it.add("ffd21f", turned(lathe([(.236, -.019), (.236, .019)], .0055, 1.12), (tilt, 0, tilt), (0, y, 0)), paint=bars, rough=.4)
    for x, z, low in ((.17, .17, -.3), (.215, .125, -.21)):
        it.add("ffd21f", turned(box((0, low / 2, 0), (.04, -low, .006), rd=.002), (-6, 40, 0), (x, .03, z)), paint=lambda p: np.where((np.floor((p[:, 1] + p[:, 0]) / .05) % 2 == 0)[:, None], hexed("ffd21f"), hexed("17161a")), rough=.4)
    it.sway = lambda p: np.clip((-.03 - p[:, 1]) / .3, 0, 1)
    return it


# --- Dot, the courier

def wing_helmet():
    it = Item(2800, .0045)
    shell = ell((0, .052, -.008), (.135, .13, .165))
    vents = [box((x, .2, -.02), (.016, .14, .17), rd=.006) for x in (-.07, -.024, .024, .07)]
    it.add("19a994", shell, cut=[box((0, -.06, 0), (.6, .21, .6)), *vents], rough=.25)
    it.add("1d242c", ell((0, .05, -.008), (.126, .122, .156)), cut=[box((0, -.06, 0), (.6, .215, .6))], rough=.8)
    for k, (size, lift) in enumerate(((1., 0.), (.72, .006), (.46, .012))):
        shape = polygon(np.array([(.03, -.02), (-.05, .02), (-.12, .09), (-.2, .2), (-.19, .1), (-.165, .055), (-.15, .03), (-.1, -.01), (-.04, -.03)]) * size)
        wing = lambda p, f=shape, up=lift: (lambda a, b: np.minimum(np.maximum(a, b), 0) + np.hypot(np.maximum(a, 0), np.maximum(b, 0)) - .003)(f(p[:, 2] - .03, p[:, 1] - .075), np.abs(np.abs(p[:, 0]) - .137 - up - .25 * np.maximum(-p[:, 2], 0)) - .004)
        it.add(("f6f2e6", "ffd34d", "f6f2e6")[k], wing, rough=.5)
    return it


def parcel_tower():
    it = Item(2600, .006)
    z = BACK - .115
    boxes = [((0, -.1, z), (.33, .2, .2), 0, "c08a4e", "e7cf96"), ((.012, .085, z + .008), (.27, .155, .18), 7, "a9743c", "e7cf96"), ((-.018, .225, z + .012), (.21, .115, .16), -9, "d09c5e", "19c9b0"), ((.015, .325, z + .018), (.15, .075, .12), 14, "c08a4e", "e0301e"), ((.0, .395, z + .02), (.085, .055, .08), -12, "f1ead8", "e0301e")]
    for at, size, spin, card, tape in boxes:
        band = lambda p, c=at[0], card=card, tape=tape, w=size[0]: np.where((np.abs(p[:, 0] - c) < w * .09)[:, None], hexed(tape), hexed(card))
        it.add(card, turned(box((0, 0, 0), size, rd=.006), (0, spin, 0), at), paint=band, rough=.95)
    it.add("f6f2e6", box((.1, -.07, z - .1), (.09, .06, .006), rd=.001), rough=.9)
    it.add("20262e", *[box((0, y, z - .002), (.34, .016, .215), rd=.004) for y in (-.165, -.035)], rough=.8)
    straps(it, "20262e")
    return it


def bum_bag():
    it = Item(2200, .005)
    it.add("20262e", lathe([(.229, .025), (.229, .06)], .006, 1.12), rough=.8)
    it.add("ff4f86", lambda p: np.maximum(ell((0, .03, .245), (.165, .092, .085))(p), .2 - p[:, 2]), rough=.35)
    it.add("19c9b0", lambda p: np.maximum(ell((0, .008, .272), (.12, .058, .076))(p), .2 - p[:, 2]), rough=.35)
    it.add("ffd34d", *[cone((x, .078 - 2. * x * x, .318 - abs(x) * .3), (x + .02, .078 - 2. * (x + .02) ** 2, .318 - abs(x + .02) * .3), .0045, .0045) for x in np.arange(-.08, .07, .02)], rough=.3)
    it.add("ffd34d", cone((.088, .06, .294), (.1, .02, .3), .006, .009), rough=.3)
    return it


# --- Mark, the night shift

def nightcap():
    it = Item(2600, .005)
    line = [V(0, .1, 0), V(-.01, .21, -.03), V(-.075, .27, -.07), V(-.15, .225, -.11), V(-.185, .12, -.13)]
    wide = [.128, .09, .06, .037, .018]
    def paint(p):
        far = np.stack([np.linalg.norm(p - q, axis=1) - r for q, r in zip(line, wide)]).argmin(0)
        t = p[:, 1] * np.where(far < 2, 1, -1) + np.where(far < 2, 0, .5)
        return np.where((np.floor(t / .034) % 2 == 0)[:, None], hexed("6f5bd6"), hexed("f1eefc"))
    it.add("6f5bd6", ell((0, .07, -.004), (.131, .1, .155)), *[cone(a, b, r, s) for a, b, r, s in zip(line, line[1:], wide, wide[1:])], k=.03, cut=[box((0, -.06, 0), (.6, .22, .6))], paint=paint, rough=.95)
    it.add("f8f4ff", tor((0, .06, -.004), .142, .02, sq=(.95, 1.1)), rough=.98)
    it.add("f8f4ff", lambda p: ell((-.19, .09, -.133), (.032, .032, .032))(p) + .003 * np.sin(p[:, 0] * 260) * np.sin(p[:, 1] * 250) * np.sin(p[:, 2] * 240), rough=.98)
    it.sway = lambda p: np.clip((-.06 - p[:, 0]) / .13, 0, 1) * np.clip((.27 - p[:, 1]) / .15, 0, 1) * .5
    return it


def visor():
    it = Item(1600, .004)
    it.add("f1eff8", curved(box((0, .0, FRONT + .03), (.19, .096, .08), rd=.022), .28), rough=.25)
    it.add("15131f", curved(box((0, .0, FRONT + .066), (.166, .07, .016), rd=.007), .28), rough=.08)
    for m in (1, -1):  # Two sleepy eyes: closed, with the odd z
        it.add("49f0c0", *[curved(cone((m * (.042 + .018 * np.cos(a)), .002 - .013 * np.sin(a), FRONT + .0745), (m * (.042 + .018 * np.cos(b)), .002 - .013 * np.sin(b), FRONT + .0745), .0032, .0032), .28) for a, b in zip(np.linspace(0, np.pi, 6), np.linspace(0, np.pi, 6)[1:])], glow=True)
    it.add("2b2740", mirror(box((.112, .0, .03), (.012, .034, .2), rd=.004)), rough=.9)
    it.add("2b2740", lathe([(.131, -.016), (.131, .016)], .005, .9), cut=[box((0, 0, .2), (.5, .5, .36))], rough=.9)
    return it


def server_pack():
    it = Item(2400, .005)
    z = BACK - .09
    it.add("2a2836", box((0, .0, z), (.3, .42, .16), rd=.012), rough=.5)
    for i, y in enumerate(np.linspace(-.155, .155, 5)):
        it.add("4b4860", box((0, y, z - .078), (.262, .058, .02), rd=.004), rough=.35)
        for k in range(4):
            colour = ("49f0c0", "8f7bff", "49f0c0", "ff4f5e", "ffc81f")[(i * 3 + k) % 5]
            it.add(colour, ell((-.108 + k * .024, y, z - .09), (.0068, .0068, .006)), glow=True)
        it.add("1a1822", box((.055, y, z - .088), (.12, .012, .008), rd=.002), box((.055, y - .017, z - .088), (.12, .006, .008), rd=.001), rough=.6)
    for a, b, c, colour in ((.1, .19, .04, "8f7bff"), (.06, .2, -.02, "49f0c0")):
        it.add(colour, tor((a, .2, z + .02), .045, .008, (90, 0, c * 400)), rough=.4)
    it.add("c9cdd6", cone((-.11, .2, z), (-.13, .38, z - .01), .005, .003), rough=.3)
    it.add("ff4f5e", ell((-.13, .385, z - .01), (.011, .011, .011)), glow=True)
    straps(it, "2a2836")
    return it


# --- Roxy, the champion

def laurel():
    it = Item(3000, .0045)
    for i in range(11):
        for m in (1, -1):
            a = np.radians(14 + i * 14.5) * m
            at = V(.128 * np.sin(a), .066 + .0016 * i, .147 * np.cos(a) - .004)
            for up in (1, -1):
                leaf = ell((0, 0, 0), (.0065, .0125, .034))
                it.add("ffc428" if (i + (up > 0)) % 2 else "ffdf70", turned(leaf, (-34 * up, np.degrees(a) - 96 * m, 0), at + V(.008 * np.sin(a), up * .013, .008 * np.cos(a))), rough=.2)
    it.add("d99a1c", tor((0, .068, -.004), .13, .0045, sq=(.99, 1.13)), rough=.25)
    it.add("ff4fa3", ell((0, .078, .152), (.016, .016, .01)), rough=.1)
    return it


def trophy_pack():
    it = Item(3000, .0055)
    z = BACK - .12
    cup = lathe([(.0, .02), (.05, .03), (.085, .08), (.098, .15), (.105, .24)], .008)
    solid = lambda p: np.maximum(ell((0, .2, 0), (.1, .19, .1))(p), p[:, 1] - .235)
    put = lambda f: turned(f, (0, 0, 0), (0, .02, z))
    it.add("ffc428", put(cup), put(solid), put(lathe([(0, -.05), (.02, -.05), (.018, .02)], .008)), k=.01, rough=.18)
    it.add("ffc428", *[tor((m * .125, .165, z), .05, .0105, (90, 0, 0), (1., 1.25)) for m in (1, -1)], rough=.18)
    it.add("241a22", box((0, -.085, z), (.16, .085, .14), rd=.008), rough=.4)
    it.add("ffe79a", box((0, -.085, z - .071), (.1, .045, .006), rd=.002), rough=.25)
    it.add("ff4fa3", plate(star(5, .05, .022, (0, .16)), .02, z - .1), rough=.2)
    straps(it, "ff4fa3")
    return it


def black_belt():
    it = Item(2800, .005)
    it.add("18161a", lathe([(.236, .02), (.236, .068)], .0075, 1.12), rough=.8)
    it.add("18161a", ell((0, .044, .25), (.036, .034, .03)), rough=.8)
    def stripes(p):
        t = -p[:, 1]
        return np.where(((t > .1) & (np.floor(t / .0165) % 2 == 0) & (t < .215))[:, None], hexed("ffc428"), hexed("18161a"))
    for m in (1, -1):
        it.add("18161a", turned(box((0, -.13, 0), (.05, .27, .011), rd=.003), (-9, m * 12, m * 13), (m * .012, .035, .252)), paint=stripes, rough=.8)
    it.sway = lambda p: np.clip((.0 - p[:, 1]) / .28, 0, 1)
    return it


# --- Aleika, the sous chef

def stock_pot():
    it = Item(2400, .0045)
    it.add("c3c8d0", cyl((0, .05, -.004), (0, .2, -.004), .147, .012), cut=[cyl((0, .0, -.004), (0, .1, -.004), .136)], rough=.17)
    it.add("dfe3ea", tor((0, .052, -.004), .149, .0065), rough=.17)
    it.add("dfe3ea", cyl((0, .2, -.004), (0, .208, -.004), .128, .004), rough=.2)
    it.add("23232a", mirror(tor((.165, .125, -.004), .026, .0085, (0, 0, 90), (1., 1.4))), rough=.5)
    it.add("ff7a2a", *[ell((.07 * np.cos(a), .2 + .004 * (a % 2), .148 * np.sin(a) * .9), (.014, .03 - .006 * abs(np.cos(3 * a)), .012)) for a in np.linspace(.5, 2.6, 4)], rough=.35)
    it.add("3f86dd", curved(box((0, .125, .147), (.1, .04, .01), rd=.003), .15), rough=.5)
    return it


def onion_goggles():
    it = Item(1700, .0038)
    lens = lambda x, y: (np.hypot((np.abs(x) - .044) / .043, (y + .008) / .035) - 1) * .036
    it.add("3f86dd", curved(plate(lambda x, y: np.abs(lens(x, y)) - .0055, .03, FRONT + .004), .26), cone((-.008, -.006, FRONT + .012), (.008, -.006, FRONT + .012), .007, .007), rough=.35)
    def shine(p):
        return np.stack([np.interp(p[:, 1], [-.045, .03], [a, b]) for a, b in zip(hexed("d9f7ff"), hexed("59c2e8"))], 1)
    it.add("9fe4f5", curved(plate(lens, .006, FRONT + .012), .26), rough=.06, paint=shine)
    it.add("f4f3ee", mirror(cone((.078, -.006, FRONT - .012), (.113, -.006, .05), .0085, .0085)), mirror(cone((.113, -.006, .05), (.117, -.006, -.02), .0085, .0085)), rough=.9)
    it.add("f4f3ee", lathe([(.131, -.02), (.131, .008)], .005, .9), cut=[box((0, 0, .2), (.5, .5, .36))], rough=.9)
    return it


def pan_shield():
    it = Item(2000, .005)
    z = BACK - .03
    flat = lambda y, r, w, z: cyl((0, y, z - w / 2), (0, y, z + w / 2), r, .006)
    it.add("2a2b32", flat(-.03, .19, .05, z), rough=.3)
    it.add("3d3f49", lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 1] + .03) - .186) - .006, np.abs(p[:, 2] - z + .02) - .018), rough=.25)
    it.add("2a2b32", cone((0, .14, z), (0, .2, z), .02, .017), rough=.35)
    it.add("b87636", cone((0, .2, z), (0, .42, z - .01), .021, .026), rough=.6)
    egg = lambda p: (np.hypot(p[:, 0] - .01, p[:, 1] + .04) - .095 - .018 * np.sin(3 * np.arctan2(p[:, 1] + .04, p[:, 0] - .01) + 1)) * .8
    it.add("fbf8ef", lambda p: np.maximum(egg(p), np.abs(p[:, 2] - z + .03) - .006), rough=.35)
    it.add("ffb31f", ell((.018, -.03, z - .036), (.037, .037, .02)), rough=.15)
    straps(it, "3f86dd")
    return it


# --- Red, the intern

def beret():
    it = Item(1900, .0045)
    it.add("8e1b22", ell((-.022, .105, -.01), (.158, .038, .165), (0, 0, 13)), ell((0, .075, -.004), (.126, .04, .15)), k=.03, cut=[box((0, -.05, 0), (.6, .21, .6))], rough=.95)
    it.add("1a1517", tor((0, .062, -.004), .136, .0085, sq=(.95, 1.1)), rough=.6)
    it.add("ffc428", curved(plate(lambda x, y: np.hypot(x - .05, y - .093) - .021, .012, .153), .2), rough=.2)
    clip = lambda x, y: np.minimum(np.abs(np.hypot((x - .05) / .6, np.maximum(np.abs(y - .093) - .006, 0)) - .008) - .0018, 9)
    it.add("1a1517", curved(plate(clip, .018, .154), .2), rough=.3)
    it.add("8e1b22", ell((-.03, .143, -.01), (.009, .012, .009)), rough=.9)
    return it


def coffee_pack():
    it = Item(3000, .005)
    heart = [(0, -.042), (.04, .004), (.041, .024), (.03, .037), (.014, .036), (0, .022), (-.014, .036), (-.03, .037), (-.041, .024), (-.04, .004)]
    z = BACK - .11
    it.add("c9cdd3", cyl((0, -.17, z), (0, .13, z), .105, .012), rough=.2)
    it.add("b3202a", cyl((0, -.06, z), (0, .06, z), .109, .004), rough=.45)
    it.add("2a2226", ell((0, .13, z), (.1, .042, .1)), cyl((0, .16, z), (0, .2, z), .022, .006), k=.01, rough=.4)
    it.add("2a2226", cyl((0, -.2, z), (0, -.165, z), .112, .008), rough=.5)
    it.add("f6f2e6", *[cyl((m * .165, -.03, z), (m * .165, .085, z), .038, .006) for m in (1, -1)], rough=.9)
    it.add("7a4a2a", *[cyl((m * .165, .0, z), (m * .165, .045, z), .041, .003) for m in (1, -1)], rough=.95)
    it.add("2a2226", *[cyl((m * .165, .082, z), (m * .165, .098, z), .041, .004) for m in (1, -1)], *[box((m * .165, -.045, z), (.1, .016, .1), rd=.005) for m in (1, -1)], rough=.5)
    it.add("f6f2e6", plate(polygon(heart), .012, z - .108), rough=.5)
    it.add("2a2226", cone((.0, -.13, z - .1), (0, -.135, z - .14), .011, .009), rough=.4)
    straps(it, "4a5230")
    return it


def stapler():
    it = Item(1900, .0045)
    it.add("2a2226", lathe([(.23, .022), (.23, .062)], .0065, 1.12), rough=.6)
    it.add("c9cdd3", box((0, .042, .233), (.05, .046, .012), rd=.004), rough=.2)
    it.add("4a3322", box((.262, -.05, .0), (.03, .16, .1), (0, 0, 4), .01), rough=.7)
    it.add("e5383b", box((.285, -.02, .0), (.034, .2, .05), (8, 0, 4), .014), box((.283, .085, .012), (.036, .03, .062), (8, 0, 4), .01), k=.012, rough=.25)
    it.add("c9cdd3", box((.286, -.03, .036), (.022, .19, .012), (8, 0, 4), .004), rough=.2)
    it.add("2a2226", box((.288, -.02, .055), (.032, .2, .014), (-2, 0, 4), .005), rough=.5)
    it.add("4a3322", box((.283, -.055, .012), (.05, .03, .115), (0, 0, 4), .008), rough=.7)
    return it


ITEMS = [gold_hardhat, stop_sign, caution_tape, wing_helmet, parcel_tower, bum_bag, nightcap, visor, server_pack,
         laurel, trophy_pack, black_belt, stock_pot, onion_goggles, pan_shield, beret, coffee_pack, stapler]


def build_one(i):
    shape = build(ITEMS[i]())
    print(ITEMS[i].__name__, len(shape["i"]) // 3, "faces", flush=True)
    return shape


if __name__ == "__main__":
    import multiprocessing
    with multiprocessing.get_context("fork").Pool() as pool:
        built = pool.map(build_one, range(len(ITEMS)), chunksize=1)
    write({make.__name__: shape for make, shape in zip(ITEMS, built)}, ROOT / "assets/clothes/lockers.glb")
