"""The six heroes: a face each, then clothes over the body from anatomy.py."""
import numpy as np
import chars, detail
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


def head(jaw=.07, chin=.03, cheek=.07, nose=(.012, .016), bridge=.02, lips=1., ear=1., brow=(.0075, .010), browcol='2a1a12', neck=.05, wide=1., long=0., hook=0., bone=-.026, eye=(1., 1.), tilt=0., marks=None, far=.069, lined=0.):
    """A face from the skull out. Sizes are half widths. Returns parts sculpted round CENTRE.
    long: a longer jaw. hook: a bump on the nose. bone: height of the cheekbones. lined: how deep the lines of age are.
    eye and tilt must match hero_look.gd."""
    S = Sculpt()
    q = lambda a, b, c: tuple(V(*CENTRE) + V(a, b, c))
    low, (ew, eh) = -.120 - long, eye
    pr = [ell(q(0, .035, -.015), (.100 * wide, .118, .122)), ell(q(0, -.040 - long * .5, .036), (jaw * 1.10, .092 + long * .5, .086)), ell(q(0, low + .002, .072), (chin, .024, .032)), cone(q(-.046, .030, .100), q(.046, .030, .100), bridge * .9, bridge * .9),
          cone(q(0, .020, .112), q(0, -.030, .134), .0115, nose[1] * .78), ell(q(0, -.033, .133), (nose[1] * .86, .0125, .014)), ell(q(0, .002, .1215 + hook), (.0085, .016, .010)), cone(q(0, -.06, -.02), q(0, -.26, -.045), neck * 1.02, neck * 1.1),
          ell(q(0, -.074, .104), (.030, .0085 * lips ** .5, .017 + .004 * lips)), ell(q(0, -.091, .100), (.026, .0095 * lips ** .5, .017 + .004 * lips))]
    for m in (1, -1):
        pr += [cone(q(m * .085 * wide, -.015, -.010), q(m * jaw, -.082 - long * .6, .008), .015, .017), cone(q(m * jaw, -.082 - long * .6, .008), q(m * chin * .8, low, .078), .017, .017), ell(q(m * cheek * .80, bone, .062), (.036, .030, .036)),
               ell(q(m * jaw * .66, -.064 - long * .5, .052), (.034, .042, .036)),
               ell(q(m * nose[0], -.036, .124), (.0085, .0085, .0115)), ell(q(m * .104 * wide, -.008, -.012), (.011 * ear, .031 * ear, .021 * ear), (0, m * 18, 0)),
               cone(q(m * .021, .008 - tilt * .0003, .115), q(m * .042, .0075 + .012 * eh, .117), .0042, .005), cone(q(m * .042, .0075 + .012 * eh, .117), q(m * .063, .008 + tilt * .0004, .104), .005, .0045)]
    cut = [c for m in (1, -1) for c in (ell(q(m * .042, .003, .124), (.025 * ew, .0125 * eh, .020), (0, 0, m * tilt)), ell(q(m * .109 * wide, -.006, -.004), (.006, .019, .010)))]
    for m in (1, -1):
        pr += [tor(q(m * .107 * wide, -.006, -.012), .0215 * ear, .0048, (0, m * 18, 90), (1.28, .86)), cone(q(m * .103 * wide, -.012, .004), q(m * .104 * wide, -.022, .002), .005, .005), cone(q(m * .009, -.058, .1235), q(m * .007, -.050, .129), .0028, .0028)]
        if lined: cut.append(cone(q(m * .0225, -.045, .1215), q(m * .0385, -.074, .1035), .0020 * lined, .0012 * lined))  # smile lines
        cut += [ell(q(m * .0070, -.0475, .1285), (.0050, .0040, .0080)), cone(q(m * (nose[0] + .0095), -.026, .119), q(m * (nose[0] + .0100), -.042, .118), .0024, .0024)]  # nostrils and wings
    cut.append(ell(q(0, -.1065, .1175), (.020, .0045, .008)))
    S.add('skin', pr, SKIN, k=.018 if lined else .020, cut=cut, kc=.006, rough=.55, soft=True, pat=marks and (lambda p, c: c * marks(p - V(*CENTRE))))
    S.add('eyes', [ell(q(m * .042, .003, .0955), (.019 * ew, .0118 * eh, .0145), (0, 0, m * tilt)) for m in (1, -1)], 'efe7d8', k=0, rough=.3)
    S.add('pupils', [ell(q(m * .041, .002, .1078), (.0078, .0092, .004)) for m in (1, -1)], '2f2a24', k=0, rough=.2)
    t, rise = brow
    S.add('brows', brows(q, t, rise, far), browcol, k=.008, disp=lambda p: .0016 * abs(np.sin(p[:, 0] * 420 + 260 * p[:, 1] * np.sign(p[:, 0]))))
    return S


