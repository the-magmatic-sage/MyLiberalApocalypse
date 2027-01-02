"""Reads a gun from the OBUR Games weapon pack (GLB) and splits it into its loose pieces."""
import io
import json
import struct

import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

TYPES = {5126: "<f4", 5125: "<u4", 5123: "<u2"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


class Gun:
    """points (x forward, y left, z up), faces, piece number of each face (0 is the biggest), colour of each face."""

    def __init__(self, points, normals, faces, piece, colour):
        self.points, self.normals, self.faces, self.piece, self.colour = points, normals, faces, piece, colour


def find(folder, name):
    for path in sorted(folder.glob("*weapon_pack*.glb")):
        raw = path.read_bytes()
        size = struct.unpack("<I", raw[12:16])[0]
        doc, data = json.loads(raw[20:20 + size]), raw[28 + size:]
        for node in doc["nodes"]:
            if node.get("name") == name:
                return _read(doc, data, node)
    raise SystemExit(f"{name} is not in {folder}")


def _accessor(doc, data, index):
    a = doc["accessors"][index]
    view = doc["bufferViews"][a["bufferView"]]
    kind, wide = np.dtype(TYPES[a["componentType"]]), WIDTH[a["type"]]
    start, step = view.get("byteOffset", 0) + a.get("byteOffset", 0), view.get("byteStride", 0) or kind.itemsize * wide
    rows = np.ndarray((a["count"], wide), kind, data, start, (step, kind.itemsize))
    return rows.copy()


def _read(doc, data, node):
    points, normals, uvs, faces, base = [], [], [], [], 0
    for child in node["children"]:
        for part in doc["meshes"][doc["nodes"][child]["mesh"]]["primitives"]:
            at = part["attributes"]
            points.append(_accessor(doc, data, at["POSITION"]))
            normals.append(_accessor(doc, data, at["NORMAL"]))
            uvs.append(_accessor(doc, data, at["TEXCOORD_0"]))
            faces.append(_accessor(doc, data, part["indices"]).reshape(-1, 3) + base)
            base += len(points[-1])
    points, normals, uvs = (np.concatenate(x).astype(float) for x in (points, normals, uvs))
    faces = np.concatenate(faces).astype(int)
    _, same = np.unique(points.round(3), axis=0, return_inverse=True)
    welded = same.ravel()[faces]
    links = np.r_[welded[:, :2], welded[:, 1:]]
    count = welded.max() + 1
    _, label = connected_components(coo_matrix((np.ones(len(links)), links.T), (count, count)))
    label = label[welded[:, 0]]
    ids, sizes = np.unique(label, return_counts=True)
    rank = {old: new for new, old in enumerate(ids[np.argsort(-sizes, kind="stable")])}
    view = doc["bufferViews"][doc["images"][0]["bufferView"]]
    start = view.get("byteOffset", 0)
    palette = np.asarray(Image.open(io.BytesIO(data[start:start + view["byteLength"]])).convert("RGB"))
    middle = uvs[faces].mean(1) % 1
    colour = palette[(middle[:, 1] * palette.shape[0]).astype(int), (middle[:, 0] * palette.shape[1]).astype(int)]
    return Gun(points, normals, faces, np.array([rank[x] for x in label]), colour / 255.0)
