"""The six heroes: a face each, then clothes over the body from anatomy.py."""
import numpy as np
import chars
from anatomy import *
from sdf import *


def moved(S, groups, to):
    """Shrinks parts sculpted round CENTRE and puts them on this hero's neck."""
    here, there = V(*CENTRE), V(*to)
    back = lambda f: lambda p: HEAD * f((p - there) / HEAD + here)
    paint = lambda f: lambda p, c: f((p - there) / HEAD + here, c)
    for g in groups:
        g = dict(g, prims=[back(f) for f in g['prims']], cut=[back(f) for f in g['cut']], k=g['k'] * HEAD, kc=g['kc'] * HEAD)
        g['disp'], g['pat'] = g['disp'] and back(g['disp']), g['pat'] and paint(g['pat'])
        S.g.append(g)


def head(jaw=.07, chin=.03, cheek=.07, nose=(.012, .016), bridge=.02, lips=1., ear=1., brow=(.0075, .010), browcol='2a1a12', neck=.05, wide=1.):
    """A face from the skull out. Sizes are half widths. Returns parts sculpted round CENTRE."""
    S = Sculpt()
    q = lambda a, b, c: tuple(V(*CENTRE) + V(a, b, c))
    pr = [ell(q(0, .035, -.015), (.100 * wide, .118, .122)), ell(q(0, -.040, .036), (jaw * 1.10, .092, .086)), ell(q(0, -.118, .072), (chin, .024, .032)), cone(q(-.046, .030, .100), q(.046, .030, .100), bridge * .9, bridge * .9),
          cone(q(0, .020, .112), q(0, -.030, .134), .0115, nose[1] * .78), ell(q(0, -.033, .133), (nose[1] * .86, .0125, .014)), cone(q(0, -.06, -.02), q(0, -.26, -.045), neck * 1.02, neck * 1.1),
          ell(q(0, -.074, .104), (.030, .0085 * lips ** .5, .017 + .004 * lips)), ell(q(0, -.091, .100), (.026, .0095 * lips ** .5, .017 + .004 * lips))]
    for m in (1, -1):
        pr += [cone(q(m * .085 * wide, -.015, -.010), q(m * jaw, -.082, .008), .015, .017), cone(q(m * jaw, -.082, .008), q(m * chin * .8, -.120, .078), .017, .017), ell(q(m * cheek * .80, -.026, .062), (.036, .030, .036)),
               ell(q(m * jaw * .66, -.064, .052), (.034, .042, .036)),
               ell(q(m * nose[0], -.036, .124), (.0085, .0085, .0115)), ell(q(m * .104 * wide, -.008, -.012), (.011 * ear, .031 * ear, .021 * ear), (0, m * 18, 0)),
               cone(q(m * .021, .008, .115), q(m * .042, .0195, .117), .0042, .005), cone(q(m * .042, .0195, .117), q(m * .063, .008, .104), .005, .0045)]
    cut = [c for m in (1, -1) for c in (ell(q(m * .042, .003, .124), (.025, .0125, .020)), ell(q(m * .109 * wide, -.006, -.004), (.006, .019, .010)))]
    S.add('skin', pr, SKIN, k=.022, cut=cut, kc=.008, rough=.55, soft=True)
    S.add('eyes', [ell(q(m * .042, .003, .0955), (.019, .0118, .0145)) for m in (1, -1)], 'efe7d8', k=0, rough=.3)
    S.add('pupils', [ell(q(m * .041, .002, .1078), (.0078, .0092, .004)) for m in (1, -1)], '2f2a24', k=0, rough=.2)
    t, rise = brow
    S.add('brows', brows(q, t, rise), browcol, k=.008, disp=lambda p: -.0012 * noise(p, 190, 8))
    return S


def brows(q, t, rise):
    return [f for m in (1, -1) for f in (cone(q(m * .018, .037, .119), q(m * .046, .034 + rise * .6, .112), t, t * .95), cone(q(m * .046, .034 + rise * .6, .112), q(m * .069, .033 + rise * .1, .083), t * .95, t * .75))]