def spot(q, x, y, rx, ry):
    """1 in the middle of a soft patch on both sides of the face, 0 outside."""
    return np.exp(-((abs(q[:, 0]) - x) / rx) ** 2 - ((q[:, 1] - y) / ry) ** 2) * (q[:, 2] > .02)


def tone(amount, colour):
    """What to multiply skin with, to get this colour as far as amount says."""
    return 1 + amount[:, None] * (np.array(colour) - 1)


def brows(q, t, rise, far=.069):
    return [f for m in (1, -1) for f in (cone(q(m * .018, .037, .119), q(m * .046, .034 + rise * .6, .112), t, t * .95), cone(q(m * .046, .034 + rise * .6, .112), q(m * far, .033 + rise * .1, .083 + (.069 - far) * 1.2), t * .95, t * .75))]


def cap(q, grow_=0., low=.045, back=.0, ears=False, temple=.084):
    """Hair close to the skull, with a round hairline. low: its height in the middle. ears: tucked behind them."""
    cut = [box(q(0, low - .15, .115), (temple * 2, .30, .17), (-14, 0, 0), .045), box(q(0, -.13, .03), (.30, .20, .15), rd=.03)]
    if ears: cut.append(box(q(0, -.05, .045), (.40, .13, .15), rd=.02))
    return dict(prims=[ell(q(0, .040, -.020), (.106 + grow_, .121 + grow_, .126 + grow_)), ell(q(0, -.02, -.085), (.084 + grow_, .085 + back, .050 + grow_))], cut=cut, kc=.010)


