"""What makes a sculpt read clearly: folds where cloth really folds, seams and hems, and painted depth."""
import numpy as np
from sdf import V, noise


def ridge(phase):
    """Rounded tops and sharp valleys, like a fold of cloth: -0.6 in the valley, 0.4 on top."""
    return np.abs(np.sin(phase)) - .6


def near(x, at, width): return np.exp(-((x - at) / width) ** 2)


def limb(p, a, b, side):
    """Place on a limb: metres along it from a, and the angle round it. 0 is outward, a quarter turn is the front."""
    a, b = V(*a), V(*b)
    ax = (b - a) / np.linalg.norm(b - a)
    q = p - a
    t = q @ ax
    q = q - t[:, None] * ax
    return t, np.arctan2(q[:, 2], q[:, 0] * side), np.linalg.norm(q, axis=1)


def legs(hero, size, hem=True, seed=1):
    """Trousers: creases from the crotch, behind the knee and stacked on the shoe, side seams and hems."""
    at = {k: hero.at[k].astype(np.float32) for k in hero.at}

    def f(p):
        out = np.zeros(len(p), np.float32)
        wave = noise(p, 9, seed) * 2.6
        for side, m in (("Left", 1), ("Right", -1)):
            hip, knee, foot = (at[side + j] for j in ("UpperLeg", "LowerLeg", "Foot"))
            i = p[:, 0] * m >= 0
            if not i.any(): continue
            q, w = p[i], wave[i]
            t, a, _ = limb(q, knee, foot, m)
            long = np.linalg.norm(foot - knee)
            back = .5 - .5 * np.sin(a)
            d = 1.15 * near(t, long * .88, .075) * ridge(np.pi * t / .034 + .9 * np.cos(a) + w)
            d += near(t, .0, .075) * (.25 + .75 * back) * ridge(np.pi * t / .036 + 1.1 * np.sin(a) + w)
            d += .45 * near(t, long * .45, .11) * ridge(np.pi * t / .075 + 1.6 * np.cos(a + .6) + w)
            d += .40 * near(t, -.20, .10) * ridge(np.pi * t / .080 - 1.8 * np.cos(a) + w)
            r = q - hip * V(.15, 1, 1) + V(0, .035, 0)
            angle, away = np.arctan2(r[:, 1], r[:, 0] * m), np.hypot(r[:, 0], r[:, 1])
            d += .8 * near(away, .115, .055) * ridge(angle * 5.2 + w * .5) * np.where(q[:, 2] > 0, 1, .6)
            d = -size * d
            d += .0035 * near(a, 0, .055) * (q[:, 1] < hip[1] + .02)                       # side seam
            if hem: d += -.0025 * (t > long - .045) * (t < long + .05) + .004 * near(t, long - .046, .0035)
            out[i] = d
        return out
    return f


def sleeves(hero, size, to, seed=7):
    """Folds that fan out of the armpit and bunch at the elbow, and a hem at the end."""
    at = {k: hero.at[k].astype(np.float32) for k in hero.at}

    def f(p):
        out = np.zeros(len(p), np.float32)
        wave = noise(p, 11, seed) * 2.4
        for side, m in (("Left", 1), ("Right", -1)):
            a, b, c = (at[side + j] for j in ("UpperArm", "LowerArm", "Hand"))
            i = p[:, 0] * m >= 0
            if not i.any(): continue
            q, w = p[i], wave[i]
            t, r, _ = limb(q, a, b, m)
            long = np.linalg.norm(b - a)
            under = .5 - .5 * np.cos(r)
            d = .9 * near(t, .07, .06) * (.3 + .7 * under) * ridge(np.pi * t / .036 + 1.5 * np.sin(r) + w)
            d += near(t, long, .065) * (.45 + .55 * np.sin(r).clip(0)) * ridge(np.pi * t / .030 + .8 * np.cos(r) + w)
            end = long * to
            if to > 1:
                t2, r2, _ = limb(q, b, c, m)
                down, end = t2, np.linalg.norm(c - b) * (to - 1)
                d += .9 * near(t2, end - .06, .05) * ridge(np.pi * t2 / .028 + .8 * np.cos(r2) + w)
            else:
                down = t
            d = -size * d + .004 * near(down, end - .026, .0035) - .002 * (down > end - .026)
            out[i] = d
        return out
    return f