def cap(q, grow_=0., low=.045, back=.0):
    """Hair close to the skull: everything above the hairline."""
    return dict(prims=[ell(q(0, .040, -.020), (.106 + grow_, .121 + grow_, .126 + grow_)), ell(q(0, -.02, -.085), (.084 + grow_, .085 + back, .050 + grow_))], cut=[box(q(0, low - .16, .115), (.40, .32, .20), rd=.03), box(q(0, -.13, .03), (.30, .20, .15), rd=.03)], kc=.012)


strands = lambda s, a=.004, n=130: lambda p: -a * abs(np.sin(p[:, 0] * n + 2.5 * noise(p * V(1, .4, .4), 15, s)))
Q = lambda a, b, c: tuple(V(*CENTRE) + V(a, b, c))


class Hero:
    """The body of one hero. The functions below dress it."""
    def __init__(self, name):
        self.name, self.s, self.B = name, SPECS[name], joints(name)
        self.at = {k: v for k, (_, v) in self.B.items()}
        self.S, self.H, self.u = Sculpt(), head_at(self.B), self.s.u
        self.arms, self.trunk = [], torso(self.s, self.B)
        self.legs = []
        self.caps = [cone((m * self.s.sw * .5, self.y(1.53), -.01), (m * self.s.sw * .88, self.y(1.54), -.005), .050, .046 * self.s.m ** .5) for m in (1, -1)]  # so that the sleeves grow out of it
        for side, m in (("Left", 1), ("Right", -1)):
            self.arms.append(arm(*[self.at[side + j] for j in ("UpperArm", "LowerArm", "Hand")], self.s.m * (1.16 if self.s.m > 1.2 else 1.0)))
            self.legs.append(leg(*[self.at[side + j] for j in ("UpperLeg", "LowerLeg", "Foot")], self.s.leg, m))

    def y(self, v): return v * self.u

    def body(self, p):
        d = self.trunk[0](p)
        for f in self.trunk[1:] + self.caps: d = smin(d, f(p), .035)
        return d

    def wrap(self, thick, where):
        """Something lying on the trunk, thick metres out, wherever where(p) is negative."""
        return lambda p: np.maximum(self.body(p) - thick, where(p))

    def belt(self, at, half, thick): return self.wrap(thick, lambda p: abs(p[:, 1] - self.y(at)) - half)

    def straps(self, x, half, low, high, thick): return self.wrap(thick, lambda p: np.maximum(np.maximum(abs(abs(p[:, 0]) - x) - half, self.y(low) - p[:, 1]), np.maximum(p[:, 1] - self.y(high), -p[:, 2] - .03)))

    def shirt(self, col, loose, low, k=.03, cut=(), kc=.008, **more):
        """A top cut off at the height low."""
        self.S.add('top', grow([f for i, f in enumerate(self.trunk) if i not in (9, 15)] + self.caps, loose), col, k=k, cut=[box((0, self.y(low) - .5, 0), (1.4, 1, 1), rd=.006)] + list(cut), kc=kc, **more)

    def fist(self, side, size, more=0.):
        m = 1 if side == "Left" else -1
        b, c = V(*self.at[side + "LowerArm"]), V(*self.at[side + "Hand"])
        return grow(chars.point_hand(c, c - b, (0, 1, 0), size, True, m < 0), more)

    def skin_arms(self, from_elbow=False, hands=True, size=1.25):
        """Bare arms, with the veins raised a little where there is muscle under them."""
        pr = [f for k, (up, low) in enumerate(self.arms) for f in ([] if from_elbow else up) + low + (self.fist(("Left", "Right")[k], size) if hands else [])]
        arm_ = tuple(tuple(self.at["Left" + j]) for j in ("UpperArm", "LowerArm", "Hand"))
        k = .0024 * max(0, self.s.m - .6) / .7
        self.S.add('hands', pr, SKIN, k=.013, disp=lambda p: -k * chars.arm_veins(p, arm_) - .0008 * noise(p, 70, 4), rough=.55)

    def sleeves(self, col, to=1., loose=.009, k=.022, disp=None, **more):
        """Cloth over the arms, to a share of the way from shoulder (0) over elbow (1) to wrist (2)."""
        pr, cut = [], []
        for (up, low), side in zip(self.arms, ("Left", "Right")):
            pr += grow(up + (low if to > 1 else []), loose)
            a, b, c = [V(*self.at[side + j]) for j in ("UpperArm", "LowerArm", "Hand")]
            d = (b - a) if to <= 1 else (c - b)
            end = a + (b - a) * to if to <= 1 else b + (c - b) * (to - 1)
            cut.append(cyl(end, end + d * 1.6, .11, .004))
        self.S.add('sleeves', pr, col, k=k, cut=cut, kc=.006, disp=disp or chars.folds(.006, 20, 9), **more)

    def trousers(self, col, loose=.012, pat=None, k=.035, disp=None, rough=.9):
        pelvis = [self.trunk[i] for i in (2, 3, 9, 15)]
        self.S.add('pants', grow([f for l in self.legs for f in l] + pelvis, loose), col, k=k, cut=[box((0, self.y(1.07) + .5, 0), (1, 1, 1), rd=.006)], kc=.006, disp=disp or chars.folds(.006, 13, 1), pat=pat, rough=rough)

    def shoes(self, col, sole, boot=0., size=1.):
        sh, so = [], []
        for side, m in (("Left", 1), ("Right", -1)):
            x, _, z = self.at[side + "Foot"]
            sh += [cone((x, .088, z - .02), (x + m * .006, .060, z + .145 * size), .050 * size, .042 * size), ell((x + m * .004, .050, z + .165 * size), (.046 * size, .036, .062 * size)), cone((x, .13 + boot, z), (x, .085, z - .012), .052 * size + boot * .1, .050 * size)]
            so += [box((x + m * .004, .018, z + .078 * size), (.090 * size, .036, .282 * size), rd=.018)]
        self.S.add('shoes', sh, col, k=.025, rough=.55)
        self.S.add('soles', so, sole, k=0, rough=.8)

    def face(self, parts): moved(self.S, parts.g, self.H)