def strands(seed, a=.004, n=130):
    """Locks of hair, and finer hair on them."""
    def f(p):
        x = p[:, 0] + .35 * p[:, 2] * np.sign(p[:, 0]) * (p[:, 2] < CENTRE[2])
        bend = noise(p * V(1, .4, .4), 15, seed)
        return -a * abs(np.sin(x * n + 2.5 * bend)) - a * .42 * abs(np.sin(x * n * 3.1 + 7 * bend))
    return f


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

    def collar(self, col, thick, top, low, point):
        """A shirt collar: a band round the neck, open in front, with two points."""
        def where(p):
            front = np.clip((p[:, 2] + .02) / .07, 0, 1)
            edge = self.y(low) - point * front * np.clip(1.25 - abs(abs(p[:, 0]) - .048) / .05, 0, 1)
            round_ = np.hypot(p[:, 0], p[:, 2] + .015) - .098
            return np.maximum(np.maximum(np.maximum(p[:, 1] - self.y(top) + .012 * front, edge - p[:, 1]), round_), np.where(p[:, 2] > 0, .006 + .50 * (self.y(top) - p[:, 1]) - abs(p[:, 0]), -1))
        self.S.add('collar', [self.wrap(thick, where)], col, k=0, rough=.85)

    def belt(self, at, half, thick): return self.wrap(thick, lambda p: abs(p[:, 1] - self.y(at)) - half)

    def straps(self, x, half, low, high, thick): return self.wrap(thick, lambda p: np.maximum(np.maximum(abs(abs(p[:, 0]) - x) - half, self.y(low) - p[:, 1]), np.maximum(p[:, 1] - self.y(high), -p[:, 2] - .03)))

    def shirt(self, col, loose, low, k=.024, cut=(), kc=.008, fold=.006, placket=None, **more):
        """A top cut off at the height low."""
        self.S.add('top', grow([f for i, f in enumerate(self.trunk) if i not in (9, 15)] + self.caps, loose), col, k=k, cut=[box((0, self.y(low) - .5, 0), (1.4, 1, 1), rd=.006)] + list(cut), kc=kc, **dict(dict(disp=detail.shirt(self, fold, low, placket=placket)), **more))

    def fist(self, side, size, more=0.):
        m = 1 if side == "Left" else -1
        b, c = V(*self.at[side + "LowerArm"]), V(*self.at[side + "Hand"])
        return grow(chars.point_hand(c, c - b, (0, 1, 0), size, True, m < 0), more)

    def skin_arms(self, from_elbow=False, hands=True, size=1.25):
        """Bare arms, with the veins raised a little where there is muscle under them."""
        pr = [f for k, (up, low) in enumerate(self.arms) for f in ([] if from_elbow else up) + low]
        if hands: self.hands(size)
        arm_ = tuple(tuple(self.at["Left" + j]) for j in ("UpperArm", "LowerArm", "Hand"))
        k = .0024 * max(0, self.s.m - .6) / .7
        self.S.add('hands', pr, SKIN, k=.009, disp=lambda p: -k * chars.arm_veins(p, arm_) - .0008 * noise(p, 70, 4), rough=.55)

    def hands(self, size, forearms=False):
        fingers = [f for side in ("Left", "Right") for f in self.fist(side, size)]
        self.S.add('hands', fingers, SKIN, k=.0045, rough=.55)
        if forearms: self.S.add('hands', [f for _, low in self.arms for f in low], SKIN, k=.012, rough=.55)

    def sleeves(self, col, to=1., loose=.009, k=.018, fold=.009, **more):
        """Cloth over the arms, to a share of the way from shoulder (0) over elbow (1) to wrist (2)."""
        pr, cut = [], []
        for (up, low), side in zip(self.arms, ("Left", "Right")):
            pr += grow(up + (low if to > 1 else []), loose)
            a, b, c = [V(*self.at[side + j]) for j in ("UpperArm", "LowerArm", "Hand")]
            d = (b - a) if to <= 1 else (c - b)
            end = a + (b - a) * to if to <= 1 else b + (c - b) * (to - 1)
            cut.append(cyl(end, end + d * 1.6, .11, .004))
        self.S.add('sleeves', pr, col, k=k, cut=cut, kc=.006, disp=detail.sleeves(self, fold, to), **more)

    def trousers(self, col, loose=.012, pat=None, k=.028, fold=.011, rough=.9):
        pelvis = [self.trunk[i] for i in (2, 3, 9, 15)]
        self.S.add('pants', grow([f for l in self.legs for f in l] + pelvis, loose), col, k=k, cut=[box((0, self.y(1.07) + .5, 0), (1, 1, 1), rd=.006)], kc=.006, disp=detail.legs(self, fold), pat=pat, rough=rough)

    def shoes(self, col, sole, boot=0., size=1., laces='e9e6de'):
        sh, so, la, feet = [], [], [], []
        for side, m in (("Left", 1), ("Right", -1)):
            x, _, z = self.at[side + "Foot"]
            sh += [cone((x, .088, z - .02), (x + m * .006, .060, z + .145 * size), .050 * size, .042 * size), ell((x + m * .004, .050, z + .165 * size), (.046 * size, .036, .062 * size)), cone((x, .13 + boot, z), (x, .085, z - .012), .052 * size + boot * .1, .050 * size)]
            so += [box((x + m * .004, .018, z + .078 * size), (.090 * size, .036, .282 * size), rd=.018)]
            feet.append((x + m * .005, z))
            for i in range(4 if boot else 3):
                up, out = (.098 + i * .026, z + .062 - i * .019) if boot else (.094 + i * .016, z + .086 - i * .026)
                la += [cone((x - .024, up, out * 1.0), (x + .026, up + .004, out), .0050, .0050)]
        def toe_cap(p):
            d = np.zeros(len(p), np.float32)
            for x, z in feet: d += (abs(p[:, 0] - x) < .1) * (.0045 * detail.near(p[:, 2], z + .140 * size + 4 * (p[:, 0] - x) ** 2, .004) + .0035 * detail.near(p[:, 1], .050, .004) * (p[:, 2] < z + .12 * size))
            return d
        self.S.add('shoes', sh, col, k=.014, rough=.55, disp=toe_cap)
        self.S.add('soles', so, sole, k=0, rough=.8, disp=lambda p: .0018 * (np.sin(p[:, 2] * 330) > .3) * (p[:, 1] < .020))
        self.S.add('laces', la, laces, k=0, rough=.9)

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
    S.add('gloves', [f for side in ("Left", "Right") for f in h.fist(side, 1.44, .0035) + [cone(h.at[side + "Hand"] * .9 + h.at[side + "LowerArm"] * .1, h.at[side + "Hand"], .047, .043)]], 'c99a55', k=.005, disp=chars.folds(.0015, 24, 5), rough=.85)
    h.trousers('3f5273', pat=chars.jeans); h.shoes('7d5634', '3a2f28', boot=.05, size=1.12)
    abs_ = lambda p: np.where((p[:, 2] > .05) & (p[:, 1] < y(1.345)) & (p[:, 1] > y(1.06)), .010 * np.exp(-(p[:, 0] / .011) ** 2) + .008 * sum(np.exp(-((p[:, 1] - y(v)) / .010) ** 2) for v in (1.12, 1.20, 1.28)) * (abs(p[:, 0]) < .085), 0) - .002 * noise(p, 16, 2)
    h.shirt('a4a79f', .006, 1.045, k=.016, disp=abs_, rough=.92)
    S.add('vest', grow([f for i, f in enumerate(h.trunk) if i not in (4, 7, 9, 13, 15)], .021) + [cone((m * .05, y(1.57), -.01), (m * s.sw * .80, y(1.565), -.01), .05, .045) for m in (1, -1)], 'ff7410', k=.030,
          cut=[box((0, y(1.3), .2), (.17, .9, .30), rd=.03), cone((0, y(1.55), .05), (0, y(1.75), .05), .07, .1), box((0, y(.92), 0), (1, .32, 1), rd=.005)], kc=.006, disp=lambda p: detail.shirt(h, .005, 1.09)(p) + .004 * detail.near(abs(p[:, 0]), .1, .003) * (p[:, 2] > 0), rough=.6,
          pat=lambda p, c: np.where(((abs(p[:, 1] - y(1.15)) < .021) | ((abs(abs(p[:, 0]) - .140) < .017) & (p[:, 1] > y(1.15))))[:, None], np.array([.95, .97, .72]), c))
    S.add('belt', [h.belt(1.045, .022, .026), box((-.155, y(.985), .085), (.05, .11, .08), (0, -35, 0), .016), box((-.160, y(1.028), .09), (.056, .042, .088), (0, -35, 0), .012)], '5b3d26', k=.006)
    S.add('metal', [box((0, y(1.045), .156), (.066, .054, .022), rd=.008)], 'c9a13c', k=0, rough=.3)
    S.add('radio', [box((.140, y(1.42), .165), (.056, .096, .032), (-6, 22, 0), .01), cone((.158, y(1.465), .150), (.163, y(1.565), .135), .008, .006)], '2c3138', k=.003, rough=.60)
    hat = V(.215, y(.955), -.05)
    S.add('hardhat', [ell(hat + V(.012, 0, 0), (.085, .112, .132)), tor(hat + V(.012, 0, 0), .099, .010, (0, 0, 0), (.84, 1.32))], 'f3efe2', k=.01, cut=[box(hat + V(-.08, 0, 0), (.15, .4, .4))], kc=.004, rough=.4)
    S.add('brim', [ell(hat, (.011, .130, .150)), ell(hat + V(-.002, 0, .125), (.011, .085, .083))], 'f3efe2', k=.02, rough=.4)
    S.add('strap', [cone((.17, y(1.045), -.05), (.215, y(1.04), -.05), .012, .012)], '2c3138', k=0)
    S.add('hammer', [cone((-.215, y(1.08), .03), (-.238, y(.77), .03), .015, .018)], 'a8763f', k=0); S.add('hammerhead', [cyl((-.215, y(1.095), -.045), (-.215, y(1.095), .1), .026, .006), box((-.215, y(1.10), -.075), (.02, .035, .08), (12, 0, 0), .006)], '59616a', k=.008, rough=.3)
    return h


