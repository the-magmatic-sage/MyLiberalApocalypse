"""Builds the supply crate that new weapons come in: assets/weapons/crate.glb, a base and a lid on a hinge.

python3 tools/guns/make_crate.py
"""
from pathlib import Path

import numpy as np

import glb
from shapes import box

OUT = Path(__file__).resolve().parents[2] / "assets/weapons/crate.glb"
OLIVE, DARK, STRAP = (0.09, 0.2, 0.17), (0.03, 0.06, 0.055), (0.95, 0.5, 0.03)
STEEL, CREAM, INSIDE, GLOW = (0.4, 0.42, 0.45), (0.85, 0.75, 0.52), (0.02, 0.02, 0.02), (1.0, 0.62, 0.12)
# Half the length (x), half the width (y), height of the base, height of the lid. The hinge is at the back.
LONG, WIDE, TALL, LID = 0.48, 0.72, 0.46, 0.2
WALL = 0.07


def both(low, high, colour, **more):
    """A part and its mirror image on the other side."""
    low, high = np.array(low, float), np.array(high, float)
    return box(low, high, colour, **more) + box((low[0], -high[1], low[2]), (high[0], -low[1], high[2]), colour, **more)


def base():
    part = box((-LONG, -WIDE, 0.05), (LONG, WIDE, 0.12), DARK, bevel=0.01)
    part += both((-LONG, WIDE - WALL, 0.08), (LONG, WIDE, TALL), OLIVE, bevel=0.02)
    for x in (-LONG, LONG - WALL):
        part += box((x, -WIDE + 0.02, 0.08), (x + WALL, WIDE - 0.02, TALL), OLIVE, bevel=0.02)
    part += box((-LONG + 0.05, -WIDE + 0.05, 0.3), (LONG - 0.05, WIDE - 0.05, 0.33), GLOW, bevel=0.005)
    for y in (0.3,):
        part += both((-LONG - 0.02, y, 0.06), (LONG + 0.02, y + 0.13, 0.12), STRAP, bevel=0.01)
        for x in (-LONG - 0.025, LONG - 0.005):
            part += both((x, y, 0.08), (x + 0.03, y + 0.13, TALL), STRAP, bevel=0.008)
        part += both((LONG + 0.02, y + 0.025, TALL - 0.13), (LONG + 0.05, y + 0.105, TALL - 0.01), STEEL, bevel=0.01)
    for x in (-LONG - 0.015, LONG - 0.085):
        part += both((x, WIDE - 0.085, 0), (x + 0.1, WIDE + 0.015, TALL - 0.02), DARK, bevel=0.02)
    part += both((-0.14, WIDE, 0.27), (0.14, WIDE + 0.045, 0.32), STEEL, bevel=0.01)
    return part + box((LONG, -0.17, 0.16), (LONG + 0.012, 0.17, 0.37), CREAM, bevel=0.004)


def lid():
    """The underside is open, so the lit inside shows as soon as it lifts."""
    top = TALL + LID
    part = box((-LONG - 0.02, -WIDE - 0.02, top - 0.07), (LONG + 0.02, WIDE + 0.02, top), OLIVE, bevel=0.03)
    part += both((-LONG - 0.02, WIDE - 0.05, TALL), (LONG + 0.02, WIDE + 0.02, top - 0.03), OLIVE, bevel=0.02)
    for x in (-LONG - 0.02, LONG - 0.05):
        part += box((x, -WIDE, TALL), (x + 0.07, WIDE, top - 0.03), OLIVE, bevel=0.02)
    part += both((-LONG - 0.035, 0.3, top - 0.03), (LONG + 0.035, 0.43, top + 0.02), STRAP, bevel=0.012)
    for x in (-LONG - 0.04, LONG + 0.01):
        part += both((x, 0.3, TALL), (x + 0.03, 0.43, top), STRAP, bevel=0.008)
    # A big star, which is what shows from above.
    star = []
    for i in range(10):
        reach = 0.25 if i % 2 == 0 else 0.11
        star.append((np.cos(np.pi * i / 5) * reach, np.sin(np.pi * i / 5) * reach, top + 0.012))
    from shapes import flat
    corners = np.array([((0, 0, top + 0.03), star[i], star[(i + 1) % 10]) for i in range(10)])
    return part + flat(corners, CREAM)


glb.write(OUT, {"base": (base(), np.zeros(3)), "lid": (lid(), np.array((-LONG, 0, TALL)))}, {},
          {"about": "Supply crate. Made in code for My Liberal Apocalypse."})
