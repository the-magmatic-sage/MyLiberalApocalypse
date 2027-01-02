# Heroes built in Blender

Chad is made here, and Engelbert approved him on 2027-01-02. Mark (`mark.py`) is made here too and waits for his review. The others follow one by one. A hero with `assets/models/<name>_fit.tres` is made here; the rest still come from `tools/sculpt/`.

Nothing here needs a graphics card: Blender runs as a Python module and draws with Cycles on the processor.

1. `python -m venv bl && bl/bin/pip install bpy scipy pillow trimesh`
2. Fetch the shared base (MakeHuman, CC0 files only, not its AGPL code) into one folder and point `MAKEHUMAN` at it:
   `src/base.obj`, `src/default_weights.mhw` and `src/default.mhskel` from `makehuman/data/` on its GitHub page, and
   `x/makehuman/data/targets.npz` from the `makehuman` 1.3.2 package on PyPI.
3. `bl/bin/python tools/characters/chad.py 48` draws the seven check pictures in `tmp/renders/chad/`.
4. `bl/bin/python tools/characters/game.py chad` writes the game's files (about 90 seconds). Then run `godot --headless --import` twice.

| File | What it does |
|---|---|
| `base.py` | Loads the shared human mesh and its shape targets |
| `shape.py` | Lays it on the game's skeleton: joints, limbs, muscles, stance |
| `hero.py` | What all heroes share: poses for the pictures, studio scene, check pictures |
| `kit.py` | Clothes as shells with thickness, tubes, blocks, folds, noise |
| `chad.py` | One hero: joints, face, clothes, hair, tools, paint, and his tables for the bake |
| `look.py` | Quick pictures of body, arms, legs and face while shaping: `look.py chad arms face` |
| `studio.py` | Materials, lights and cameras for the pictures |
| `game.py` | Makes it light: drops hidden faces, lays out one picture, carries colour and bumps over, binds the bones, adds the faces "calm" and "shout", and puts belt tools on `Phys_` bones |

In the game `swinging.gd` finds every chain of bones whose name starts with `Phys_` and lets it swing.

## What a hero's file holds

Copy `chad.py`. Nothing shared has to change, so heroes can be made side by side. The file starts with `from hero import *` and defines:

| Name | What it is |
|---|---|
| `PLACES['name']=function(joints)` | Moves the joints to where the sheet has them. `put_joints()` mirrors them |
| `build()` | Returns parts, body points, bone names, weights, joints |
| `faces(v)` | `calm` and `shout`, as moves from the face the hero is built with. `calm` is the stern face for shooting |
| `brow(v)`, `jaw(v)` | Places of two face bones |
| `BUDGET`, `STRANDS`, `DYE` | Triangles for each part, colours of the light locks, parts that the locker dyes. Optional `dyed(points, colours)` leaves out stripes |
| `CARRIED` | `{ending: (triangles, swinging bones, picture size)}` for models of their own. Endings: `head` (hat), `hair` (tails, buns, ribbons), `back`, `chest` (ties, cords, scarves), `waist` (bags, tools, belts; goes when bought trousers or a bought belt is worn), `skirt` (the lower part of a jacket, aprons; goes when a bought top is worn). Parts named in `DYE` take the locker's colours here too |
| `REGION` | Optional: which part of the body moves a part with a new name: `head`, `brows`, `mouth`, `trunk`, `foot` or `body` |
| `COLLIDE` | Optional: `{"Col_Thigh_L": ("LeftUpperLeg", "LeftLowerLeg", 0.09)}`, what swinging parts bump into |
| `VIEWS`, `SHEET_POSE` | Optional: cameras, and how far to lower arms and legs for the pictures |

Swinging bones are `{"Phys_Name": (part names, side or 0 for both, top, ..., tip)}`. Two places make one stiff piece, more make a chain that bends. How stiff each kind is: `KINDS` in `scripts/figure/swinging.gd`.

`game.py` also writes `<name>_fit.tres` with the eyes, dye shades and capsules, so the scripts need no change. After the first import of a new carried model, set `process/size_limit=256` in the `.import` files of its pictures, and 512 for the body's `_1.png`.

## Making the next hero

Engelbert said of the first Chad that his arms and lower body were badly proportioned. Measure before shaping, in this order.

**Sheets**, in the project's shared folder under `art-direction/references-v6/`. File names start with:

| Hero | Turnaround | Head close-ups | Side and back |
|---|---|---|---|
| Chad | d36a4749 | close-ups/e3103b1d | close-ups/34032e0c |
| Dot | 19712e29 | close-ups/8e462a31 | close-ups/fc5fb031 |
| Mark | 044beda4 | close-ups/ae0b0efe | close-ups/42d9f3f6 |
| Roxy | 682e5ea4 | close-ups/805a9873 | close-ups/6b10f2b6 |
| Aleika | 4c32e118 | close-ups/b48af245 | close-ups/5573b424 |
| Red | 330e74e5 | close-ups/c5402eb9 | close-ups/f7ed492e |

All six together: 353c97aa. All heads: close-ups/2e4d4366. Base bodies: da2bbb85 (man), eb0c8a02 (woman).

**Steps**
1. Crop the turnaround, scale it so that the figure has the hero's height, and read off in metres: shoulder top, elbow, wrist, fingertips, belt, crotch, knee, hem, and the widths at each. Chad's, with hair 1.97 m: collar 1.65, shoulder 1.57, belt 1.00, crotch .82, knee .53, hem .23; vest half width .24 all the way down; leg .17 wide from knee to hem.
2. Put the joints where the sheet has them in `shape.bones()`. Both the mesh and the game's skeleton read it.
3. Shape the body with MakeHuman targets and `fit()`. Keep limbs slim there, and let `arms()` add the muscles: each is a hump with a place along the bone, a direction round it and a height, and a crease stays where two meet.
4. Build loose trousers and skirts as a distance field (`solid`, `melt`), not as a shell over the legs. Fitted clothes are shells; give a stiff one a `form`, as the vest has.
5. Paint strands with `streaks` and a `paint` function. Model only large locks.
6. Compare with the sheet at the same scale after every pass, then bake and look again in the game: standing, running and holding a gun (`tools/rigs/character_room.tscn`).

**Mistakes already made**
- Grooves deep enough to see become ribs in hair and beards. Keep relief under 1 mm and let colour do the rest.
- Thighs that cross the middle push the crotch down. Move the hip joints out instead of making thighs wide.
- Cloth smoothed over legs fills the gap between them and clings below the knee.
- A shell pushed out of a hollow, such as under the chest, folds over itself and grows spikes once it has thickness. Smooth the body under it first; `untangle` removes the rest.
- A shell made from too few body faces ends in a ragged edge. Take in more faces than the cut needs.
- Brows, moustache and beard must lie on the skin. Rows of locks that start at the corner of the mouth look like beads.
- Warm light in the game turns blue cloth grey, so paint it bluer than the sheet.
- `portraits.tscn -- dot` redraws one badge. Without a name it redraws all six.
- Arms that are too short cannot reach the front of every gun. After moving shoulders or arms run `tools/test.sh test_weapons` and `tools/test.sh test_figures`.
- Loose sweaters come out best as one distance field for trunk and sleeves (`hoodie_field` in `mark.py`), with the neck hole cut out of it.
- Cloth laid on other cloth with a nearest point search must leave out the walls of holes, or it gets a rough skin.
- Locks that stand upright on the crown look like horns. Raise the scalp under them and let them lie over each other.
- Forearms sink into a thick sweater when the gun sits close. Move the gun's place forward in `put_joints`, then run `test_figures`.
