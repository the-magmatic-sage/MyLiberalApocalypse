"""Quick pictures while shaping a hero: builds once, then draws the views side by side in parallel.
python look.py chad body arms legs face   -> tmp/renders/look/*.png in about a minute"""
import importlib, pathlib, pickle, subprocess, sys, types
import studio
from kit import np, through

# For each view: the angles and where to look, how many metres fit, and the picture size.
VIEWS = {"body": ([(a, (0, 0.97, 0), 2.1) for a in (0, 35, 90, 180)], (500, 640)),
    "arms": ([(a, (x, 1.24, -0.03), 0.78) for a, x in ((0, 0.33), (-90, -0.30), (90, 0.30), (180, 0.33))], (450, 620)),
    "legs": ([(a, (0, 0.55, 0), 1.15) for a in (0, 90, 180)], (560, 620)),
    "face": ([(a, (0, 1.77, 0.02), 0.46) for a in (0, 38, 90, 180)], (600, 600))}
OUT = studio.OUT / "look"


def draw(name, view):
    parts = types.SimpleNamespace(all=pickle.loads((OUT / "parts.pickle").read_bytes())); importlib.import_module(name).scene(parts, 6)
    studio.OUT = OUT / f"_{view}"; studio.OUT.mkdir(exist_ok=True); shots, size = VIEWS[view]; studio.sheet(str(OUT / f"{view}.png"), shots, res=size); studio.OUT.rmdir()


def build(name):
    hero = importlib.import_module(name); P, v, names, W, B = hero.build(); hero.pose_arms(P.all, B, names, W, v, 19)
    for p in P.all:
        if p["paint"]:
            q, f = through(p["v"], p["f"], plain=1); p.update(v=q, f=f, c=np.clip(p["paint"](q), 0, 1), paint=None)
    OUT.mkdir(parents=True, exist_ok=True); (OUT / "parts.pickle").write_bytes(pickle.dumps(P.all))


if __name__ == "__main__":
    if sys.argv[1] == "draw":
        draw(*sys.argv[2:4])
    else:
        build(sys.argv[1]); jobs = [subprocess.Popen([sys.executable, pathlib.Path(__file__), "draw", sys.argv[1], view], stdout=subprocess.DEVNULL) for view in sys.argv[2:] or VIEWS]
        sys.exit(max(j.wait() for j in jobs))