def chad():
    """A builder: wide shoulders, heavy forearms, tank top, open work vest and a belt of tools."""
    h = Hero('chad'); S, y, s = h.S, h.y, h.s
    F = Sculpt(); chars.hero_face(F, CENTRE, SKIN); F.g = [g for g in F.g if g['name'] != 'brows']
    for g in F.g:
        if g['name'] in ('skin', 'beard'): g['pat'] = None
        for n, back in (('eyes', .0035), ('pupils', .004)):
            if g['name'] == n: g['prims'] = [(lambda f: lambda p: f(p + V(0, 0, back)))(f) for f in g['prims']]
    pr = F.g[0]['prims']; F.g[0]['prims'] = pr[:6] + [cone(Q(0, -.07, -.005), Q(0, -.25, -.04), .092, .100)] + [f for i, f in enumerate(pr[7:]) if i % 6 != 4]
    F.g[0]['disp'] = lambda p: -.0016 * chars.head_veins(p, CENTRE)
    next(g for g in F.g if g['name'] == 'sides')['cut'].append(box(Q(0, .03, .05), (.4, .07, .12), rd=.01))
    F.add('brows', brows(Q, .0100, .004), '3d2213', k=.010, disp=lambda p: -.002 * noise(p, 190, 8)); h.face(F)
    h.skin_arms(size=1.38)
    S.add('gloves', [f for side in ("Left", "Right") for f in h.fist(side, 1.44, .0035) + [cone(h.at[side + "Hand"] * .9 + h.at[side + "LowerArm"] * .1, h.at[side + "Hand"], .047, .043)]], 'c99a55', k=.013, disp=chars.folds(.003, 24, 5), rough=.85)
    h.trousers('3f5273', pat=chars.jeans); h.shoes('7d5634', '3a2f28', boot=.05, size=1.12)
    abs_ = lambda p: np.where((p[:, 2] > .05) & (p[:, 1] < y(1.345)) & (p[:, 1] > y(1.06)), .010 * np.exp(-(p[:, 0] / .011) ** 2) + .008 * sum(np.exp(-((p[:, 1] - y(v)) / .010) ** 2) for v in (1.12, 1.20, 1.28)) * (abs(p[:, 0]) < .085), 0) - .002 * noise(p, 16, 2)
    h.shirt('a4a79f', .006, 1.045, k=.022, disp=abs_, rough=.92)
    S.add('vest', grow([f for i, f in enumerate(h.trunk) if i not in (4, 7, 9, 13, 15)], .021) + [cone((m * .05, y(1.57), -.01), (m * s.sw * .80, y(1.565), -.01), .05, .045) for m in (1, -1)], 'ff7410', k=.045,
          cut=[box((0, y(1.3), .2), (.17, .9, .30), rd=.03), cone((0, y(1.55), .05), (0, y(1.75), .05), .07, .1), box((0, y(.92), 0), (1, .32, 1), rd=.005)], kc=.01, disp=chars.folds(.004, 13, 3), rough=.6,
          pat=lambda p, c: np.where(((abs(p[:, 1] - y(1.15)) < .021) | ((abs(abs(p[:, 0]) - .140) < .017) & (p[:, 1] > y(1.15))))[:, None], np.array([.95, .97, .72]), c))
    S.add('belt', [h.belt(1.045, .022, .026), box((-.155, y(.985), .085), (.05, .11, .08), (0, -35, 0), .016), box((-.160, y(1.028), .09), (.056, .042, .088), (0, -35, 0), .012)], '5b3d26', k=.006)
    S.add('metal', [box((0, y(1.045), .156), (.066, .054, .022), rd=.008)], 'c9a13c', k=0, rough=.3)
    S.add('radio', [box((.140, y(1.42), .165), (.056, .096, .032), (-6, 22, 0), .01), cone((.158, y(1.465), .150), (.163, y(1.565), .135), .008, .006)], '2c3138', k=.003, rough=.45)
    hat = V(.215, y(.955), -.05)
    S.add('hardhat', [ell(hat + V(.012, 0, 0), (.085, .112, .132)), tor(hat + V(.012, 0, 0), .099, .010, (0, 0, 0), (.84, 1.32))], 'f3efe2', k=.01, cut=[box(hat + V(-.08, 0, 0), (.15, .4, .4))], kc=.004, rough=.4)
    S.add('brim', [ell(hat, (.011, .130, .150)), ell(hat + V(-.002, 0, .125), (.011, .085, .083))], 'f3efe2', k=.02, rough=.4)
    S.add('strap', [cone((.17, y(1.045), -.05), (.215, y(1.04), -.05), .012, .012)], '2c3138', k=0)
    S.add('hammer', [cone((-.215, y(1.08), .03), (-.238, y(.77), .03), .015, .018)], 'a8763f', k=0); S.add('hammerhead', [cyl((-.215, y(1.095), -.045), (-.215, y(1.095), .1), .026, .006), box((-.215, y(1.10), -.075), (.02, .035, .08), (12, 0, 0), .006)], '59616a', k=.008, rough=.3)
    return h


