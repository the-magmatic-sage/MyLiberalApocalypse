"""Citizens who are not infected yet: our crowd's bodies with healthy skin, clean clothes and new moves.

python3 tools/sculpt/make_citizens.py <zombie.glb>     (after make_crowd.py, with the same file)
Then run: godot --headless --path . -s tools/sculpt/pack_crowd.gd
The moves are written here with the same two-bone IK the game uses, on top of the base model's legs."""
import pathlib, sys
import numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import rig, rigged

ROOT = HERE.parents[1]
TMP = ROOT / "builds/crowd"
# In the order of CrowdLook.Clip: stand, walk, panic run, cower.
FRAMES = (12, 24, 20, 20)
V = lambda *a: np.array(a, float)
base = rig.Rig(sys.argv[1])
data = np.load(TMP / "crowd.npz")
v, n, uv, f, w, kinds = [data[k] for k in ("v", "n", "uv", "f", "w", "kinds")]
rest = base.pose()
parents = rigged.parents_of(base)
names = [rigged.humanoid(x) for x in base.names]
at = {k: i for i, k in enumerate(names)}


def below(i):
    """A joint and everything that hangs from it."""
    found = [i]
    for k, p in enumerate(parents):
        if p == i:
            found += below(k)
    return found


tree = {i: below(i) for i in range(len(names))}


def turn(pose, bone, rotation):
    i = at[bone]
    pivot, m = pose[i][:3, 3].copy(), np.eye(4)
    m[:3, :3] = rotation
    m[:3, 3] = pivot - rotation @ pivot
    pose[tree[i]] = m @ pose[tree[i]]


def between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    axis, c = np.cross(a, b), a @ b
    if np.linalg.norm(axis) < 1e-6:
        return np.eye(3)
    return Rotation.from_rotvec(axis / np.linalg.norm(axis) * np.arccos(np.clip(c, -1, 1))).as_matrix()


def reach(pose, upper, lower, end, target, pole):
    """Two-bone IK: bends the limb so its end lands on the target, with the middle joint towards the pole."""
    a, b, c = [pose[at[k]][:3, 3].copy() for k in (upper, lower, end)]
    l1, l2 = np.linalg.norm(b - a), np.linalg.norm(c - b)
    line = target - a
    d = np.clip(np.linalg.norm(line), abs(l1 - l2) + 0.01, (l1 + l2) * 0.995)
    line = line / np.linalg.norm(line)
    side = pole - a - line * ((pole - a) @ line)
    side = side / np.linalg.norm(side)
    along = (l1 * l1 + d * d - l2 * l2) / (2 * d)
    middle = a + line * along + side * np.sqrt(max(l1 * l1 - along * along, 0))
    turn(pose, upper, between(b - a, middle - a))
    b, c = [pose[at[k]][:3, 3].copy() for k in (lower, end)]
    turn(pose, lower, between(c - b, a + line * d - b))


def straighten(pose, lean):
    """Gives the back its rest shape again, so nobody walks like a zombie."""
    hips = pose[at["Hips"]][:3, 3].copy()
    upright = rest.copy()
    upright[:, :3, 3] += hips - rest[at["Hips"]][:3, 3]
    upper = tree[at["Spine"]]
    pose[upper] = upright[upper]
    turn(pose, "Spine", Rotation.from_euler("x", lean, degrees=True).as_matrix())


def arms(pose, hand, elbow):
    for s, side in (("Left", 1), ("Right", -1)):
        shoulder = pose[at[s + "UpperArm"]][:3, 3].copy()
        reach(pose, s + "UpperArm", s + "LowerArm", s + "Hand", shoulder + hand(side), shoulder + elbow(side))


def stand(u):
    pose = rest.copy()
    breath = np.sin(u * 2 * np.pi)
    straighten(pose, 2 + breath)
    turn(pose, "Head", Rotation.from_euler("y", 22 * np.sin(u * 2 * np.pi), degrees=True).as_matrix())
    arms(pose, lambda s: V(s * 0.13, -0.5 + 0.01 * breath, 0.1), lambda s: V(s * 0.4, -0.3, -0.4))
    return pose


def walk(u):
    pose = base.pose("Walk_InPlace", base.length("Walk_InPlace") * u).copy()
    swing = (pose[at["LeftFoot"]][2, 3] - pose[at["RightFoot"]][2, 3]) * 0.55
    straighten(pose, 3)
    arms(pose, lambda s: V(s * 0.1, -0.49, 0.06 - s * swing), lambda s: V(s * 0.3, -0.3, -0.5))
    return pose