def dot():
    """A courier and marksman: light and quick, teal uniform, cap, ponytail, parcel on her back."""
    h = Hero('dot'); S, y, s = h.S, h.y, h.s; teal, hair = '19a994', '2b1710'
    freckles = lambda q: tone(np.clip(noise(q + 7, 330, 2) * 2.2 - .9, 0, 1) * np.maximum(spot(q, .040, -.022, .026, .013), spot(q, 0, -.012, .016, .012)), (.60, .48, .42)) * tone(.5 * spot(q, .052, -.036, .022, .018), (1.06, .78, .76))
    F = head(jaw=.053, chin=.019, cheek=.068, nose=(.0082, .0118), bridge=.011, lips=1.5, ear=.85, brow=(.0052, .013), browcol='24130d', neck=.046, wide=.96, long=-.012, bone=-.034, eye=(1.16, 1.24), tilt=3, marks=freckles, far=.065)
    F.add('hair', col=hair, k=.02, disp=strands(3), rough=.60, **cap(Q, .002, .074, ears=True))
    F.add('locks', [f for m in (1, -1) for f in (cone(Q(m * .088, .050, .050), Q(m * .094, .000, .044), .009, .007), cone(Q(m * .094, .000, .044), Q(m * .084, -.066, .050), .007, .0025))] + [cone(Q(.030, .066, .098), Q(-.040, .047, .104), .009, .005), cone(Q(-.040, .047, .104), Q(-.074, .022, .084), .005, .002)], hair, k=.010, disp=strands(3), rough=.60)
    F.add('tail', [cone(Q(0, .055, -.135), Q(0, .02, -.20), .026, .038), cone(Q(0, .02, -.20), Q(.01, -.13, -.215), .038, .032), cone(Q(.01, -.13, -.215), Q(0, -.25, -.185), .032, .010)], hair, k=.02, disp=strands(5, .005), rough=.60)
    F.add('cap', [ell(Q(0, .085, -.012), (.110, .088, .128)), ell(Q(0, .062, .135), (.072, .0085, .080), (10, 0, 0)), ell(Q(0, .172, -.012), (.012, .007, .012))], teal, k=.012, cut=[box(Q(0, -.03, 0), (.5, .17, .24), rd=.01)], kc=.004, rough=.8)
    h.face(F); h.skin_arms(size=1.12)
    h.trousers('2f3f52', loose=.009, fold=.010); h.shoes('e8ecec', teal, size=.94, laces=teal)
    h.shirt(teal, .015, 1.03, fold=.0055, rough=.85, pat=lambda p, c: np.where((abs(p[:, 1] - y(1.30)) < .010)[:, None], np.array([.93, .95, .9]), c))
    h.sleeves(teal, .5, .010)
    h.collar('eef1ea', .024, 1.625, 1.575, .030)
    S.add('straps', [h.straps(.088, .017, 1.24, 1.66, .019)], '20262e', k=0)
    S.add('pack', [box((0, y(1.37), -.192), (.27, .33, .17), rd=.018)], 'c08a4e', k=0, rough=.95, pat=lambda p, c: np.where((abs(p[:, 0]) < .024)[:, None], np.array([.90, .80, .58]), np.where(((abs(p[:, 0] - .08) < .035) & (abs(p[:, 1] - y(1.45)) < .025))[:, None], np.array([.95, .95, .92]), c)))
    return h


