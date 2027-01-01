"""Writes a skinned model with a named skeleton, one texture set and optional clips as GLB."""
import io, json, struct
import numpy as np
from scipy.spatial.transform import Rotation


def split(m):
    """Position, rotation and size of a 4x4 matrix."""
    s = np.linalg.norm(m[:3, :3], axis=0)
    return m[:3, 3], Rotation.from_matrix(m[:3, :3] / s).as_quat(), s


def write(path, v, n, uv, f, weights, names, parents, rest, colour, normal=None, clips=None, credit=None, uv2=None):
    """`rest` holds world matrices per joint; `clips` is {name: (seconds, [world matrices per frame])}."""
    data, views, access = bytearray(), [], []

    def put(a, kind, comp, target=None, bounds=False):
        while len(data) % 4:
            data.append(0)
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": a.nbytes} | ({"target": target} if target else {}))
        data.extend(a.tobytes())
        entry = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
        if bounds:
            entry |= {"min": np.atleast_1d(a.min(0)).tolist(), "max": np.atleast_1d(a.max(0)).tolist()}
        access.append(entry)
        return len(access) - 1

    def picture(img):
        b = io.BytesIO()
        img.save(b, "PNG", optimize=True)
        while len(data) % 4:
            data.append(0)
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(b.getvalue())})
        data.extend(b.getvalue())
        return {"bufferView": len(views) - 1, "mimeType": "image/png"}

    F = lambda a: np.ascontiguousarray(a, np.float32)
    best = np.argsort(-weights, 1)[:, :4]
    w4 = np.take_along_axis(weights, best, 1)
    w4 = w4 / w4.sum(1, keepdims=True)
    best = np.where(w4 > 0, best, 0)
    attributes = {"POSITION": put(F(v), "VEC3", 5126, 34962, True), "NORMAL": put(F(n), "VEC3", 5126, 34962), "TEXCOORD_0": put(F(uv), "VEC2", 5126, 34962),
                  "JOINTS_0": put(best.astype(np.uint16), "VEC4", 5123, 34962), "WEIGHTS_0": put(F(w4), "VEC4", 5126, 34962)}
    if uv2 is not None:
        attributes["TEXCOORD_1"] = put(F(uv2), "VEC2", 5126, 34962)
    index = put(f.astype(np.uint32).ravel(), "SCALAR", 5125, 34963)
    clean = []
    for m in rest:  # bones without size keep the solver simple
        p, r, _ = split(m)
        c = np.eye(4)
        c[:3, :3], c[:3, 3] = Rotation.from_quat(r).as_matrix(), p
        clean.append(c)
    nodes = []
    for i, name in enumerate(names):
        local = np.linalg.inv(clean[parents[i]]) @ clean[i] if parents[i] >= 0 else clean[i]
        t, r, _ = split(local)
        kids = [k for k, p in enumerate(parents) if p == i]
        nodes.append({"name": name, "translation": t.tolist(), "rotation": r.tolist()} | ({"children": kids} if kids else {}))
    ibm = put(F(np.stack([np.linalg.inv(m).T.ravel() for m in clean]).reshape(-1, 16)), "MAT4", 5126)
    nodes.append({"name": "Body", "mesh": 0, "skin": 0})
    images = [picture(colour)] + ([picture(normal)] if normal else [])
    material = {"name": "Body", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 0.75}}
    if normal:
        material["normalTexture"] = {"index": 1}
    out = {"asset": {"version": "2.0", "generator": "tools/sculpt"} | ({"extras": {"credit": credit}} if credit else {}), "scene": 0,
           "scenes": [{"nodes": [i for i, p in enumerate(parents) if p < 0] + [len(nodes) - 1]}], "nodes": nodes,
           "meshes": [{"name": "Body", "primitives": [{"attributes": attributes, "indices": index, "material": 0}]}],
           "skins": [{"joints": list(range(len(names))), "inverseBindMatrices": ibm}], "materials": [material],
           "textures": [{"source": i} for i in range(len(images))], "images": images}
    for name, (seconds, frames) in (clips or {}).items():
        times = put(F(np.linspace(0, seconds, len(frames))), "SCALAR", 5126, None, True)
        samplers, channels = [], []
        for i in range(len(names)):
            move = []
            for g in frames:
                # Drop each joint's size change by taking only where it is and how it turned.
                def plain(k):
                    p, r, _ = split(g[k])
                    c = np.eye(4)
                    c[:3, :3], c[:3, 3] = Rotation.from_quat(r).as_matrix(), p
                    return c
                move.append(split(np.linalg.inv(plain(parents[i])) @ plain(i) if parents[i] >= 0 else plain(i)))
            turns = np.array([m[1] for m in move])
            for k in range(1, len(turns)):
                if turns[k] @ turns[k - 1] < 0:
                    turns[k] *= -1
            samplers.append({"input": times, "output": put(F(turns), "VEC4", 5126)})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": i, "path": "rotation"}})
            if parents[i] < 0 or names[i] == "Hips":
                samplers.append({"input": times, "output": put(F(np.array([m[0] for m in move])), "VEC3", 5126)})
                channels.append({"sampler": len(samplers) - 1, "target": {"node": i, "path": "translation"}})
        out.setdefault("animations", []).append({"name": name, "samplers": samplers, "channels": channels})
    while len(data) % 4:
        data.append(0)
    out |= {"accessors": access, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}
    text = json.dumps(out, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as file:
        file.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(data)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(data), 0x004E4942) + data)
