"""One anatomy and the measurements of the six heroes: bones, muscles and proportions.

Measurements follow drawing canons: 7 heads tall (8 is the heroic canon, but the game looks down from above,
so heads stay a little large), shoulders 2.5 to 3.4 heads wide, and a shoulder to waist ratio near 1.6 for the strong ones.
Muscles are laid over the bones from origin to insertion, so they sit right whatever the measurements are."""
import numpy as np
from sdf import *

SKIN = 'd79b73'  # painted the same on everybody; the shader swaps it for the colour of their melanin
HEAD = .88
CENTRE = (0, 1.7, .05)  # where a head is sculpted before it is shrunk and moved


class Spec:
    """Half widths and depths in metres. muscle 1 is fit, 1.3 is Chad."""
    def __init__(s, tall, shoulder, chest, waist, hip, depth, muscle, leg, woman=False, bust=0., neck=.058):
        s.u, s.sw, s.cw, s.ww, s.hw, s.cd, s.m, s.leg, s.woman, s.bust, s.neck = tall, shoulder, chest, waist, hip, depth, muscle, leg, woman, bust, neck


SPECS = {
    'chad': Spec(1.0, .262, .200, .150, .150, .128, 1.36, 1.2, neck=.088),
    'dot': Spec(.90, .172, .136, .102, .148, .100, .78, .92, True, .8, .044),
    'mark': Spec(.965, .203, .158, .138, .134, .106, .82, .92),
    'roxy': Spec(.955, .194, .148, .110, .150, .104, .98, 1.1, True, .75, .048),
    'aleika': Spec(.925, .184, .146, .116, .157, .106, .88, 1.0, True, .95, .046),
    'red': Spec(.985, .226, .176, .142, .140, .114, 1.02, 1.04, neck=.063)}


def joints(name):
    """Bone places for one hero. +x is their left."""
    s = SPECS[name]
    u, sw = s.u, s.sw
    reach = .5 + .5 * u
    B = {"Root": (None, (0, 0, 0)), "Hips": ("Root", (0, 1.02 * u, 0)), "Spine": ("Hips", (0, 1.13 * u, 0)), "Chest": ("Spine", (0, 1.27 * u, 0)), "UpperChest": ("Chest", (0, 1.41 * u, 0)),
         "Neck": ("UpperChest", (0, 1.60 * u, -.03)), "Head": ("Neck", (0, 1.685 * u, 0)), "Weapon": ("UpperChest", (.08, 1.30 * u, .34 * reach))}
    for side, m in (("Left", 1), ("Right", -1)):
        a = V(m * sw, 1.55 * u, 0)
        b = a + V(m * .215, -.25, -.01) * reach
        c = b + V(m * .20, -.245, .055) * reach
        hip = V(m * s.hw * .62, 1.0 * u, 0)
        knee = V(m * (s.hw * .62 + .035), .555 * u, .03)
        B |= {side + "Shoulder": ("UpperChest", (m * .07, 1.53 * u, 0)), side + "UpperArm": (side + "Shoulder", a), side + "LowerArm": (side + "UpperArm", b), side + "Hand": (side + "LowerArm", c),
              side + "LowerArmTwist": (side + "LowerArm", (b + c) / 2),
              side + "UpperLeg": ("Hips", hip), side + "LowerLeg": (side + "UpperLeg", knee), side + "Foot": (side + "LowerLeg", (m * (s.hw * .62 + .055), .10, -.02)), side + "Toes": (side + "Foot", (m * (s.hw * .62 + .062), .04, .11))}
    h = head_at(B)
    B |= {"Jaw": ("Head", h + V(0, -.035, .01) * HEAD), "LeftBrow": ("Head", h + V(.045, .035, .11) * HEAD), "RightBrow": ("Head", h + V(-.045, .035, .11) * HEAD)}
    return {k: (p, np.array(v, float)) for k, (p, v) in B.items()}


def head_at(B): return np.array(B["Head"][1], float) + np.array([0, .066, .05])


def belly(a, b, w, d, n):
    """A muscle from a to b: w wide, d thick, lying flat against the direction n."""
    a, b, n = V(*a), V(*b), V(*n)
    ax = (b - a) / np.linalg.norm(b - a)
    sd = np.cross(ax, n)
    sd /= np.linalg.norm(sd)
    R = np.stack([ax, np.cross(sd, ax), sd], 1).astype(np.float32)
    r, c = V(np.linalg.norm(b - a) * .54, d, w), (a + b) / 2

    def f(p):
        q = (p - c) @ R
        k0 = np.linalg.norm(q / r, axis=1)
        return k0 * (k0 - 1) / (np.linalg.norm(q / (r * r), axis=1) + 1e-6)
    return f


def grow(prims, t): return [(lambda f: lambda p: f(p) - t)(f) for f in prims]


