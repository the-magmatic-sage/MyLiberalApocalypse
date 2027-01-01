"""Writes one figure of the crowd with its skeleton, using Godot's humanoid bone names."""
import pathlib
import numpy as np
from PIL import Image
import glb

RIGS = pathlib.Path(__file__).resolve().parents[1] / "rigs"
CREDIT = 'Changed from "Zombie" by pxltiger, https://sketchfab.com/3d-models/zombie-73ef58af341e46afba1da53366ed79cf, CC BY 4.0'
SAME = {"Pelvis": "Hips", "Spine1": "Spine", "Spine2": "Chest", "Neck": "Neck", "HeadJaw": "Jaw", "ArmCollarbone": "Shoulder", "ArmUpperarm": "UpperArm", "ArmForearm": "LowerArm",
        "ArmPalm": "Hand", "LegThigh": "UpperLeg", "LegCalf": "LowerLeg", "LegFoot": "Foot", "RThigh": "RightUpperLeg", "RCalf": "RightLowerLeg", "RFoot": "RightFoot", "RDigit11": "RightToes", "LegDigit11": "Toes"}
HEADS = (4, 5, 6, 7, 11)
PROPS = (8, 9)


def humanoid(name):
    short = name.replace("Base Human", "").rsplit("_", 1)[0]
    if short in SAME:
        return SAME[short]
    for s, side in (("L", "Left"), ("R", "Right")):
        if short.startswith(s) and short[1:] in SAME:
            return side + SAME[short[1:]]
    return short.strip("_") or "Root"


def parents_of(base):
    order = {node: i for i, node in enumerate(base.joints)}
    return [order.get(base.parent.get(node), -1) for node in base.joints]


def write(file, base, v, n, uv, f, w, kinds, paint, tmp, dyes, head, clips):
    """`clips` is {title: (seconds, function from 0..1 to joint matrices)}. `head` is the hair to keep."""
    hide = [k for k in HEADS if k != head] + list(PROPS)
    f = f[~np.isin(kinds, hide)[f].any(1)]
    used, packed = np.unique(f, return_inverse=True)
    texel_kind = np.load(tmp / "crowd.npz")["texel_kind"]
    dyed = paint.copy()
    for kind, dye in dyes.items():
        dyed[texel_kind == kind] *= dye
    baked = {}
    for title, (seconds, pose) in clips.items():
        steps = int(seconds * 20) + 1
        baked[title] = (seconds, [pose(k / (steps - 1)) for k in range(steps)])
    picture = Image.fromarray((np.clip(dyed, 0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)
    glb.write(RIGS / file, v[used], n[used], uv[used], packed.reshape(-1, 3), w[used], [humanoid(x) for x in base.names],
              parents_of(base), base.pose(), picture, None, baked, CREDIT)
    print(file, len(f), "triangles")
