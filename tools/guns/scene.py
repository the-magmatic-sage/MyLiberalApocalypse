"""Reads any GLB: every mesh with its node names, points in the scene's space, faces, and one colour a face."""
import io
import json
import struct

import numpy as np
from PIL import Image

TYPES = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def load(path, colours=True):
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    doc, blob, pictures, found = json.loads(data[20:20 + length]), data[28 + length:], {}, []

    def read(index):
        row = doc["accessors"][index]
        view = doc["bufferViews"][row["bufferView"]]
        kind, wide = np.dtype(TYPES[row["componentType"]]), WIDTH[row["type"]]
        step = view.get("byteStride", 0) or kind.itemsize * wide
        return np.ndarray((row["count"], wide), kind, blob, view.get("byteOffset", 0) + row.get("byteOffset", 0), (step, kind.itemsize)).astype(float)

    def picture(source):
        if source not in pictures:
            view = doc["bufferViews"][doc["images"][source]["bufferView"]]
            start = view.get("byteOffset", 0)
            image = Image.open(io.BytesIO(blob[start:start + view["byteLength"]])).convert("RGB")
            pictures[source] = np.asarray(image.resize((256, 256))) / 255.0
        return pictures[source]

    def paint(part, faces):
        look = doc["materials"][part["material"]].get("pbrMetallicRoughness", {}) if "material" in part else {}
        factor = np.array(look.get("baseColorFactor", (1, 1, 1, 1))[:3])
        if "baseColorTexture" not in look:
            return np.tile(factor, (len(faces), 1))
        middle = read(part["attributes"]["TEXCOORD_0"])[faces].mean(1) % 1
        pixels = picture(doc["textures"][look["baseColorTexture"]["index"]]["source"])
        return pixels[(middle[:, 1] * 255).astype(int), (middle[:, 0] * 255).astype(int)] * factor

    def walk(index, parent, names):
        node = doc["nodes"][index]
        place = np.eye(4)
        if "matrix" in node:
            place = np.array(node["matrix"]).reshape(4, 4).T
        else:
            x, y, z, w = node.get("rotation", (0, 0, 0, 1))
            turn = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
            place[:3, :3] = turn * np.array(node.get("scale", (1, 1, 1)))
            place[:3, 3] = node.get("translation", (0, 0, 0))
        place, names = parent @ place, names + [node.get("name", "")]
        if "mesh" in node:
            for part in doc["meshes"][node["mesh"]]["primitives"]:
                points = read(part["attributes"]["POSITION"]) @ place[:3, :3].T + place[:3, 3]
                faces = (read(part["indices"]).ravel() if "indices" in part else np.arange(len(points))).astype(int).reshape(-1, 3)
                found.append((names, points, faces, paint(part, faces) if colours else None))
        for child in node.get("children", ()):
            walk(child, place, names)

    for top in doc["scenes"][doc.get("scene", 0)]["nodes"]:
        walk(top, np.eye(4), [])
    return found
