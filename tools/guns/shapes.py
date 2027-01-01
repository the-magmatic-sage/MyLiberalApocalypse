"""Small parts made here: what the pack does not have. Same axes as the pack: x forward, y left, z up."""
import numpy as np


class Part:
    """Loose triangles: corners (n, 3, 3), one colour each, and which paint each takes (0 none, 1 main, 2 accent)."""

    def __init__(self, corners, normals, colours, zones):
        self.corners, self.normals, self.colours, self.zones = corners, normals, colours, zones

    def __add__(self, other):
        return Part(*(np.concatenate(pair) for pair in zip(self._all(), other._all())))

    def _all(self):
        return self.corners, self.normals, self.colours, self.zones

    def moved(self, by):
        return Part(self.corners + np.asarray(by, float), self.normals, self.colours, self.zones)

    def turned(self, matrix, about=(0, 0, 0)):
        about = np.asarray(about, float)
        return Part((self.corners - about) @ matrix.T + about, self.normals @ matrix.T, self.colours, self.zones)

    def scaled(self, by):
        return Part(self.corners * by, self.normals, self.colours, self.zones)


def pitch(degrees):
    """Turns about the y axis: positive lifts the front."""
    c, s = np.cos(np.radians(degrees)), np.sin(np.radians(degrees))
    return np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])


def flat(corners, colour, zone=0):
    corners = np.asarray(corners, float)
    normal = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    normal /= np.linalg.norm(normal, axis=1)[:, None] + 1e-9
    count = len(corners)
    return Part(corners, np.repeat(normal[:, None], 3, 1), np.tile(np.asarray(colour, float), (count, 1)), np.full(count, zone))


def box(low, high, colour, zone=0, bevel=0.15):
    """A box with its long edges cut, so it catches light like the pack's own parts."""
    low, high = np.asarray(low, float), np.asarray(high, float)
    b = min(bevel, (high - low)[1:].min() * 0.4)
    y0, z0, y1, z1 = low[1], low[2], high[1], high[2]
    ring = [(y0 + b, z0), (y1 - b, z0), (y1, z0 + b), (y1, z1 - b), (y1 - b, z1), (y0 + b, z1), (y0, z1 - b), (y0, z0 + b)]
    return prism(ring, low[0], high[0], colour, zone)


def prism(ring, x0, x1, colour, zone=0):
    tris = []
    for (ya, za), (yb, zb) in zip(ring, ring[1:] + ring[:1]):
        a, b, c, d = (x0, ya, za), (x0, yb, zb), (x1, yb, zb), (x1, ya, za)
        tris += [(a, c, b), (a, d, c)]
    for i in range(1, len(ring) - 1):
        o, p, q = ring[0], ring[i], ring[i + 1]
        tris += [((x0, *o), (x0, *p), (x0, *q)), ((x1, *o), (x1, *q), (x1, *p))]
    return flat(np.array(tris)[:, ::-1], colour, zone)


def lathe(profile, colour, zone=0, sides=14):
    """Spins (x, radius) points about the x axis."""
    tris = []
    for (xa, ra), (xb, rb) in zip(profile, profile[1:]):
        for i in range(sides):
            t0, t1 = 2 * np.pi * i / sides, 2 * np.pi * (i + 1) / sides
            a, b = (xa, ra * np.cos(t0), ra * np.sin(t0)), (xa, ra * np.cos(t1), ra * np.sin(t1))
            c, d = (xb, rb * np.cos(t1), rb * np.sin(t1)), (xb, rb * np.cos(t0), rb * np.sin(t0))
            tris += [(a, c, b), (a, d, c)]
    tris = np.array(tris)
    size = np.linalg.norm(np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]), axis=1)
    return flat(tris[size > 1e-6][:, ::-1], colour, zone)