def mark():
    """A night-shift engineer: slim, hoodie, big headset, tired eyes."""
    h = Hero('mark'); S, y, s = h.S, h.y, h.s; violet, hair = '6f5bd6', '15131a'
    tired = lambda q: tone(.75 * spot(q, .042, -.017, .017, .007), (.70, .56, .60)) * tone(np.clip((-.046 - q[:, 1] + .25 * np.maximum(abs(q[:, 0]) - .040, 0)) / .030, 0, 1) * np.clip((q[:, 1] + .165) / .035, 0, 1) * np.clip(.50 + .5 * noise(q, 400, 3), 0, 1), (.62, .58, .60)) * tone(.6 * spot(q, 0, -.056, .030, .007), (.55, .52, .55))
    F = head(jaw=.060, chin=.025, cheek=.056, nose=(.0108, .0150), bridge=.022, lips=1.1, ear=1.08, brow=(.0098, .005), browcol='15110f', neck=.055, wide=.94, long=.016, hook=.004, bone=-.022, eye=(1.0, .90), tilt=-4, marks=tired, far=.054, lined=.8)
    F.add('hair', col=hair, k=.022, disp=strands(4, .006, 95), rough=.5, **cap(Q, .006, .074, temple=.094))
    F.add('fringe', [cone(Q(x, .135, .02), Q(x * 1.2 + d, e, f), .032, .007) for x, d, e, f in ((-.064, -.008, .070, .084), (-.034, .014, .064, .110), (-.004, .020, .080, .114), (.030, .010, .066, .110), (.060, .010, .082, .086))], hair, k=.010, disp=strands(6, .003, 190), rough=.5)
    F.add('headset', [cone(Q(m * .112, .02, -.01), Q(m * .092, .135, -.012), .011, .013) for m in (1, -1)] + [cone(Q(.092, .135, -.012), Q(.035, .183, -.014), .013, .013), cone(Q(.035, .183, -.014), Q(-.035, .183, -.014), .013, .013), cone(Q(-.035, .183, -.014), Q(-.092, .135, -.012), .013, .013)] + [cyl(Q(m * .098, -.005, -.008), Q(m * .135, -.005, -.008), .046, .012) for m in (1, -1)], 'eceaf2', k=.008, rough=.35)
    h.face(F)
    h.hands(1.22, True)
    h.trousers('3b4258', pat=chars.jeans); h.shoes('e4e0ec', '8f7bff', laces='8f7bff')
    h.shirt(violet, .020, 1.0, k=.04, fold=.010, rough=.95); h.sleeves(violet, 1.93, .016, .026, .013)
    S.add('belt', [h.belt(1.015, .022, .024)], '5f4cc0', k=0, disp=detail.ribbed, rough=.95)
    S.add('top', [tor((0, y(1.565), -.045), .082, .036, (-24, 0, 0), (1.1, 1.0)), ell((0, y(1.53), -.125), (.088, .075, .050))], violet, k=.025, disp=lambda p: -.007 * detail.ridge(p[:, 1] * 70 + 4 * p[:, 0]), rough=.95)
    S.add('pocket', [h.wrap(.030, lambda p: np.maximum(np.maximum(abs(p[:, 0]) - .105 + .5 * np.maximum(0, p[:, 1] - y(1.14)), abs(p[:, 1] - y(1.13)) - .055), -p[:, 2]))], '5f4cc0', k=0, disp=chars.folds(.003, 15, 3)); S.add('cords', [h.straps(.034, .006, 1.38, 1.55, .034)], 'eceaf2', k=0)
    return h