def dot():
    """A courier and marksman: light and quick, teal uniform, cap, ponytail, parcel on her back."""
    h = Hero('dot'); S, y, s = h.S, h.y, h.s; teal, hair = '19a994', '2b1710'
    F = head(jaw=.058, chin=.024, cheek=.060, nose=(.0095, .0135), bridge=.014, lips=1.5, ear=.85, brow=(.0058, .011), browcol='24130d', neck=.046, wide=.95)
    F.add('hair', col=hair, k=.02, disp=strands(3), rough=.45, **cap(Q, .002, .060))
    F.add('tail', [cone(Q(0, .055, -.135), Q(0, .02, -.20), .026, .038), cone(Q(0, .02, -.20), Q(.01, -.13, -.215), .038, .032), cone(Q(.01, -.13, -.215), Q(0, -.25, -.185), .032, .010)], hair, k=.02, disp=strands(5, .005), rough=.45)
    F.add('cap', [ell(Q(0, .085, -.012), (.110, .088, .128)), ell(Q(0, .062, .135), (.072, .0085, .080), (10, 0, 0)), ell(Q(0, .172, -.012), (.012, .007, .012))], teal, k=.012, cut=[box(Q(0, -.03, 0), (.5, .17, .24), rd=.01)], kc=.004, rough=.8)
    h.face(F); h.skin_arms(size=1.12)
    h.trousers('2c3a4a', loose=.007); h.shoes('e8ecec', teal, size=.94)
    h.shirt(teal, .015, 1.03, disp=chars.folds(.004, 15, 2), rough=.85, pat=lambda p, c: np.where((abs(p[:, 1] - y(1.30)) < .010)[:, None], np.array([.93, .95, .9]), c))
    h.sleeves(teal, .5, .010)
    S.add('collar', [tor((0, y(1.612), -.020), .063, .014, (16, 0, 0), (1, 1.1))], 'eef1ea', k=0)
    S.add('straps', [h.straps(.088, .017, 1.24, 1.66, .019)], '20262e', k=0)
    S.add('pack', [box((0, y(1.37), -.192), (.27, .33, .17), rd=.018)], 'c08a4e', k=0, rough=.95, pat=lambda p, c: np.where((abs(p[:, 0]) < .024)[:, None], np.array([.90, .80, .58]), np.where(((abs(p[:, 0] - .08) < .035) & (abs(p[:, 1] - y(1.45)) < .025))[:, None], np.array([.95, .95, .92]), c)))
    return h


