"""Quick pictures while shaping a hero: builds once, then draws the views side by side in parallel.
python look.py chad body arms legs face   -> tmp/renders/look/*.png in about a minute"""
import importlib, pickle, pathlib, subprocess, sys, types
import studio
from hero import posed, scene, views
from kit import np, through

OUT = studio.OUT / "look"


def draw(name, view):
    parts = types.SimpleNamespace(all=pickle.loads((OUT / "parts.pickle").read_bytes())); scene(parts, 6)
    studio.OUT = OUT / f"_{view}"; studio.OUT.mkdir(exist_ok=True); shots, size = views(importlib.import_module(name))[view]; studio.sheet(str(OUT / f"{view}.png"), shots, res=size); studio.OUT.rmdir()


def build(name):
    P = posed(importlib.import_module(name))
    for p in P.all:
        if p["paint"]:
            q, f = through(p["v"], p["f"], plain=1); p.update(v=q, f=f, c=np.clip(p["paint"](q), 0, 1), paint=None)
    OUT.mkdir(parents=True, exist_ok=True); (OUT / "parts.pickle").write_bytes(pickle.dumps(P.all))


if __name__ == "__main__":
    if sys.argv[1] == "draw":
        draw(*sys.argv[2:4])
    else:
        build(sys.argv[1]); jobs = [subprocess.Popen([sys.executable, pathlib.Path(__file__), "draw", sys.argv[1], view], stdout=subprocess.DEVNULL) for view in sys.argv[2:] or ["body", "face"]]
        sys.exit(max(j.wait() for j in jobs))