def roxy():
    """A karate champion: athletic legs and shoulders, white gi, pink belt and headband, high bun."""
    h = Hero('roxy'); S, y, s = h.S, h.y, h.s; gi, hair = 'f1efe6', '120d10'
    glow = lambda q: tone(.5 * spot(q, .060, -.020, .018, .010), (1.16, 1.06, 1.0)) * tone(.35 * spot(q, .058, -.050, .016, .014), (.84, .80, .80))
    F = head(jaw=.065, chin=.030, cheek=.078, nose=(.0135, .0165), bridge=.012, lips=2.1, ear=.85, brow=(.0058, .015), browcol='120b0a', neck=.049, wide=.97, bone=-.014, eye=(1.14, 1.0), tilt=8, marks=glow)
    F.add('hair', col=hair, k=.02, disp=lambda p: -.006 * noise(p, 90, 3), rough=.8, **cap(Q, .002, .078, ears=True)); F.add('bun', [ell(Q(0, .195, -.055), (.066, .058, .066))], hair, k=0, disp=lambda p: -.012 * noise(p, 70, 4), rough=.85)
    F.add('band', [tor(Q(0, .066, -.016), .109, .0085, (-7, 0, 0), (.965, 1.13)), tor(Q(0, .076, -.016), .108, .0085, (-7, 0, 0), (.965, 1.13)), ell(Q(0, .055, -.142), (.018, .016, .014)), cone(Q(0, .05, -.145), Q(.03, -.07, -.185), .010, .014), cone(Q(0, .05, -.145), Q(-.025, -.10, -.18), .010, .014)], 'ff4fa3', k=.006, rough=.7)
    h.face(F); h.skin_arms(size=1.14)
    S.add('wraps', [cone(h.at[m + "Hand"] * .80 + h.at[m + "LowerArm"] * .20, h.at[m + "Hand"] * 1.06 - h.at[m + "LowerArm"] * .06, .036, .033) for m in ("Left", "Right")], 'f4ecd8', k=0, disp=lambda p: -.002 * np.sin(p[:, 1] * 420), rough=.95)
    h.trousers(gi, loose=.021, k=.028, fold=.016); feet = []
    for side, m in (("Left", 1), ("Right", -1)):
        x, _, z = h.at[side + "Foot"]; feet += [cone((x, .075, z - .01), (x + m * .008, .030, z + .135), .038, .028), ell((x, .035, z - .02), (.034, .035, .042)), cone((x, .2, z + .005), (x, .08, z - .005), .036, .034)] + [cone((x + m * (i - 2) * .016, .022, z + .145), (x + m * (i - 2) * .018, .017, z + .182 - .008 * abs(i - 1.2)), .0115, .0095) for i in range(5)]
    S.add('feet', feet, SKIN, k=.01, rough=.55)
    lapel = lambda p, c: np.where(((abs(p[:, 0]) < .40 * (p[:, 1] - y(1.33))) & (p[:, 2] > 0))[:, None], np.array([.16, .14, .18]), c)
    h.shirt(gi, .018, 1.085, k=.032, cut=[cone((0, y(1.47), .13), (0, y(1.70), .10), .012, .075)], kc=.008, fold=.009, rough=.9, pat=lapel)
    edge = lambda p: p[:, 0] + .40 * (p[:, 1] - y(1.33))  # left over right: one long lapel down to the belt, one that ends under it
    S.add('collar', [h.wrap(.034, lambda p: np.maximum(np.maximum(abs(edge(p * V(-1, 1, 1))) - .017, y(1.10) - p[:, 1]), np.maximum(p[:, 1] - y(1.72), -p[:, 2] - .05))), h.wrap(.030, lambda p: np.maximum(np.maximum(abs(edge(p)) - .017, y(1.33) - p[:, 1]), np.maximum(p[:, 1] - y(1.72), -p[:, 2] - .05)))], 'd9d3c4', k=0, rough=.9)
    h.sleeves(gi, .98, .020, .028, .010); S.add('belt', [h.belt(1.115, .020, .032), ell((0, y(1.115), s.cd * .84 + .034), (.030, .024, .018))], 'ff4fa3', k=.006, rough=.7)
    return h