def mark():
    """A night-shift engineer: slim, hoodie, big headset, tired eyes."""
    h = Hero('mark'); S, y, s = h.S, h.y, h.s; violet, hair = '6f5bd6', '15131a'
    F = head(jaw=.066, chin=.028, cheek=.062, nose=(.0115, .0165), bridge=.018, lips=1.1, ear=1., brow=(.0088, .008), browcol='15110f', neck=.055)
    F.add('hair', col=hair, k=.022, disp=strands(4, .006, 95), rough=.5, **cap(Q, .008, .062))
    F.add('fringe', [cone(Q(x, .135, .03), Q(x * 1.25 + .02, .088, .108), .034, .013) for x in (-.06, -.02, .02, .055)], hair, k=.014, disp=strands(6, .005), rough=.5)
    F.add('headset', [cone(Q(m * .112, .02, -.01), Q(m * .092, .135, -.012), .011, .013) for m in (1, -1)] + [cone(Q(.092, .135, -.012), Q(.035, .183, -.014), .013, .013), cone(Q(.035, .183, -.014), Q(-.035, .183, -.014), .013, .013), cone(Q(-.035, .183, -.014), Q(-.092, .135, -.012), .013, .013)] + [cyl(Q(m * .098, -.005, -.008), Q(m * .135, -.005, -.008), .046, .012) for m in (1, -1)], 'eceaf2', k=.008, rough=.35)
    h.face(F)
    S.add('hands', [f for side in ("Left", "Right") for f in h.fist(side, 1.22)] + [f for _, low in h.arms for f in low], SKIN, k=.013, rough=.55)
    h.trousers('343a4a', pat=chars.jeans); h.shoes('e4e0ec', '8f7bff')
    h.shirt(violet, .020, 1.0, k=.06, disp=chars.folds(.009, 13, 2), rough=.95); h.sleeves(violet, 1.93, .016, .035, chars.folds(.008, 17, 7))
    S.add('hood', [tor((0, y(1.565), -.045), .082, .036, (-24, 0, 0), (1.1, 1.0)), ell((0, y(1.53), -.125), (.088, .075, .050))], violet, k=.04, disp=chars.folds(.006, 15, 3), rough=.95)
    S.add('pocket', [h.wrap(.030, lambda p: np.maximum(np.maximum(abs(p[:, 0]) - .105 + .5 * np.maximum(0, p[:, 1] - y(1.14)), abs(p[:, 1] - y(1.13)) - .055), -p[:, 2]))], '5f4cc0', k=0, disp=chars.folds(.003, 15, 3)); S.add('cords', [h.straps(.034, .006, 1.38, 1.55, .034)], 'eceaf2', k=0)
    return h


