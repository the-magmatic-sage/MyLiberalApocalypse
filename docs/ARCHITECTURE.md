# Architecture

Godot **4.7.2** standard build, typed GDScript, **Compatibility renderer** (WebGL 2.0). Web export has threads and native extensions off, so add-ons that need either will not work.

| Path | Holds |
| --- | --- |
| `data/` | All tuning, as JSON. Read it only through `Db` |
| `scripts/core/` | `main` (moves between title, hero select, fight, break and results), `showcase` (light, and the live picture behind the title), `settings` (saved options), `db`, `fx` (pools), `brain_cells` (pickups), `arena` (test ground), `shapes` (box figures for heroes without a model, hero rings), `speed_meter` |
| `scripts/figure/` | `full_body_ik` (arms and legs reach for targets on any humanoid skeleton), `figure` (what the player script may ask of any hero), `hero_body` (the sculpted kind), `box_body` (the placeholder kind), `hero_look` (skin and eyes; each hero sets their own melanin and iris), `hero_cloth` (loose cloth that collides with hips and legs), `forearm_twist` (shares a wrist's turn with the forearm) |
| `scripts/motion/` | `footwork` (gait, foot locking, stride warping), `body_weight` (lean, crouch, hang time, landing), `spring`, `ragdoll`, `ground` (height and slope, flat until a map calls `Ground.set_heights()`) |
| `scripts/weapons/` | `armoury` (which guns, attachments and paint), `gun_model` and `gun_rig` (the gun in the hands), `reload_moves` (when the hand is where), `gun_fx`, `smoke`, `spent`, `grenades` (what shots show) |
| `scripts/player/` | `player` (movement, dodge, swing, aim), `gunplay` (aiming and firing), `weapon` (fire timing, heat, rounds and reloads), `levels` (Brain Cells and the cards on offer), `skill` (the R skill), `companion` (Mark's bot, Red's temps), `boosts` (the one place stat bonuses add up) |
| `scripts/swarm/` | `swarm` (every ordinary zombie), `swarm_view` (draws them in one call), `crowd_look` (clips, clothes colours), `crowd_motion` (lean, flinch, blends, step length), `casualties` (what a blow does to a body), `wounds` (which parts a hit tears off), `gore` (blood pools, two draw calls), `fallen` (bodies and pieces, 8 moving at once), `crowd_joints` (joints in every baked frame) |
| `scripts/citizens/` | `citizens` (people to rescue: fleeing, saving, biting, turning) |
| `scripts/mission/` | `mission` (objectives), `cause_director` (the Current Thing) |
| `scripts/ui/` | `look` (every font, colour and drawing helper), `hud` with one `*_panel` per corner, `citizen_markers` (badges over citizens), `game_screen` (base of every menu), `menus` (title, break, settings, results, credits), `choice` (level-up tags), `roster` (hero select) |
| `assets/fonts/` | Passion One and Barlow Condensed, with their licences |
| `assets/models/` | Models and their textures, made by `tools/sculpt/` |
| `tools/rigs/` | The zombie with its skeleton, and `pose_room.tscn` (F6) to pose any figure by dragging its hands and feet, and `motion_room.tscn` (F6) to watch movement up close on bumpy ground |
| `scripts/audio/` | `sfx` (plays effects, autoload `Sfx`), `sound_table` (loudness and limits), `game_sounds` (listens to the fight) |
| `assets/audio/sfx/` | Sound effects, made by `tools/sound/` |
| `shaders/` | `swarm` (moves, clothes, signs and hit flash of the crowd) |
| `tests/` | `runner` and `test_*.gd` |
| `graphify-out/` | Code map for `graphify query "..."`. Graphify cannot read GDScript, so `tools/map_code.py` builds it |

## Swarm

Zombies are rows in packed arrays, not nodes. One `MultiMeshInstance3D` draws them all in one call. A grid of 1.5 m cells finds neighbours. Everyone moves every tick; separation is recalculated for a third of them each tick.

Only the public functions touch the arrays: `spawn`, `step`, `clear`, `damage_ray`, `damage_arc`, `stun`, `is_held`, `query_circle`. Row numbers change when a zombie dies, so never keep one between ticks.

Citizens are not in the swarm, so nothing that damages the swarm can hurt them. Each tick `Citizens` writes their positions into `swarm.prey`, and a zombie with a citizen closer than the hero chases that instead. They are drawn in a second call.

A zombie that is knocked out leaves the arrays at once, so it cannot hurt or block anyone. `killed` fires then, and its body tumbles as a ragdoll and lies there for 7 seconds. With `Settings.gore` off it stays whole and `popped` fires when it bursts like a toy. Callers of `damage_ray` and `damage_arc` say what kind of blow it was (`Wounds.Kind`), and the swarm works out the rest. Ragdolls are in the same draw call: `fallen` writes their transforms to a small picture that the shader reads. After rebuilding the crowd mesh with `pack_crowd.gd`, run `tools/sculpt/pack_joints.gd` too.

A cause is a row in `data/causes.json` that changes shared movement numbers. Three are built: BAN RUNNING, END PERSONAL SPACE and ABOLISH LEFT TURNS. The rest have `"built": false` and are never picked.

Elites and bosses will be normal scenes, at most 12 alive.

## Stat bonuses

Gains and, later, gear call `player.boosts.add(stat, amount)`. Anything that uses a stat reads it through `boosts.raised()` or `boosts.lowered()`, which apply the cap from `data/boosts.json`. Never multiply a stat anywhere else.

## Heroes

One `Player` script for all. `become(id)` reads a row of `data/characters.json`: bonuses, an always-on perk (`swing`, `companions`, `dodge_hit`, `meal`, `prepared`, `marksman`) and a `skill`. A skill is one of four kinds: `blast`, `freeze`, `buff`, `summon`. A new hero is a new row plus a figure in `shapes.gd`.

## Weapons

Two kinds. The Nail Gun and Boomstick run hot and jam, as in `DESIGN.md`. The others have a magazine and reload; spare rounds never run out. Every hero can use all of them.

- `data/weapons.json` has the numbers, `data/attachments.json` what bolts on, `data/gun_looks.json` the model, sounds, recoil, colours and slots.
- `Armoury` keeps the two carried guns, attachments and paint in `user://weapons.cfg`. Add up attachments only in `Armoury.stats()`.
- `GunRig` is the only thing that moves a gun. A figure asks it where the hands go (`grip`), how the gun tips (`gun_offset`) and how the spine turns (`spine`). To change a reload, edit the tables in `reload_moves.gd`; a test checks that no hand is more than 3.5 cm off.
- The player's rigs are replaced whenever the guns change. Listen to `guns_changed` and connect to the new ones, as `GunFx` does.
- A gun's model has nodes for its moving parts and `at_` markers for the grip, muzzle, sight and so on. Make them with `python3 tools/guns/make_guns.py FOLDER_WITH_THE_PACK`, then `tools/guns/silhouettes.py` for the small pictures. The pack itself stays out of the repo.
- Paint: the alpha of each corner's colour says who paints it (see `shaders/gun.gdshader`).
- `Melee` is what the right hand swings on a heavy swing, while the left takes the gun along. It is looks and sound only: all seven hit by the `swing` numbers in `data/player.json`. Its list, and what each hero brings, is at the top of `melee.gd`; `Armoury.swung` keeps the player's choice. Remake the models with `python3 tools/guns/make_melee.py FOLDER_WITH_THE_PACKS`.
- Compare the melee models with the packs they came from: `python3 tools/guns/compare.py FOLDER_WITH_THE_PACKS SHEET.png` (needs OpenCV, which stays out of the game).
- Look at a gun up close with `tools/rigs/gun_room.tscn`.

## Supply crates

`Chests` drops up to four crates in a run: after 20 kills, after each objective, and every 70 kills more. Standing next to one opens it. `Finds` decides what is inside as the run starts, so that `Chests` can build those guns before the fight. `Progress` keeps what was found and the Aura Coins; always go through it. The two starter guns and each hero's own melee weapon are free, everything else has to be found. Anything can be tried at the bench, but `Armoury.drop_locked()` keeps what was not found from coming along. The crate model comes from `tools/guns/make_crate.py`.

`Figure.looking` is the place the hero's head turns to. `Gunplay.aim()` sets it to the point under the cursor.

## Money, unlocks and clothes
- `Progress` is the only owner of `user://progress.cfg`: Aura Coins and every unlock. Use `Progress.owns(kind, id)`, `unlock(kind, id)`, `buy(kind, id, price)` and `earn(coins)`. Kinds so far: `clothes`, and `gun`, `attachment`, `melee` for weapon chests.
- Coins on the ground are `AuraCoins`. `Main.purse` counts one run and is saved whenever the fight stops. Prices and pay are in `data/mall.json`.
- `Wardrobe` keeps what each hero wears. Clothes never change a stat.
- `Dresser` puts an outfit on a figure, sculpted or boxes. Items with a `model` hang on a bone and are measured from the body at rest. Items with a `cloth` are cut by `Tailor` from the hero's own mesh, with the same bones, so they fit any hero with humanoid bone names. Skin under a garment is left out, and hair is pressed flat under a hat.
- A built-in hat or backpack that should hide is a mesh called `OwnHead` or `OwnBack` under the skeleton.
- Remake the items with `python3 tools/clothes/make_clothes.py`. See them on any hero in `tools/rigs/fitting_room.tscn`; run it with `-- icons assets/ui/clothes` to redraw the mall's pictures.
- A new piece: a row in `data/mall.json`, its model or pattern, and its picture. A store holds six at most.
## Sound effects

`Sfx.play("explosion", at)` from anywhere. Leave `at` out for sounds without a place. `Sfx.loop("van_loop", true)` starts a repeating one. At most 24 effects sound at once, and each has its own limit in `sound_table`, so 300 zombies stay readable. Important sounds take a voice from chatter.

`GameSounds` connects to signals and watches the run, so fight code has no audio in it. Every button clicks by itself. Effects use the `Sfx` bus, or `Master` while that bus does not exist. Big moments call `duck(seconds)` on the group `music`.

Names ending in a number are versions of one sound, picked at random. To add a sound: a recipe in `tools/sound/`, then a row in `sound_table`. Gun, reload, casing, crate and melee sounds are cut from CC0 recordings by `tools/sound/recorded.py`; it needs a folder with the recordings, which are not in the repository.

## Menus and display

The look is a hardware-store clearance flyer: ink, cream paper, price stickers and hazard tape. Take colours, fonts and shapes from `Look`, never from a new number. Panels draw themselves and redraw only when what they show has changed.

`Main._enter(state)` closes every screen and shows what the state needs. A new menu extends `GameScreen`, builds itself in `_build()` and sets `first` to the button that Enter or A should press. Menus send signals up; only `Main` changes the state. Settings show a volume slider for each audio bus that exists.

When a source is added to `CREDITS_AND_DISCLOSURES.md`, add it to `credits_screen.gd` too, without a link.

## Rules

- Target on a weak laptop, in the browser: 60 fps with 80 zombies, at least 45 with 150
- No `instantiate()` during a fight. Use pools, as in `fx.gd`
- Files under 300 lines. Signals up, calls down
- Terrain: 2 m modular pieces. Terrain3D is rejected because its docs say Compatibility is not fully supported
