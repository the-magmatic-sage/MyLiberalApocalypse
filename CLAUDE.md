# My Liberal Apocalypse

Top-down 3D horde looter shooter in Godot 4.7.2 for AI Game Jam 2027. Solo developer: Engelbert. Plays in the browser.

Read this first. Then get the map card of the part you will work on, and read only the files and doc sections it names:

```
pip install -q graphifyy
graphify query x --seed "area:Level-up cards" --depth 1 | grep ^NODE    files, docs and pull requests
graphify section "docs/ARCHITECTURE.md#Weapons"                         one section, not the whole document
graphify query "what damages zombies?"                                  anything else in the code
```

The names of the parts are in `tools/map_areas.json`. `docs/TASKS.md` has the plan, `docs/DESIGN.md` the design, `docs/LORE.md` the story and its limits, `docs/FLAGS.md` open conflicts.

## Rules

- **`data/` and `docs/DESIGN.md` are locked.** Flag problems in `docs/FLAGS.md`; change them only when Engelbert approves. Ticking tasks and adding log lines is fine.
- Jam limits: 30+ minutes with a beginning and ending, one ZIP (ours under 100 MB), no network requests, no links or QR codes in the game or trailer, no copyrighted audio, no real people or lookalikes.
- Satire may closely parody real causes, and must stay within Twitch's rules.
- Compatibility renderer only. Check every shader in a real browser build.
- No local graphics card and no heavy Blender work. Art is made in the cloud.
- New add-on: check WebGL 2.0 support and licence, log it in `CREDITS_AND_DISCLOSURES.md`, wrap it in a small adapter.
- Log every AI tool and asset the day it is used. Never rewrite or backdate Git history.
- Bugs: reproduce, isolate, one theory with evidence, smallest fix, verify.
- Never say the game is fun or smooth. Only Engelbert can judge that.
- End build and audit replies with: What Works, 2-Minute Test Plan, Device Numbers Needed, Biggest Problem Right Now.

## Commands

```
tools/setup_godot.sh          install Godot and the web template (Linux)
tools/test.sh [test_rules]    all tests, or one file
tools/build.sh                browser ZIP, checked against the limits
tools/serve.sh                play it at http://localhost:8000
python3 tools/one_file.py builds/web builds/play.html   one file to double-click
godot --headless --fixed-fps 60 res://tools/playbot/play.tscn -- 1   a bot plays Mission 1 and prints the times
python3 tools/map_code.py     refresh the Graphify map after adding files
```