def roxy():
    """A karate champion: athletic legs and shoulders, white gi, pink belt and headband, high bun."""
    h = Hero('roxy'); S, y, s = h.S, h.y, h.s; gi, hair = 'f1efe6', '120d10'
    F = head(jaw=.061, chin=.026, cheek=.064, nose=(.0130, .0175), bridge=.014, lips=2.0, ear=.85, brow=(.0062, .012), browcol='120b0a', neck=.049, wide=.96)
    F.add('hair', col=hair, k=.02, disp=lambda p: -.006 * noise(p, 90, 3), rough=.8, **cap(Q, .002, .070)); F.add('bun', [ell(Q(0, .195, -.055), (.066, .058, .066))], hair, k=0, disp=lambda p: -.012 * noise(p, 70, 4), rough=.85)
    F.add('band', [tor(Q(0, .066, -.016), .109, .0085, (-7, 0, 0), (.965, 1.13)), tor(Q(0, .076, -.016), .108, .0085, (-7, 0, 0), (.965, 1.13)), ell(Q(0, .055, -.142), (.018, .016, .014)), cone(Q(0, .05, -.145), Q(.03, -.07, -.185), .010, .014), cone(Q(0, .05, -.145), Q(-.025, -.10, -.18), .010, .014)], 'ff4fa3', k=.006, rough=.7)
    h.face(F); h.skin_arms(size=1.14)
    S.add('wraps', [cone(h.at[m + "Hand"] * .80 + h.at[m + "LowerArm"] * .20, h.at[m + "Hand"] * 1.06 - h.at[m + "LowerArm"] * .06, .036, .033) for m in ("Left", "Right")], 'f4ecd8', k=0, disp=lambda p: -.002 * np.sin(p[:, 1] * 420), rough=.95)
    h.trousers(gi, loose=.021, k=.03, disp=chars.folds(.011, 10, 1)); feet = []
    for side, m in (("Left", 1), ("Right", -1)):
        x, _, z = h.at[side + "Foot"]; feet += [cone((x, .075, z - .01), (x + m * .008, .030, z + .135), .038, .028), ell((x, .035, z - .02), (.034, .035, .042)), cone((x, .2, z + .005), (x, .08, z - .005), .036, .034)] + [cone((x + m * (i - 2) * .016, .022, z + .145), (x + m * (i - 2) * .018, .017, z + .182 - .008 * abs(i - 1.2)), .0115, .0095) for i in range(5)]
    S.add('feet', feet, SKIN, k=.01, rough=.55)
    lapel = lambda p, c: np.where(((abs(p[:, 0] * .8 + (p[:, 1] - y(1.33)) * .55) < .020) & (p[:, 2] > 0) & (p[:, 1] > y(1.07)))[:, None], np.array([.80, .78, .74]), c)
    h.shirt(gi, .018, 1.085, k=.045, cut=[cone((0, y(1.47), .13), (0, y(1.70), .10), .012, .075)], kc=.012, disp=chars.folds(.008, 12, 2), rough=.9, pat=lapel)
    S.add('collar', [tor((0, y(1.580), -.008), .076, .014, (22, 0, 0), (1, 1.1))], 'dcd8cc', k=0, rough=.9)
    h.sleeves(gi, .98, .020, .035, chars.folds(.009, 14, 6)); S.add('belt', [h.belt(1.115, .020, .032), ell((0, y(1.115), s.cd * .84 + .034), (.030, .024, .018))], 'ff4fa3', k=.006, rough=.7)
    return h


