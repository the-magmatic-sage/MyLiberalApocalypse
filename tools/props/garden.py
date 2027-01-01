"""Garden things, after "Garden Tools Pack" by gozdemrl (CC BY 4.0). They share the sheet of the vehicles."""
import numpy as np
from make_props import (CREAM, INK, PLUM, RUST, STEEL, TEAL, WOOD, YELLOW, V, blob, both, box, disc, fbm, front, grain, lathe, letters, mix, prism, rusty, spread, tube)

CLAY, SOIL, LEAFY = "b8683f", "5a4030", "5f9a4e"
TILE = 204
METAL = dict(rough=.45, wear=.7, under="d8dbde")
PAINT = dict(rough=.45, wear=.7, under=RUST)


def handle(a, b, r=.022): return tube([a, b], r, WOOD, 6, pat=grain(1), rough=.8)


def wheelbarrow():
    tray = [(-.24, .42), (.24, .42), (.36, .78), (.33, .78), (.215, .46), (-.215, .46), (-.33, .78), (-.36, .78)]
    parts = [prism((0, 0, .12), tray, .86, TEAL, pat=rusty(.35), **PAINT), box((0, .6, .56), (.58, .36, .03), TEAL, (20, 0, 0), pat=rusty(.3), **PAINT), box((0, .6, -.32), (.58, .36, .03), TEAL, (-10, 0, 0), pat=rusty(.3), **PAINT),
             blob((0, .62, .1), (.27, .16, .4), SOIL, 9, 5, lump=.3, seed=3, flat=True), lathe((-.05, .2, .72), [(0, 0), (.15, 0), (.2, .02), (.2, .08), (.15, .1), (0, .1)], INK, 11, (0, 0, -90), pat=lambda p, c: mix(c, CREAM, (np.hypot(p[:, 1] - .2, p[:, 2] - .72) < .1).astype(float)))]
    for s in (-1, 1): parts += [tube([(s * .08, .2, .74), (s * .24, .42, .3), (s * .29, .55, -.85)], .022, STEEL, 6, **METAL), tube([(s * .29, .55, -.85), (s * .3, .56, -1.02)], .034, INK, 6), tube([(s * .24, .44, -.1), (s * .25, .03, -.22), (s * .25, .03, -.32)], .02, STEEL, 5, **METAL)]
    return parts, TILE, {}


def hose():
    a = np.linspace(0, 2 * np.pi * 2.7, 30)
    coil = [(np.cos(t) * (.36 - .012 * t), .035 + .014 * t / 2, np.sin(t) * (.34 - .012 * t)) for t in a]
    end = [(.36, .035, 0), (.5, .035, -.16), (.72, .035, -.1), (.86, .035, .1), (1.02, .035, .12)]
    return [tube(coil, .034, LEAFY, 5, False, rough=.5), tube(end, .034, LEAFY, 5, rough=.5), lathe((1.02, .035, .12), [(.03, 0), (.045, .02), (.03, .14), (0, .14)], YELLOW, 7, (0, 0, -90))], TILE, {}


def watering_can():
    parts = [lathe((0, 0, 0), [(0, 0), (.17, 0), (.17, .03), (.155, .26), (.12, .31), (.09, .31), (.08, .24), (0, .24)], "d9a441", 12, pat=rusty(.3), **PAINT), tube([(0, .08, .14), (0, .2, .3), (0, .36, .42)], .026, "d9a441", 7, **PAINT), lathe((0, .35, .41), [(.03, 0), (.075, .05), (.07, .07), (0, .08)], STEEL, 9, (40, 0, 0), **METAL),
             tube([(0, .28, .1), (0, .43, .04), (0, .42, -.12), (0, .22, -.25), (0, .08, -.16)], .018, STEEL, 6, **METAL)]
    return parts, TILE // 2, {}