def aleika():
    """A sous chef: strong shoulders from a hot line, double-breasted jacket, blue apron and neckerchief, tall hat."""
    h = Hero('aleika'); S, y, s = h.S, h.y, h.s; white, hair, blue = 'f4f3ee', '21130e', '3f86dd'
    mole = lambda q: tone(np.clip(1.6 - np.hypot(q[:, 0] + .036, q[:, 1] + .062) / .0016, 0, 1) * (q[:, 2] > .02), (.35, .25, .22)) * tone(.45 * spot(q, .054, -.034, .020, .016), (1.05, .80, .78))
    F = head(jaw=.051, chin=.019, cheek=.064, nose=(.0092, .0128), bridge=.017, lips=1.7, ear=.85, brow=(.0056, .019), browcol='1a0f0b', neck=.048, wide=.95, long=.004, hook=.004, bone=-.022, eye=(1.18, 1.12), tilt=5, marks=mole, far=.065)
    F.add('hair', col=hair, k=.02, disp=strands(8), rough=.60, **cap(Q, .003, .086, ears=True)); F.add('sweep', [f for m, far in ((1, .060), (-1, .104)) for f in (cone(Q(.024, .094, .088), Q(.024 + m * far * .6, .074, .088), .013, .013), cone(Q(.024 + m * far * .6, .076, .086), Q(.024 + m * far * 1.06, .052, .052), .013, .011))] + [cone(Q(-.084, .050, .062), Q(-.096, -.010, .050), .007, .006), cone(Q(-.096, -.010, .050), Q(-.080, -.072, .056), .006, .002)], hair, k=.014, disp=lambda p: -.0016 * abs(np.sin(p[:, 1] * 420 + abs(p[:, 0] - .024) * 260)), rough=.60)
    F.add('hat', [cyl(Q(0, .085, -.016), Q(0, .165, -.022), .112, .012), ell(Q(0, .215, -.028), (.142, .068, .142)), ell(Q(.05, .235, .03), (.07, .05, .07)), ell(Q(-.06, .235, -.05), (.075, .05, .075)), ell(Q(-.05, .228, .045), (.065, .048, .065))], white, k=.03, disp=lambda p: -.005 * abs(np.sin(np.arctan2(p[:, 0], p[:, 2] + .0) * 13)) * (p[:, 1] > CENTRE[1] + .17), rough=.9)
    h.face(F); h.hands(1.14, True)
    h.trousers('3f4454'); h.shoes('2f323c', '15161a', size=.96, laces='5a5f6e')
    dots = lambda p, c: np.where(((np.hypot(abs(p[:, 0]) - .050, (p[:, 1] - y(1.17)) % (.085) - .0425) < .011) & (p[:, 2] > 0) & (p[:, 1] < y(1.47)) & (p[:, 1] > y(1.17)))[:, None], np.array([.22, .30, .45]), np.where(((abs(p[:, 0] - .078) < .003) & (p[:, 2] > 0))[:, None], np.array([.72, .72, .70]), c))
    h.shirt(white, .020, 1.03, k=.032, fold=.006, placket=.078, rough=.85, pat=dots); h.sleeves(white, 1.45, .013, .022)
    S.add('cuffs', [tor(h.at[m + "LowerArm"] * .57 + h.at[m + "Hand"] * .43, .040, .010, (0, 0, 40 * (1 if m == "Left" else -1))) for m in ("Left", "Right")], blue, k=0)
    S.add('scarf', [tor((0, y(1.585), -.008), .068, .019, (12, 0, 0), (1, 1.05)), ell((0, y(1.55), .088), (.021, .018, .016)), cone((.004, y(1.545), .090), (.028, y(1.475), .122), .010, .020), cone((-.004, y(1.545), .090), (-.024, y(1.485), .122), .010, .018)], blue, k=.012, disp=chars.folds(.003, 20, 3), rough=.8)
    S.add('belt', [h.belt(1.09, .020, .030)], blue, k=0, rough=.85); S.add('towel', [box((-s.hw * 1.10, y(.98), .02), (.030, .24, .10), (0, 10, 3), .012)], 'f2efe4', k=0, disp=chars.folds(.004, 20, 2))
    return h