def aleika():
    """A sous chef: strong shoulders from a hot line, double-breasted jacket, blue apron and neckerchief, tall hat."""
    h = Hero('aleika'); S, y, s = h.S, h.y, h.s; white, hair, blue = 'f4f3ee', '21130e', '3f86dd'
    F = head(jaw=.060, chin=.026, cheek=.063, nose=(.0105, .0150), bridge=.017, lips=1.5, ear=.85, brow=(.0072, .012), browcol='1a0f0b', neck=.048, wide=.96)
    F.add('hair', col=hair, k=.02, disp=strands(8), rough=.45, **cap(Q, .003, .064)); F.add('knot', [ell(Q(0, -.02, -.150), (.046, .044, .036))], hair, k=0, disp=strands(9, .005), rough=.45)
    F.add('hat', [cyl(Q(0, .085, -.016), Q(0, .165, -.022), .112, .012), ell(Q(0, .215, -.028), (.142, .068, .142)), ell(Q(.05, .235, .03), (.07, .05, .07)), ell(Q(-.06, .235, -.05), (.075, .05, .075)), ell(Q(-.05, .228, .045), (.065, .048, .065))], white, k=.03, disp=lambda p: -.005 * abs(np.sin(np.arctan2(p[:, 0], p[:, 2] + .0) * 13)) * (p[:, 1] > CENTRE[1] + .17), rough=.9)
    h.face(F); S.add('hands', [f for side in ("Left", "Right") for f in h.fist(side, 1.14)] + [f for _, low in h.arms for f in low], SKIN, k=.013, rough=.55)
    h.trousers('3a3d47'); h.shoes('2a2c33', '15161a', size=.96)
    dots = lambda p, c: np.where(((np.hypot(abs(p[:, 0]) - .050, (p[:, 1] - y(1.17)) % (.085) - .0425) < .011) & (p[:, 2] > 0) & (p[:, 1] < y(1.47)) & (p[:, 1] > y(1.17)))[:, None], np.array([.22, .30, .45]), np.where(((abs(p[:, 0] - .078) < .003) & (p[:, 2] > 0))[:, None], np.array([.72, .72, .70]), c))
    h.shirt(white, .020, 1.03, k=.045, disp=chars.folds(.005, 14, 2), rough=.85, pat=dots); h.sleeves(white, 1.45, .013, .03)
    S.add('cuffs', [tor(h.at[m + "LowerArm"] * .57 + h.at[m + "Hand"] * .43, .040, .010, (0, 0, 40 * (1 if m == "Left" else -1))) for m in ("Left", "Right")], blue, k=0)
    S.add('scarf', [tor((0, y(1.585), -.008), .068, .019, (12, 0, 0), (1, 1.05)), ell((0, y(1.55), .088), (.021, .018, .016)), cone((.004, y(1.545), .090), (.028, y(1.475), .122), .010, .020), cone((-.004, y(1.545), .090), (-.024, y(1.485), .122), .010, .018)], blue, k=.012, disp=chars.folds(.003, 20, 3), rough=.8)
    S.add('belt', [h.belt(1.09, .020, .030)], blue, k=0, rough=.85); S.add('towel', [box((-s.hw * 1.10, y(.98), .02), (.030, .24, .10), (0, 10, 3), .012)], 'f2efe4', k=0, disp=chars.folds(.004, 20, 2))
    return h


