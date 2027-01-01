"""Reads a skinned glTF file: merged mesh, skeleton, weights and sampled animation."""
import io, json, struct
import numpy as np
from PIL import Image
KIND = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def matrix(t=(0, 0, 0), r=(0, 0, 0, 1), s=(1, 1, 1)):
    x, y, z, w = np.asarray(r, float) / np.linalg.norm(r)
    m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.asarray(s, float)
    m[:3, 3] = t
    return m


class Rig:
    def __init__(self, path):
        raw = open(path, "rb").read()
        size = struct.unpack("<I", raw[12:16])[0]
        self.j, self.bin = json.loads(raw[20:20 + size]), raw[28 + size:]
        self.nodes, skin = self.j["nodes"], self.j["skins"][0]
        self.joints = skin["joints"]
        self.names = [self.nodes[n]["name"] for n in self.joints]
        self.ibm = self.read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        self.parent = {c: i for i, n in enumerate(self.nodes) for c in n.get("children", [])}
        parts = []
        base = 0
        for mesh in self.j["meshes"]:
            for p in mesh["primitives"]:
                a = p["attributes"]
                v = self.read(a["POSITION"])
                w = self.read(a["WEIGHTS_0"]).astype(float)
                parts.append((v, self.read(a["NORMAL"]), self.read(a["TEXCOORD_0"]), self.read(a["TANGENT"]),
                              self.read(a["JOINTS_0"]).astype(int), w / w.sum(1, keepdims=True),
                              self.read(p["indices"]).reshape(-1, 3).astype(int) + base, mesh["name"]))
                base += len(v)
        self.v, self.n, self.uv, self.tan, self.ji, self.jw = [np.concatenate([p[k] for p in parts]) for k in range(6)]
        self.f = np.concatenate([p[6] for p in parts])
        self.face_part = np.concatenate([[p[7]] * len(p[6]) for p in parts])
        self.w = np.zeros((len(self.v), len(self.joints)), np.float32)
        for k in range(4):
            np.add.at(self.w, (np.arange(len(self.v)), self.ji[:, k]), self.jw[:, k])

    def read(self, i):
        a = self.j["accessors"][i]
        view = self.j["bufferViews"][a["bufferView"]]
        kind, n = KIND[a["componentType"]], WIDTH[a["type"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        step = view.get("byteStride", 0) or n * kind().itemsize
        out = np.ndarray((a["count"], n), kind, self.bin, start, (step, kind().itemsize)).copy()
        return out[:, 0] if n == 1 else out

    def image(self, i):
        view = self.j["bufferViews"][self.j["images"][i]["bufferView"]]
        start = view.get("byteOffset", 0)
        return Image.open(io.BytesIO(self.bin[start:start + view["byteLength"]])).convert("RGB")

    def clip(self, name):
        return next(a for a in self.j["animations"] if a["name"] == name)

    def length(self, name):
        return max(self.j["accessors"][s["input"]]["max"][0] for s in self.clip(name)["samplers"])

    def pose(self, name=None, time=0.0):
        """Joint matrices in the world, for a clip at a time, or at rest."""
        local = {i: {"t": n.get("translation", (0, 0, 0)), "r": n.get("rotation", (0, 0, 0, 1)), "s": n.get("scale", (1, 1, 1))}
                 for i, n in enumerate(self.nodes)}
        for c in self.clip(name)["channels"] if name else []:
            s = self.clip(name)["samplers"][c["sampler"]]
            times, values = self.read(s["input"]), self.read(s["output"])
            k = int(np.clip(np.searchsorted(times, time) - 1, 0, max(len(times) - 2, 0)))
            m = min(k + 1, len(times) - 1)
            u = float(np.clip((time - times[k]) / max(times[m] - times[k], 1e-6), 0, 1))
            a, b = values[k], values[m]
            path = c["target"]["path"]
            if path == "rotation" and a @ b < 0:
                b = -b
            local[c["target"]["node"]][path[0]] = a * (1 - u) + b * u
        world = {}

        def of(i):
            if i not in world:
                n = self.nodes[i]
                m = np.array(n["matrix"], float).reshape(4, 4).T if "matrix" in n else matrix(**local[i])
                world[i] = of(self.parent[i]) @ m if i in self.parent else m
            return world[i]
        return np.stack([of(n) for n in self.joints])

    def skin(self, pose):
        return pose @ self.ibm


def blend(weights, skin):
    return np.einsum("vj,jab->vab", weights, skin)


def apply(m, v):
    return np.einsum("vab,vb->va", m[:, :3, :3], v) + m[:, :3, 3]
