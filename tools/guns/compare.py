"""Checks with OpenCV that our melee models still look like the references they were remodelled from.

python3 tools/guns/compare.py FOLDER_WITH_THE_PACKS SHEET.png

Draws both outlines at the same length, prints how much they overlap and how different the contours are,
and saves a sheet: reference in red, ours in blue, both together in white. Needs opencv-python-headless,
which stays on the artist's computer and is no part of the game.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

import scene
from make_melee import MELEE, OUT, TURNS, straight

SIZE, LONG = (700, 460), 620


def outline(corners):
    """Filled side view, LONG pixels from end to end, with the handle's middle on the centre line."""
    flat = corners.reshape(-1, 3)
    low, long = flat[:, 0].min(), np.ptp(flat[:, 0])
    near = flat[flat[:, 0] < low + long * 0.3]
    middle = (near[:, 2].min() + near[:, 2].max()) / 2
    places = np.stack([(corners[:, :, 0] - low) / long * LONG + 40, SIZE[1] / 2 - (corners[:, :, 2] - middle) / long * LONG], 2)
    picture = np.zeros(SIZE[::-1], np.uint8)
    for triangle in places.round().astype(np.int32):
        cv2.fillConvexPoly(picture, triangle, 255)
    return cv2.morphologyEx(picture, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))


def reference(folder, name):
    spec = MELEE[name]
    path = next(p for p in sorted(folder.glob("*.glb")) if spec["file"] in p.name)
    chosen = [part for part in scene.load(path) if spec["node"] in part[0]]
    points = straight(np.concatenate([own for _, own, _, _ in chosen]))
    starts = np.cumsum([0] + [len(own) for _, own, _, _ in chosen])
    along, up = TURNS[name]
    return points[np.concatenate([faces + start for (_, _, faces, _), start in zip(chosen, starts)])] * (along, along * up, up)


def ours(name):
    points, faces = next((p, f) for title, p, f, _ in scene.load(OUT / "melee.glb", colours=False) if title[-1] == name)
    return points[faces][:, :, [2, 0, 1]]


def main(folder, sheet):
    rows = []
    for name in MELEE:
        was, now = outline(reference(folder, name)), outline(ours(name))
        # Our heads are heavier, which moves the middle: slide ours up or down to where it fits best.
        now = max((np.roll(now, by, 0) for by in range(-60, 61, 2)), key=lambda view: (was & view).sum())
        overlap = (was & now).sum() / (was | now).sum()
        contours = [max(cv2.findContours(view, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=cv2.contourArea) for view in (was, now)]
        apart = cv2.matchShapes(*contours, cv2.CONTOURS_MATCH_I2, 0)
        fuller = cv2.contourArea(contours[1]) / cv2.contourArea(contours[0])
        words = f"{name}: overlap {overlap:.0%}, contour difference {apart:.2f}, area x{fuller:.2f}"
        print(words)
        both = np.stack([now, was & now, was], 2)
        cv2.putText(both, words, (10, 26), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 1, cv2.LINE_AA)
        rows.append(both)
    if len(rows) % 2:
        rows.append(np.zeros_like(rows[0]))
    cv2.imwrite(str(sheet), np.vstack([np.hstack(rows[i:i + 2]) for i in range(0, len(rows), 2)]))


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
