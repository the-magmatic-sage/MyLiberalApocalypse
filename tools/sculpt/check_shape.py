"""Measures the heroes' outlines with OpenCV and compares them with drawing canons and with a reference outline.

python3 tools/sculpt/check_shape.py FOLDER [reference.png ...]
FOLDER holds front views named chad.png and so on, standing with the arms out on a plain background, 400 pixels to the metre
(tools/rigs/shape_room.gd makes them). Needs: pip install opencv-python-headless numpy. Not part of the game."""
import pathlib, sys
import cv2, numpy as np
import heroes

PER_METRE = 400
# What each number should be, in heads or head widths, from the canons named in anatomy.py. Strong heroes get the wide end.
# Shoulder to waist is only printed: the published ideal of 1.6 is a tape measure round the body, and this is a width.
WANTED = {"heads tall": (6.3, 8.0), "shoulders": (2.0, 3.5), "leg share": (0.44, 0.54)}


def outline(path):
    picture = cv2.imread(str(path)).astype(np.int16)
    mask = (np.abs(picture - picture[2, 2]).max(2) > 10).astype(np.uint8)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    shapes, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    return cv2.drawContours(np.zeros_like(mask), [max(shapes, key=cv2.contourArea)], -1, 1, -1)


def run(mask, y):
    """Width of the piece that crosses the middle of the body in this row."""
    row = mask[y]
    middle = mask.shape[1] // 2
    if not row[middle]:
        return 0
    left, right = middle, middle
    while left > 0 and row[left - 1]:
        left -= 1
    while right < len(row) - 1 and row[right + 1]:
        right += 1
    return right - left


def measure(mask, name):
    hero = heroes.HEROES[name]()
    feet = np.where(mask.any(1))[0].max()
    at = lambda height: int(feet - height * PER_METRE)
    chin, crown = hero.H[1] - 0.150 * heroes.HEAD, hero.H[1] + 0.153 * heroes.HEAD
    head = np.median([run(mask, at(hero.H[1] + d)) for d in (0.02, 0.04, 0.06)])
    shoulder = hero.at["LeftUpperArm"]
    wide = run(mask, at(shoulder[1]))  # lower down the arms are already spreading
    waist = min(run(mask, at(h * hero.u)) for h in np.arange(1.12, 1.24, 0.01))
    fork = next(h for h in np.arange(0.5, 1.1, 0.005) if run(mask, at(h)))
    return {"heads tall": crown / (crown - chin), "shoulders": wide / head, "shoulder to waist": wide / waist, "leg share": fork / crown}


if __name__ == "__main__":
    folder, wrong = pathlib.Path(sys.argv[1]), 0
    for name in heroes.HEROES:
        mask = outline(folder / f"{name}.png")
        numbers = measure(mask, name)
        text = []
        for what, value in numbers.items():
            low, high = WANTED.get(what, (0, 99))
            wrong += not low <= value <= high
            text.append(f"{what} {value:.2f}{'' if low <= value <= high else ' (wanted %.2f to %.2f)' % (low, high)}")
        for other in sys.argv[2:]:
            a, b = (cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0][0] for m in (mask, outline(other)))
            text.append(f"differs from {pathlib.Path(other).stem} by {cv2.matchShapes(a, b, cv2.CONTOURS_MATCH_I1, 0):.3f}")
        print(f"{name}: " + ", ".join(text))
    print("all shapes in range" if not wrong else f"{wrong} numbers out of range")