def panic(u):
    pose = base.pose("Run_InPlace", base.length("Run_InPlace") * 0.5 * u).copy()
    straighten(pose, 12)
    wave = u * 2 * np.pi
    arms(pose, lambda s: V(s * (0.2 + 0.1 * np.sin(wave * 2)), 0.48, 0.05 + 0.1 * np.cos(wave * 2 + s)), lambda s: V(s * 0.7, 0.15, 0.0))
    return pose


def cower(u):
    pose = rest.copy()
    shake = 0.008 * np.sin(u * 8 * np.pi)
    feet = {s: rest[at[s + "Foot"]][:3, 3].copy() for s in ("Left", "Right")}
    pose[:, :3, 3] += V(shake, -0.46, -0.08)
    for s, side in (("Left", 1), ("Right", -1)):
        reach(pose, s + "UpperLeg", s + "LowerLeg", s + "Foot", feet[s], feet[s] + V(side * 0.15, 0.5, 1.2))
        foot = rest[at[s + "Foot"]].copy()
        fix = foot @ np.linalg.inv(pose[at[s + "Foot"]])
        pose[tree[at[s + "Foot"]]] = fix @ pose[tree[at[s + "Foot"]]]
    straighten(pose, 38)
    turn(pose, "Neck", Rotation.from_euler("x", 18, degrees=True).as_matrix())
    head = pose[at["Head"]][:3, 3].copy()
    for s, side in (("Left", 1), ("Right", -1)):
        shoulder = pose[at[s + "UpperArm"]][:3, 3].copy()
        reach(pose, s + "UpperArm", s + "LowerArm", s + "Hand", head + V(side * 0.15, 0.16, 0.08), shoulder + V(side * 0.6, 0.0, 0.5))
    return pose


def normals(shape):
    _, back = np.unique(np.column_stack([v.round(4), kinds]), axis=0, return_inverse=True)
    back = back.reshape(-1)
    c = np.cross(shape[f[:, 1]] - shape[f[:, 0]], shape[f[:, 2]] - shape[f[:, 0]])
    total = np.zeros((back.max() + 1, 3))
    for k in range(3):
        np.add.at(total, back[f[:, k]], c)
    out = total[back]
    return out / (np.linalg.norm(out, axis=1, keepdims=True) + 1e-9)


moves = (stand, walk, panic, cower)
undo = np.linalg.inv(rig.blend(w, base.skin(rest)))
rows, rows_n = [], []
for shape, height in ((v, 1.0), (data["woman"], 0.95)):
    raw, raw_n = rig.apply(undo, shape), np.einsum("vab,vb->va", undo[:, :3, :3], normals(shape))
    for move, count in zip(moves, FRAMES):
        for k in range(count):
            m = rig.blend(w, base.skin(move(k / count)))
            rows.append(rig.apply(m, raw) * height)
            turned = np.einsum("vab,vb->va", m[:, :3, :3], raw_n)
            rows_n.append(turned / (np.linalg.norm(turned, axis=1, keepdims=True) + 1e-9))
rows, rows_n = np.array(rows), np.array(rows_n)
(TMP / "citizen_positions.bin").write_bytes(np.concatenate([rows, np.ones(rows.shape[:2] + (1,))], 2).astype(np.float16).tobytes())
(TMP / "citizen_normals.bin").write_bytes(((rows_n * 0.5 + 0.5) * 255).round().astype(np.uint8).tobytes())
clean = data["clean"]
Image.fromarray((np.clip(clean, 0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(ROOT / "assets/models/citizen_colour.png", optimize=True)
clips = {title: (seconds, move) for title, seconds, move in (("Stand", 3.0, stand), ("Walk", 2.0, walk), ("Panic", 0.8, panic), ("Cower", 1.5, cower))}
for file, shape, hair, dyes in (
        ("citizen_man.glb", v, 4, {0: (0.80, 0.58, 0.45), 1: (0.95, 0.93, 0.86), 2: (0.35, 0.47, 0.68), 4: (0.25, 0.17, 0.12)}),
        ("citizen_woman.glb", data["woman"], 11, {0: (0.55, 0.37, 0.27), 1: (0.60, 0.80, 0.95), 2: (0.90, 0.88, 0.82), 11: (0.15, 0.11, 0.10)})):
    rigged.write(file, base, shape, normals(shape), uv, f, w, kinds, clean, TMP, dyes, hair, clips)
