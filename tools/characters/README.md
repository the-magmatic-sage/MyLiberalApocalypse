# Heroes built in Blender

Chad is made here. The other five still come from `tools/sculpt/` until Engelbert has approved Chad.

Nothing here needs a graphics card: Blender runs as a Python module and draws with Cycles on the processor.

1. `python -m venv bl && bl/bin/pip install bpy scipy pillow trimesh`
2. Fetch the shared base (MakeHuman, CC0 files only, not its AGPL code) into one folder and point `MAKEHUMAN` at it:
   `src/base.obj`, `src/default_weights.mhw` and `src/default.mhskel` from `makehuman/data/` on its GitHub page, and
   `x/makehuman/data/targets.npz` from the `makehuman` 1.3.2 package on PyPI.
3. `bl/bin/python tools/characters/chad.py final 48` draws the seven check pictures in `tmp/renders/chad/`.
4. `bl/bin/python tools/characters/game.py chad` writes the game's files (about 90 seconds). Then run `godot --headless --import` twice.

| File | What it does |
|---|---|
| `base.py` | Loads the shared human mesh and its shape targets |
| `shape.py` | Shapes it into a hero on the game's skeleton: face, muscles, stance |
| `kit.py` | Clothes as shells with thickness, tubes, blocks, folds, noise |
| `chad.py` | His clothes, hair, beard, tools and paint |
| `studio.py` | Materials, lights and cameras for the pictures |
| `game.py` | Makes it light: drops hidden faces, lays out one picture, carries colour and bumps over, binds the bones, adds the faces "calm" and "shout", and puts belt tools on `Phys_` bones |

In the game `swinging.gd` finds every chain of bones whose name starts with `Phys_` and lets it swing.
