"""Writes parts as a GLB: one node per part, colours on the corners, no textures."""
import json
import struct

import numpy as np

# Alpha says which paint a corner takes: see shaders/gun.gdshader.
ZONE_ALPHA = {0: 1.0, 1: 0.66, 2: 0.33}
# Pack axes (x forward, y left, z up) to Godot's (z forward, x left, y up).
TO_GODOT = np.array([[0, 1, 0], [0, 0, 1], [1, 0, 0]], float)


def write(path, parts, points, about):
    """parts: name -> (Part, pivot). points: name -> place of an empty node. All in metres, pack axes."""
    data, views, accessors, meshes, nodes = bytearray(), [], [], [], []

    def add(rows, kind, shape, target, normalized=False):
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": rows.nbytes, "target": target})
        data.extend(rows.tobytes())
        data.extend(b"\0" * (-len(data) % 4))
        entry = {"bufferView": len(views) - 1, "componentType": kind, "count": len(rows), "type": shape}
        if normalized:
            entry["normalized"] = True
        if shape == "VEC3":
            entry["min"], entry["max"] = rows.min(0).tolist(), rows.max(0).tolist()
        accessors.append(entry)
        return len(accessors) - 1

    for name, (part, pivot) in parts.items():
        place = ((part.corners.reshape(-1, 3) - pivot) @ TO_GODOT.T).astype("<f4")
        normal = (part.normals.reshape(-1, 3) @ TO_GODOT.T).astype("<f4")
        alpha = np.vectorize(ZONE_ALPHA.get)(part.zones)
        colour = (np.repeat(np.c_[part.colours, alpha], 3, 0).clip(0, 1) * 255).round().astype("u1")
        key = np.c_[(place * 20000).round(), (normal * 60).round(), colour]
        _, first, index = np.unique(key, axis=0, return_index=True, return_inverse=True)
        attributes = {"POSITION": add(place[first], 5126, "VEC3", 34962), "NORMAL": add(normal[first], 5126, "VEC3", 34962),
                      "COLOR_0": add(colour[first], 5121, "VEC4", 34962, True)}
        indices = add(index.ravel().astype("<u2"), 5123, "SCALAR", 34963)
        meshes.append({"name": name, "primitives": [{"attributes": attributes, "indices": indices, "material": 0}]})
        nodes.append({"name": name, "mesh": len(meshes) - 1, "translation": (TO_GODOT @ np.asarray(pivot, float)).tolist()})
    for name, place in points.items():
        nodes.append({"name": "at_" + name, "translation": (TO_GODOT @ np.asarray(place, float)).tolist()})
    doc = {"asset": {"version": "2.0", "generator": "tools/guns", "extras": about}, "scene": 0,
           "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": accessors,
           "bufferViews": views, "buffers": [{"byteLength": len(data)}], "materials": [{"name": "gun"}]}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    total = 28 + len(text) + len(data)
    path.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, total, len(text), b"JSON") + text
                     + struct.pack("<I4s", len(data), b"BIN\0") + data)