def red():
    """A former captain on an internship: straight back, rolled sleeves, tie, badge and his old rucksack."""
    h = Hero('red'); S, y, s = h.S, h.y, h.s; shirt, hair = 'd1343a', '0f0e10'
    cleft = lambda q: abs(q[:, 0] - .050 - .10 * (q[:, 1] - .035)) < .0026
    scar = lambda q: tone((cleft(q) & (q[:, 1] > .006) & (q[:, 1] < .070) & (q[:, 2] > 0)) * .8, (1.30, 1.16, 1.16)) * tone(.35 * np.clip((-.062 - q[:, 1]) / .03, 0, 1), (.80, .80, .84))
    F = head(jaw=.078, chin=.044, cheek=.074, nose=(.0118, .0150), bridge=.016, lips=1.0, ear=1.05, brow=(.0086, .002), browcol='0f0c0c', neck=.066, wide=1.0, long=.004, bone=-.018, eye=(1.02, .84), tilt=3, marks=scar, lined=.75)
    next(g for g in F.g if g['name'] == 'brows')['cut'] = [box(Q(.050, .036, .10), (.006, .05, .08), (0, 0, -6), .001)]
    fade = lambda p, c: c + np.clip((CENTRE[1] + .075 - p[:, 1]) / .09, 0, .55)[:, None] * (np.array([.42, .30, .24]) - c)
    F.add('hair', col=hair, k=.02, disp=lambda p: -.0015 * noise(p, 210, 3), rough=.8, pat=fade, **cap(Q, -.0035, .090, temple=.092))
    F.add('crop', [box(Q(0, .124, -.004), (.172, .058, .196), (-5, 0, 0), .028), ell(Q(0, .118, .070), (.070, .030, .036))], hair, k=.02, disp=lambda p: -.005 * abs(noise(p * V(1, .5, 1), 150, 5)), rough=.7)
    h.face(F); h.skin_arms(size=1.26)
    h.trousers('333a4c', loose=.010, fold=.009); h.shoes('2a2528', '0e0d0e', laces='4a4246')
    placket = lambda p, c: np.where(((abs(p[:, 0]) < .002) & (p[:, 2] > 0))[:, None], c * .6, c)
    h.shirt(shirt, .010, 1.05, fold=.0065, placket=.014, rough=.8, pat=placket); h.sleeves(shirt, .96, .011, .020)
    S.add('cuffs', [cone(h.at[m + "UpperArm"] * .12 + h.at[m + "LowerArm"] * .88, h.at[m + "LowerArm"], .062, .060) for m in ("Left", "Right")], shirt, k=0, disp=chars.folds(.003, 24, 2), rough=.8)
    h.collar('e0484c', .034, 1.610, 1.560, .045)
    z = s.cd + .020
    S.add('tie', [box((0, y(1.557), .088), (.034, .030, .024), (-20, 0, 0), .008), h.wrap(.020, lambda p: np.maximum(np.maximum(abs(p[:, 0]) - .016 - .09 * np.maximum(0, y(1.55) - p[:, 1]) * .6, p[:, 1] - y(1.57)), np.maximum(y(1.12) + .9 * abs(p[:, 0]) - p[:, 1], -p[:, 2])))], '1b1b22', k=.010, rough=.5)
    S.add('badge', [box((.085, y(1.30), z + .010), (.056, .078, .010), (-4, 14, 0), .004)], 'f4f2ea', k=0, rough=.3, pat=lambda p, c: np.where((p[:, 1] > y(1.30) + .020)[:, None], np.array([.82, .2, .22]), np.where(((abs(p[:, 0] - .078) < .012) & (abs(p[:, 1] - y(1.30)) < .014))[:, None], np.array([.45, .45, .5]), c))); S.add('clip', [cone((.085, y(1.345), z + .006), (.09, y(1.40), z + .002), .005, .005)], '9aa3aa', k=0, rough=.3)
    S.add('belt', [h.belt(1.05, .017, .018)], '1c1a1c', k=0, rough=.4); S.add('metal', [box((0, y(1.05), s.cd * .9 + .020), (.042, .036, .014), rd=.005)], 'c4c9ce', k=0, rough=.25)
    S.add('straps', [h.straps(.125, .020, 1.24, 1.66, .020)], '4a5230', k=0)
    S.add('pack', [box((0, y(1.36), -.215), (.30, .36, .16), rd=.045), box((0, y(1.30), -.305), (.20, .17, .06), rd=.025), box((0, y(1.55), -.215), (.31, .07, .18), rd=.03)] + [box((m * .165, y(1.29), -.21), (.06, .18, .11), rd=.025) for m in (1, -1)], '5c6640', k=.004, disp=lambda p: -.003 * detail.ridge(p[:, 1] * 60) + .005 * detail.near(abs(p[:, 0]), .145, .003), rough=.95)
    S.add('roll', [cyl((-.17, y(1.625), -.215), (.17, y(1.625), -.215), .052, .02)], '6d7350', k=0, disp=chars.folds(.004, 20, 5), rough=.95)
    return h


HEROES = {f.__name__: f for f in (chad, dot, mark, roxy, aleika, red)}