def shirt(hero, size, low, seed=3, placket=None):
    """Creases from the armpits to the waist and cloth gathered over the belt."""
    u, sw = hero.u, hero.s.sw

    def f(p):
        w = noise(p, 8, seed) * 2.4
        side = np.sign(p[:, 0])
        x, y = np.abs(p[:, 0]) - sw * .84, p[:, 1] - 1.45 * u
        angle, away = np.arctan2(y, -x), np.hypot(x, y)
        d = .9 * near(away, .115, .060) * ridge(angle * 5.5 + w * .6)
        d += near(p[:, 1], low * u + .065, .050) * ridge(np.pi * p[:, 1] / .034 + 1.3 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2 + side) + w)
        d += .5 * near(p[:, 1], 1.24 * u, .07) * ridge(np.pi * p[:, 1] / .070 + 9 * np.abs(p[:, 0]) + w) * np.clip(np.abs(p[:, 0]) / .07, 0, 1)
        d = -size * d + .0035 * near(p[:, 1], low * u + .020, .0035)
        if placket is not None: d += .0045 * near(np.abs(p[:, 0]), placket, .003) * (p[:, 2] > 0)
        return d
    return f


def ribbed(p, centre=(0, 0)):
    """Knitted bands at a cuff or a hem."""
    return -.0022 * np.abs(np.sin(np.arctan2(p[:, 0] - centre[0], p[:, 2] - centre[1]) * 34))


def paint(S, p, n, colour, kinds, group, skin):
    """Paints light and depth into the colour: dark creases, light edges and a dark line where two things meet."""
    from sdf import spread
    d = lambda q: spread(S.d, q)
    hollow = sum(w * np.clip((h - d(p + n * h)) / h, 0, 1) for h, w in ((.005, .42), (.011, .40), (.024, .18)))
    edge = sum(w * np.clip((d(p - n * h) + h) / h, 0, 1) for h, w in ((.006, .5), (.014, .5)))
    hollow, edge = np.clip(hollow * 1.9, 0, 1), np.clip(edge * 1.5 - .15, 0, 1) * (1 - np.clip(hollow * 2, 0, 1))

    def gap(q, mine):
        each = S.all(q)
        same = kinds[:, None] == kinds[mine][None, :]
        return np.where(same, 9, each).min(0) - each.min(0)
    hollow = np.where(kinds[group] == 'skin', hollow * .5, hollow)  # a face with deep creases looks old and ill
    line = np.clip(1 - spread(gap, p, group) / .0045, 0, 1)
    cool, warm = np.array([.46, .50, .60]), np.array([.74, .58, .55])   # cloth turns blue in the shade, skin turns red
    dark = np.where(skin[:, None], warm, cool)
    out = colour * (1 - hollow[:, None] * (1 - dark))
    out = out * (1 + edge[:, None] * np.where(skin[:, None], .10, .30)) + edge[:, None] * np.where(skin[:, None], .0, .035)
    out = out * (1 - np.where(skin, .5, .30) * line)[:, None]
    return out * (.86 + .14 * np.clip(n[:, 1], -1, 1))[:, None]


def spot(q, x, y, rx, ry):
    """1 in the middle of a soft patch on both sides of the face, 0 outside."""
    return np.exp(-((abs(q[:, 0]) - x) / rx) ** 2 - ((q[:, 1] - y) / ry) ** 2) * (q[:, 2] > .02)


def tone(amount, colour):
    """What to multiply skin with, to get this colour as far as amount says."""
    return 1 + amount[:, None] * (np.array(colour) - 1)
