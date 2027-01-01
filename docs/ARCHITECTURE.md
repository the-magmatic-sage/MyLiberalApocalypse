# Architecture

Godot **4.7.2** standard build, typed GDScript, **Compatibility renderer** (WebGL 2.0). Web export has threads and native extensions off, so add-ons that need either will not work.

| Path | Holds |
| --- | --- |
| `data/` | All tuning, as JSON. Read it only through `Db` |
| `scripts/core/` | `main` (title, play, death, ending), `db`, `fx` (pools), `brain_cells` (pickups), `arena` (the grey test ground the tests use), `shapes` (box figures for heroes without a model, hero rings), `speed_meter` |
| `scripts/figure/` | `full_body_ik` (arms and legs reach for targets on any humanoid skeleton), `hero_body` (a playable hero's movement) |
| `scripts/player/` | `player` (movement, dodge, swing, aim), `weapon` (fire timing and heat), `levels` (Brain Cells and the cards on offer), `skill` (the R skill), `companion` (Mark's bot, Red's temps), `boosts` (the one place stat bonuses add up) |
| `scripts/swarm/` | `swarm` (every ordinary zombie), `swarm_view` (draws them in one call), `crowd_look` (clips, clothes colours) |
| `scripts/citizens/` | `citizens` (people to rescue: fleeing, saving, biting, turning) |
| `scripts/swarm/nav.gd` | Blocked ground in 1 m cells, and the way to the hero around it |
| `scripts/level/` | `level` (builds a place from `data/maps.json`), `mason` (boxes and balls merged into one mesh), `warnings` (red ground shapes, used by every boss attack) |
| `scripts/level/props.gd`, `clutter.gd` | `props` (loads the 32 props and merges them per 30 m tile; says which ones block), `clutter` (where they stand in each place) |
| `tools/props/` | `make_props.py` builds and paints every prop into `assets/models/props.glb` and its two pictures. A new prop is one function there and a row in `clutter.gd` |
| `scripts/boss/` | `foe` (anything big that weapons can hit), `boss` (what every boss shares), `larry`, `board` |
| `scripts/mission/` | `mission` (objectives), `stage` (puts them in the world: mascots, boss doors, tape, van), `mascot`, `van`, `cause_director` (the Current Thing) |
| `scripts/ui/` | `hud`, `citizen_markers` (badges over citizens), `boss_bar`, `objective_pointer`, `choice` (level-up cards), `roster` (character select) |
| `assets/models/` | Models and their textures, made by `tools/sculpt/` |
| `tools/rigs/` | The zombie with its skeleton, and `pose_room.tscn` (F6) to pose any figure by dragging its hands and feet |
| `assets/ground/` | Ground pictures, made by `tools/textures/make_ground.py` |
| `shaders/` | `swarm` (moves, clothes, signs and hit flash of the crowd) |
| `tools/playbot/` | `play` (a bot that plays a whole mission and prints the times), `tour` (pictures of every part), `clock` (work per tick) |
| `tests/` | `runner` and `test_*.gd` |
| `graphify-out/` | Code map for `graphify query "..."`. Graphify cannot read GDScript, so `tools/map_code.py` builds it |

## Swarm

Zombies are rows in packed arrays, not nodes. One `MultiMeshInstance3D` draws them all in one call. A grid of 1.5 m cells finds neighbours. Everyone moves every tick; separation is recalculated for a third of them each tick.

Only the public functions touch the arrays: `spawn`, `step`, `clear`, `damage_ray`, `damage_arc`, `stun`, `is_held`, `query_circle`. Row numbers change when a zombie dies, so never keep one between ticks.

Citizens are not in the swarm, so nothing that damages the swarm can hurt them. Each tick `Citizens` writes their positions into `swarm.prey`, and a zombie with a citizen closer than the hero chases that instead. They are drawn in a second call.

A cause is a row in `data/causes.json` that changes shared movement numbers. Three are built: BAN RUNNING, END PERSONAL SPACE and ABOLISH LEFT TURNS. The rest have `"built": false` and are never picked.

Bosses and mascots are `Foe` nodes in `swarm.foes`. Every weapon, skill and helper hits them through the swarm, so none needs its own boss code. Elites will be the same, at most 12 alive.

Walls are `TALL` (stop feet and shots) or `LOW` (stop feet only). The way to the hero is flooded out from the hero, 400 cells a tick.

## A new mission

A row in `data/maps.json`, a row in `data/missions.json`, and any new boss as a script in `scripts/boss/` listed in `Stage.BOSSES`. Every finished objective is a checkpoint.

## Stat bonuses

Gains and, later, gear call `player.boosts.add(stat, amount)`. Anything that uses a stat reads it through `boosts.raised()` or `boosts.lowered()`, which apply the cap from `data/boosts.json`. Never multiply a stat anywhere else.

## Heroes

One `Player` script for all. `become(id)` reads a row of `data/characters.json`: bonuses, an always-on perk (`swing`, `companions`, `dodge_hit`, `meal`, `prepared`, `marksman`) and a `skill`. A skill is one of four kinds: `blast`, `freeze`, `buff`, `summon`. A new hero is a new row plus a figure in `shapes.gd`.

## Ground, light and water

Everything outdoors is lit by one sun without a shadow map. At load, `Terrain` paints one picture of the map from above: sun blocked, dark corners, worn edges, lamp light. `shaders/air.gdshaderinc` shares it with the ground, scenery, water and crowd. `SoftShadows` draws the shadows of everything that moves in one call. The playing field is flat; only the hills outside the walls have height.

| Effect | How it works in the Compatibility renderer |
| --- | --- |
| Noise, normal and roughness maps, ambient occlusion | Five 2 m tiles in two texture arrays, never the same spot twice (see Size), plus dark corners in the map picture |
| Soft shadows | Painted for what stands still, worked out per pixel for what moves |
| ACES, bloom | Built into Godot's `Environment`. Anything brighter than 1.1 blooms |
| Volumetric fog | Needs Forward+. Instead `mist_over()` takes three steps through the lowest 2.6 m of air, with shafts from the map picture |
| Subsurface scattering | Needs Forward+. Instead leaves and the crowd let sun through from behind. Hero skin is separate work |
| Planar reflection | `Pond` draws the scene from under the water at a third of the size, only while the pond is on screen |
| Caustics | Two sliding noise nets on the pond's floor |

`Atmosphere.set_pretty(false)` drops bloom, mist and the reflection. G does it by hand, and five seconds under 42 fps does it automatically. If it is still slow, the 3D picture is drawn at 80% and then 65% size and stretched; a step that does not help is undone. The HUD stays sharp. `Mason` colours say what a thing is made of in their alpha: `METAL`, `LEAF`, `BRICK`, or 1 for plain paint.

## Size

`tools/build.sh` ends with `tools/size_report.py`: the heaviest files, zipped and in graphics memory, and any file packed twice.

- **Ground:** `shaders/tiling.gdshaderinc` hides repeats, so a 256-pixel tile covers 2 m. `scatter()` is stochastic tiling for grass, dirt and asphalt, 1.5 reads per picture on average. `shuffle_bricks()` and `turn_slabs()` swap whole stones for one read. New ground types should use one of the three, not a larger picture
- **Crowd:** `CrowdFrames` stores each point's movement once and copies it out at load, because the mesh repeats points at paint seams
- **Pictures:** the camera shows about 65 pixels per metre at 1080p. A prop sheet needs no more than twice that; set `process/size_limit` in its `.import` and keep the large original in Git
- **Mirror:** the crowd is on layer 2, so the pond does not draw it a second time

## Rules

- Target on a weak laptop, in the browser: 60 fps with 80 zombies, at least 45 with 150
- No `instantiate()` during a fight. Use pools, as in `fx.gd`
- Files under 300 lines. Signals up, calls down
- Terrain: 2 m modular pieces. Terrain3D is rejected because its docs say Compatibility is not fully supported
