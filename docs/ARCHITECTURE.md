# Architecture

Godot **4.7.2** standard build, typed GDScript, **Compatibility renderer** (WebGL 2.0). Web export has threads and native extensions off, so add-ons that need either will not work.

| Path | Holds |
| --- | --- |
| `data/` | All tuning, as JSON. Read it only through `Db` |
| `scripts/core/` | `main` (title, play, death, ending), `db`, `fx` (pools), `brain_cells` (pickups), `arena` (test ground), `shapes` (box figures for heroes without a model, hero rings), `speed_meter` |
| `scripts/figure/` | `full_body_ik` (arms and legs reach for targets on any humanoid skeleton), `figure` (what the player script may ask of any hero), `hero_body` (the sculpted kind), `box_body` (the placeholder kind) |
| `scripts/motion/` | `footwork` (gait, foot locking, stride warping), `body_weight` (lean, crouch, hang time, landing), `spring`, `ragdoll`, `ground` (height and slope, flat until a map calls `Ground.set_heights()`) |
| `scripts/player/` | `player` (movement, dodge, swing, aim), `weapon` (fire timing and heat), `levels` (Brain Cells and the cards on offer), `skill` (the R skill), `companion` (Mark's bot, Red's temps), `boosts` (the one place stat bonuses add up) |
| `scripts/swarm/` | `swarm` (every ordinary zombie), `swarm_view` (draws them in one call), `crowd_look` (clips, clothes colours), `crowd_motion` (lean, flinch, blends, step length), `fallen` (up to 8 ragdolls), `crowd_joints` (joints in every baked frame) |
| `scripts/citizens/` | `citizens` (people to rescue: fleeing, saving, biting, turning) |
| `scripts/mission/` | `mission` (objectives), `cause_director` (the Current Thing) |
| `scripts/ui/` | `hud`, `citizen_markers` (badges over citizens), `choice` (level-up cards), `roster` (character select) |
| `assets/models/` | Models and their textures, made by `tools/sculpt/` |
| `tools/rigs/` | The zombie with its skeleton, and `pose_room.tscn` (F6) to pose any figure by dragging its hands and feet, and `motion_room.tscn` (F6) to watch movement up close on bumpy ground |
| `shaders/` | `swarm` (moves, clothes, signs and hit flash of the crowd) |
| `tests/` | `runner` and `test_*.gd` |
| `graphify-out/` | Code map for `graphify query "..."`. Graphify cannot read GDScript, so `tools/map_code.py` builds it |

## Swarm

Zombies are rows in packed arrays, not nodes. One `MultiMeshInstance3D` draws them all in one call. A grid of 1.5 m cells finds neighbours. Everyone moves every tick; separation is recalculated for a third of them each tick.

Only the public functions touch the arrays: `spawn`, `step`, `clear`, `damage_ray`, `damage_arc`, `stun`, `is_held`, `query_circle`. Row numbers change when a zombie dies, so never keep one between ticks.

Citizens are not in the swarm, so nothing that damages the swarm can hurt them. Each tick `Citizens` writes their positions into `swarm.prey`, and a zombie with a citizen closer than the hero chases that instead. They are drawn in a second call.

A zombie that is knocked out leaves the arrays at once, so it cannot hurt or block anyone. `killed` fires then, and its body tumbles as a ragdoll until `popped` fires and it bursts. Ragdolls are in the same draw call: `fallen` writes their transforms to a small picture that the shader reads. After rebuilding the crowd mesh with `pack_crowd.gd`, run `tools/sculpt/pack_joints.gd` too.

A cause is a row in `data/causes.json` that changes shared movement numbers. Three are built: BAN RUNNING, END PERSONAL SPACE and ABOLISH LEFT TURNS. The rest have `"built": false` and are never picked.

Elites and bosses will be normal scenes, at most 12 alive.

## Stat bonuses

Gains and, later, gear call `player.boosts.add(stat, amount)`. Anything that uses a stat reads it through `boosts.raised()` or `boosts.lowered()`, which apply the cap from `data/boosts.json`. Never multiply a stat anywhere else.

## Heroes

One `Player` script for all. `become(id)` reads a row of `data/characters.json`: bonuses, an always-on perk (`swing`, `companions`, `dodge_hit`, `meal`, `prepared`, `marksman`) and a `skill`. A skill is one of four kinds: `blast`, `freeze`, `buff`, `summon`. A new hero is a new row plus a figure in `shapes.gd`.

## Rules

- Target on a weak laptop, in the browser: 60 fps with 80 zombies, at least 45 with 150
- No `instantiate()` during a fight. Use pools, as in `fx.gd`
- Files under 300 lines. Signals up, calls down
- Terrain: 2 m modular pieces. Terrain3D is rejected because its docs say Compatibility is not fully supported