def spade():
    """Left standing in the ground."""
    return [handle((0, .3, 0), (0, 1.0, -.1)), tube([(-.09, 1.0, -.1), (.09, 1.0, -.1)], .024, TEAL, 6, rough=.5), box((0, .17, .025), (.22, .32, .025), STEEL, (-8, 0, 0), pat=rusty(.4), **METAL), tube([(0, .28, .01), (0, .42, -.015)], .032, STEEL, 6, **METAL), blob((0, .0, .03), (.2, .07, .17), SOIL, 8, 4, lump=.3, seed=2, flat=True)], TILE // 2, {}


def garden_fork():
    parts = [handle((0, .34, 0), (0, 1.02, -.12)), tube([(-.09, 1.02, -.12), (.09, 1.02, -.12)], .024, PLUM, 6, rough=.5), box((0, .31, .005), (.25, .035, .035), STEEL, **METAL), blob((0, 0, .03), (.2, .06, .16), SOIL, 8, 4, lump=.3, seed=4, flat=True)]
    return parts + [tube([(x, .31, .005), (x, .0, .05)], .014, STEEL, 4, **METAL) for x in spread(-.11, .11, 4)], TILE // 2, {}


def rake():
    """Lying with its teeth up. Everyone knows what happens next."""
    parts = [handle((0, .04, -.8), (0, .05, .68), .024), box((0, .05, .72), (.5, .035, .035), "b5573c", pat=rusty(.4), **PAINT)]
    return parts + [tube([(x, .05, .72), (x, .17, .74)], .013, STEEL, 4, **METAL) for x in spread(-.23, .23, 8)], TILE // 2, {}


def raised_bed():
    parts = [box((0, .2, 0), (1.9, .16, .95), SOIL, pat=lambda p, c: c * (.65 + .8 * fbm(p, 9., 3))[:, None], rough=.95)]
    for s in (-1, 1): parts += [box((0, .2, s * .5), (2.1, .36, .07), WOOD, bevel=.01, pat=both(grain(), front("NO EDIBLES", INK, (0, .2, .535), 1.1)) if s > 0 else grain(), under="d9b88c"), box((s * 1.02, .2, 0), (.07, .36, 1.0), WOOD, bevel=.01, pat=grain(2), under="d9b88c")]
    return parts + [box((x, .23, z), (.1, .46, .1), "7d5636", pat=grain(1)) for x in (-1.02, 1.02) for z in (-.5, .5)], TILE, {}


def flower_pot():
    rim = [(0, 0), (.13, 0), (.19, .27), (.22, .27), (.22, .35), (.185, .35), (.175, .3), (0, .3)]
    return [lathe((0, 0, 0), rim, CLAY, 12, pat=lambda p, c: mix(mix(c, CREAM, (fbm(p, 5., 3) > .62) * .35), SOIL, ((np.hypot(p[:, 0], p[:, 2]) < .18) & (p[:, 1] > .28)).astype(float)), rough=.85, wear=.6, under="d99a72")], TILE // 2, {}


def gnome():
    """The association's only approved ornament."""
    sign = front("HOA\nOK", INK, (.0, .22, .185), .13, fade=0)
    return [lathe((0, 0, 0), [(0, 0), (.13, 0), (.16, .05), (.15, .25), (.1, .36), (0, .38)], "3f74a8", 10, rough=.5), blob((0, .42, .0), (.11, .11, .11), "e0ae8a", 8, 6, rough=.5), blob((0, .36, .06), (.12, .13, .09), "f3eee2", 8, 5, rough=.6), lathe((0, .47, -.01), [(0, 0), (.13, 0), (.125, .03), (.07, .17), (.02, .32), (0, .33)], PLUM, 9, (-8, 0, 0), rough=.5), blob((0, .41, .115), (.03, .03, .03), "d98a6a", 6, 4, rough=.4),
            box((0, .2, .17), (.17, .15, .02), CREAM, pat=sign, wear=0), box((-.07, .03, .08), (.09, .06, .16), INK, bevel=.02), box((.07, .03, .08), (.09, .06, .16), INK, bevel=.02)], TILE // 2, {}


GARDEN = [wheelbarrow, hose, watering_can, spade, garden_fork, rake, raised_bed, flower_pot, gnome]