def arm(a, b, c, k):
    """Deltoid in three heads, biceps over brachialis, triceps in two heads, then the forearm groups."""
    a, b, c = V(*a), V(*b), V(*c)
    L, M = np.linalg.norm(b - a), np.linalg.norm(c - b)
    x, y = (b - a) / L, (c - b) / M
    f = V(0, 0, 1)
    o = np.cross(f, x) * (1 if x[0] > 0 else -1)
    o2 = np.cross(f, y) * (1 if y[0] > 0 else -1)
    at = lambda t, i=0., j=0.: a + x * L * t + f * i * k + o * j * k
    on = lambda t, i=0., j=0.: b + y * M * t + f * i * k + o2 * j * k
    upper = [cone(a, b, .040 * k, .034 * k), belly(at(-.12, 0, .016), at(.52, 0, .020), .040 * k, .036 * k, o), belly(at(-.10, .026, .006), at(.47, .014, .016), .034 * k, .031 * k, f), belly(at(-.10, -.026, .006), at(.47, -.014, .016), .034 * k, .031 * k, -f),
             belly(at(.24, .020, -.002), at(.98, .016, -.002), .033 * k, .034 * k, f), belly(at(.5, .002, .022), at(1.02, .006, .016), .024 * k, .022 * k, o),
             belly(at(.16, -.022, .014), at(.76, -.022, .010), .030 * k, .030 * k, -f), belly(at(.12, -.022, -.016), at(.84, -.020, -.010), .031 * k, .031 * k, -f)]
    lower = [cone(b, c, .033 * k, .0235 * (.5 + .5 * k)), belly(at(.84, .004, .020), on(.56, .010, .010), .024 * k, .025 * k, o2), belly(on(-.04, .006, -.014), on(.62, .004, -.010), .030 * k, .029 * k, -o2), belly(on(-.02, -.014, .004), on(.64, -.010, .002), .027 * k, .025 * k, -f)]
    return upper, lower


def leg(a, b, c, k, s):
    """Quadriceps with the teardrop above the knee, hamstrings, adductors, and a calf whose inner head sits lower."""
    a, b, c = V(*a), V(*b), V(*c)
    f, o = V(0, 0, 1), V(s, 0, 0)
    at = lambda t, i=0., j=0.: a + (b - a) * t + f * i * k + o * j * k
    on = lambda t, i=0., j=0.: b + (c - b) * t + f * i * k + o * j * k
    return [cone(a, b, .070 * k, .046 * k), cone(b, c, .045 * k, .036), belly(at(.02, .012, .030), at(.90, .014, .026), .046 * k, .046 * k, o), belly(at(.0, .030, .004), at(.88, .026, 0), .042 * k, .040 * k, f), belly(at(.5, .018, -.024), at(1.0, .018, -.022), .030 * k, .030 * k, -o),
            belly(at(.05, -.030, .004), at(.95, -.018, 0), .046 * k, .042 * k, -f), belly(at(-.02, 0, -.026), at(.62, 0, -.012), .046 * k, .040 * k, -o), ell(on(0, .012), (.044 * k, .048 * k, .042 * k)),
            belly(on(.02, -.024, -.014), on(.56, -.020, -.010), .034 * k, .034 * k, -f), belly(on(.02, -.024, .014), on(.48, -.020, .010), .031 * k, .032 * k, -f), belly(on(.08, .010, .008), on(.72, .006, .004), .026 * k, .022 * k, f)]


def torso(s, B):
    """Ribcage and pelvis as blocks with the waist between them, then chest, back and shoulder muscles."""
    u, k = s.u, s.m
    y = lambda v: v * u
    o = [ell((0, y(1.38), -.005), (s.cw, .19 * u, s.cd)), ell((0, y(1.50), -.018), (s.cw * .9, .085 * u, s.cd * .8)), ell((0, y(1.17), 0), (s.ww, .17 * u, s.cd * .84)), ell((0, y(1.035), -.008), (s.hw, .115 * u, s.cd * .96)), cone((0, y(1.5), -.02), (0, y(1.60), -.02), s.neck * 1.25, s.neck)]
    for m in (1, -1):
        if s.woman:
            o += [ell((m * s.cw * .46, y(1.40), s.cd * .66), (.060 * s.bust ** .5, .062 * s.bust ** .5, .056 * s.bust))]
        else:
            o += [belly((m * .012, y(1.415), s.cd * .80), (m * s.sw * .86, y(1.49), s.cd * .42), .066 * k ** .7, .034 * k, (m * .25, 0, 1))]
        o += [belly((m * s.sw * .80, y(1.50), -.03), (m * s.ww * .78, y(1.17), -.035), .052 * k, .036 * k, (m, 0, -.5)), cone((m * .035, y(1.60), -.035), (m * s.sw * .88, y(1.562), -.02), .036 * k ** 1.3, .030 * k),
              belly((m * .045, y(1.50), -s.cd * .78), (m * .035, y(1.08), -s.cd * .78), .030, .020 * k, (0, 0, -1)), ell((m * s.hw * .46, y(.985), -s.cd * .58), (.078 * s.leg, .084 * u, .066 * s.leg)), belly((m * s.ww * .86, y(1.24), .02), (m * s.hw * .84, y(1.06), .02), .045, .020 * k, (m, 0, .3))]
    return o