def red():
    """A former captain on an internship: straight back, rolled sleeves, tie, badge and his old rucksack."""
    h = Hero('red'); S, y, s = h.S, h.y, h.s; shirt, hair = 'd1343a', '0f0e10'
    F = head(jaw=.071, chin=.033, cheek=.069, nose=(.0115, .0155), bridge=.014, lips=1.05, ear=1., brow=(.0082, .006), browcol='0f0c0c', neck=.062)
    F.add('hair', col=hair, k=.02, disp=lambda p: -.003 * noise(p, 210, 3), rough=.75, **cap(Q, -.001, .066)); F.add('crop', [ell(Q(0, .125, -.005), (.086, .046, .100))], hair, k=0, disp=lambda p: -.004 * noise(p, 170, 5), rough=.7)
    h.face(F); h.skin_arms(size=1.26)
    h.trousers('2b2f3a', loose=.009); h.shoes('1c1a1c', '0e0d0e')
    placket = lambda p, c: np.where(((abs(p[:, 0]) < .002) & (p[:, 2] > 0))[:, None], c * .6, c)
    h.shirt(shirt, .009, 1.05, disp=chars.folds(.005, 14, 2), rough=.8, pat=placket); h.sleeves(shirt, .96, .010, .024)
    S.add('cuffs', [cone(h.at[m + "UpperArm"] * .12 + h.at[m + "LowerArm"] * .88, h.at[m + "LowerArm"], .062, .060) for m in ("Left", "Right")], shirt, k=0, disp=chars.folds(.003, 24, 2), rough=.8)
    S.add('collar', [tor((0, y(1.585), -.004), .066, .015, (12, 0, 0), (1, 1.04))] + [belly((m * .012, y(1.585), .072), (m * .062, y(1.555), .070), .020, .008, (0, .3, 1)) for m in (1, -1)], 'e0484c', k=.006, rough=.8)
    z = s.cd + .020
    S.add('tie', [box((0, y(1.557), .088), (.034, .030, .024), (-20, 0, 0), .008), h.wrap(.020, lambda p: np.maximum(np.maximum(abs(p[:, 0]) - .016 - .09 * np.maximum(0, y(1.55) - p[:, 1]) * .6, p[:, 1] - y(1.57)), np.maximum(y(1.12) + .9 * abs(p[:, 0]) - p[:, 1], -p[:, 2])))], '1b1b22', k=.010, rough=.5)
    S.add('badge', [box((.085, y(1.30), z + .010), (.056, .078, .010), (-4, 14, 0), .004)], 'f4f2ea', k=0, rough=.3, pat=lambda p, c: np.where((p[:, 1] > y(1.30) + .020)[:, None], np.array([.82, .2, .22]), np.where(((abs(p[:, 0] - .078) < .012) & (abs(p[:, 1] - y(1.30)) < .014))[:, None], np.array([.45, .45, .5]), c))); S.add('clip', [cone((.085, y(1.345), z + .006), (.09, y(1.40), z + .002), .005, .005)], '9aa3aa', k=0, rough=.3)
    S.add('belt', [h.belt(1.05, .017, .018)], '1c1a1c', k=0, rough=.4); S.add('metal', [box((0, y(1.05), s.cd * .9 + .020), (.042, .036, .014), rd=.005)], 'c4c9ce', k=0, rough=.25)
    S.add('straps', [h.straps(.125, .020, 1.24, 1.66, .020)], '4a5230', k=0)
    S.add('pack', [box((0, y(1.36), -.215), (.30, .36, .16), rd=.045), box((0, y(1.30), -.305), (.20, .17, .06), rd=.025), box((0, y(1.55), -.215), (.31, .07, .18), rd=.03)] + [box((m * .165, y(1.29), -.21), (.06, .18, .11), rd=.025) for m in (1, -1)], '5c6640', k=.008, disp=chars.folds(.005, 14, 4), rough=.95)
    S.add('roll', [cyl((-.17, y(1.625), -.215), (.17, y(1.625), -.215), .052, .02)], '6d7350', k=0, disp=chars.folds(.004, 20, 5), rough=.95)
    return h


HEROES = {f.__name__: f for f in (chad, dot, mark, roxy, aleika, red)}
