# Architecture

Godot **4.7.2** standard build, typed GDScript, **Compatibility renderer** (WebGL 2.0). Web export has threads and native extensions off, so add-ons that need either will not work.

| Path | Holds |
| --- | --- |
| `data/` | All tuning, as JSON. Read it only through `Db` |
| `scripts/core/` | `main` (moves between title, hero select, fight, break and results), `showcase` (light, and the live picture behind the title), `settings` (saved options), `db`, `fx` (pools), `brain_cells` (pickups), `arena` (the grey test ground the tests use), `shapes` (box figures for heroes without a model, hero rings), `speed_meter` |
| `scripts/figure/` | `full_body_ik` (arms and legs reach for targets on any humanoid skeleton), `figure` (what the player script may ask of any hero), `hero_body` (the sculpted kind), `hero_style` (each hero's own walk, stance and dodge), `hero_legs` (feet and hip height), `hero_fall` (knocked out), `box_body` (the placeholder kind), `hero_look` (skin, eyes, and hats or packs as models of their own; each hero sets their own melanin and iris), `hero_face` (blinks, glances, habits, and faces for shooting, shouting and pain), `hero_cloth` (loose cloth that collides with hips and legs; each hero has a cut), `forearm_twist` (shares a wrist's turn with the forearm), `swinging` (springs for bones called `Phys_…`, such as Chad's hammer and pouches) |
| `scripts/motion/` | `footwork` (gait, foot locking, stride warping), `body_weight` (lean, crouch, hang time, landing), `act` (whole-body moves such as a punch, a kick or a roll, as tables of key poses; `figure.act(name)` plays one), `swing_chain` (a swing from hips to hand), `spring`, `ragdoll`, `ground` (height and slope, flat until a map calls `Ground.set_heights()`) |
| `scripts/weapons/` | `armoury` (which guns, attachments and paint), `gun_model` and `gun_rig` (the gun in the hands), `reload_moves` (when the hand is where), `gun_fx`, `smoke`, `spent`, `grenades` (what shots show) |
| `scripts/player/` | `player` (movement, dodge, swing, aim), `gunplay` (aiming, firing, choosing a gun), `rush` (the dodge and every charge), `weapon` (fire timing, heat, rounds and reloads), `levels` (Brain Cells and the cards on offer), `skill` (each of the three skills on Q, E and R), `companion` (Mark's bot, Red's temps), `boosts` (the one place stat bonuses add up) |
| `scripts/swarm/` | `swarm` (every ordinary zombie), `swarm_view` (draws them in one call), `crowd_look` (clips, clothes colours), `crowd_motion` (lean, flinch, blends, step length, limps, turning), `casualties` (what a blow does to a body), `wounds` (which parts a hit tears off), `gore` (blood pools, two draw calls), `fallen` (bodies and pieces, 8 moving at once), `crowd_joints` (joints in every baked frame) |
| `scripts/citizens/` | `citizens` (people to rescue: fleeing, saving, biting, turning) |
| `scripts/swarm/nav.gd` | Blocked ground in 1 m cells, and the way to the hero around it |
| `scripts/level/` | `level` (builds a place from `data/maps.json`), `mason` (boxes, lathed and bent shapes, cloth, hedges and glass merged into one mesh; the alpha of a colour names the material), `warnings` (red ground shapes, used by every boss attack) |
| `scripts/level/props.gd`, `clutter.gd` | `props` (loads the 32 props and 24 vehicles and merges them per 30 m tile, one mesh for each of the two picture sheets; says which ones block, which stop shots, and which take a paint colour), `clutter` (where they stand in each place) |
| `scripts/level/houses.gd` | The six houses, built with Mason: shingled or metal roofs, garages, awnings, dormers. Each fills its block in `maps.json` exactly. `scenery.gdshader` opens a hole in any roof or tree that stands between the camera and the hero; `Main` tells it where the hero is. Near the map edge the camera holds back (`Main.view_middle`), so the hero is not always in the middle of the screen |
| `scripts/level/plants.gd` | Grass, garden plants, flowers and fir trees, made from bent leaves in code, so there is no file to download. Merged per 30 m tile, one material (`shaders/plants.gdshader`, wind included). All but the firs stay under hip height |
| `scripts/level/city.gd` | The city kit for the warehouse prologue and Premium Plaza: 11 buildings and 23 street, roof and rubble pieces in six looks, built with Mason, so no download and at most two draw calls per 30 m tile. `add(kind, at, degrees, look, floors, words, height)`, then `finish()`. `City.area` says what ground a piece covers, so the level can block it, and `lamps` what to light. Nothing in the game uses it yet. Pictures of every piece: `tools/playbot/city.tscn`. Keep buildings beside and south of the play space at two floors or less |
| `tools/props/` | `make_props.py` builds and paints every prop into `assets/models/props.glb` and its two pictures. A new prop is one function there and a row in `clutter.gd`. `make_vehicles.py` does the same for cars, bikes, construction and service vehicles and garden tools (`garden.py`), all in `vehicles.glb`. Its colour picture stays at 2048, because at 1024 the lettering on the trucks cannot be read |
| `scripts/mission/` | `mission` (objectives), `stage` (puts them in the world: mascots, boss doors, tape, van), `crowd_size` (how many zombies this computer gets, and what each is worth), `mascot`, `van`, `scanner` (carried, thrown and set down for the scans), `cause_director` (the Current Thing) |
| `scripts/ui/` | `look` (every font, colour and drawing helper), `hud` with one `*_panel` per corner, `zombie_marks` (the zombie aimed at, hit numbers, cursor ticks), `radar`, `foe_tags` (names and hints over mascots, boss seats and hold circles), `skill_icon`, `notice_card`, `citizen_markers` (badges over citizens), `boss_bar`, `objective_pointer`, `game_screen` (base of every menu), `menus` (title, break, settings, results, credits), `choice` (level-up tags), `roster` (hero select) |
| `scripts/boss/` | `foe` (anything big that weapons can hit), `boss` (what every boss shares), `larry`, `board`, `tenure` (boards first, then a pulse, a quiz and a group project), `occupation` (two of `protester`, one pool of health) |
| `scripts/level/campus.gd` | Unlearning University: a `Level` with its own buildings, lamps and shortcut gates |
| `scripts/figure/boss_body.gd` | The sculpted bosses' skeleton and movement. `tools/sculpt/make_boss.py` bakes the models |
| `scripts/swarm/elites.gd` | Lantern Bearer, Fact Checker and Student Union. They are rows in the swarm with a job, at most 12 alive |
| `assets/fonts/` | Passion One and Barlow Condensed, with their licences |
| `assets/models/` | Models and their textures, made by `tools/sculpt/`. `anatomy.py` holds the body and each hero's measurements, `heroes.py` their faces and clothes, `make_hero.py` bakes them, `check_shape.py` measures them. Chad is built in Blender by `tools/characters/` instead: see its README |
| `tools/rigs/` | The zombie with its skeleton, and `pose_room.tscn` (F6) to pose any figure by dragging its hands and feet, and `motion_room.tscn` (F6) to watch movement up close on bumpy ground |
| `scripts/audio/` | `sfx` (plays effects, autoload `Sfx`), `sound_table` (loudness and limits), `game_sounds` (listens to the fight), `music` (crossfades, fight layer, stings, ducking), `conductor` (listens to `main` and picks the track) |
| `assets/audio/` | Music, stings and ambience, made by `tools/music/` |
| `assets/audio/sfx/` | Sound effects, made by `tools/sound/` |
| `assets/ground/` | Ground pictures, made by `tools/textures/make_ground.py` |
| `assets/walls/` | Wall, roof, wood, cloth and leaf pictures for `scenery.gdshader`, packed by `tools/textures/make_walls.py` from Poly Haven surfaces (CC0). The shader also rounds the edges of boxes and draws the rooms behind lit windows, so neither costs a triangle |
| `shaders/` | `swarm` (moves, clothes, signs and hit flash of the crowd) |
| `tools/playbot/` | `play` (a bot that plays a whole mission and prints the times), `tour` (pictures of every part), `clock` (work per tick) |
| `tests/` | `runner` and `test_*.gd` |
| `graphify-out/` | Code map for `graphify query "..."`. Graphify cannot read GDScript, so `tools/map_code.py` builds it |

## Swarm

Zombies are rows in packed arrays, not nodes. One `MultiMeshInstance3D` draws them all in one call. A grid of 1.5 m cells finds neighbours. Everyone moves every tick; separation is recalculated for a third of them each tick.

Only the public functions touch the arrays: `spawn`, `step`, `clear`, `damage_ray`, `damage_arc`, `stun`, `is_held`, `query_circle`. Row numbers change when a zombie dies, so never keep one between ticks.

Citizens are not in the swarm, so nothing that damages the swarm can hurt them. Each tick `Citizens` writes their positions into `swarm.prey`, and a zombie with a citizen closer than the hero chases that instead. They are drawn in a second call.

A zombie that is knocked out leaves the arrays at once, so it cannot hurt or block anyone. `killed` fires then, and its body tumbles as a ragdoll and lies there for 7 seconds. With `Settings.gore` off it stays whole and `popped` fires when it bursts like a toy. Callers of `damage_ray` and `damage_arc` say what kind of blow it was (`Wounds.Kind`), and the swarm works out the rest. Ragdolls are in the same draw call: `fallen` writes their transforms to a small picture that the shader reads. After rebuilding the crowd mesh with `pack_crowd.gd`, run `tools/sculpt/pack_joints.gd` too.

A cause is a row in `data/causes.json` that changes shared movement numbers. Three are built: BAN RUNNING, END PERSONAL SPACE and ABOLISH LEFT TURNS. The rest have `"built": false` and are never picked.

Bosses and mascots are `Foe` nodes in `swarm.foes`. Every weapon, skill and helper hits them through the swarm, so none needs its own boss code. Elites are rows in the swarm instead: `Elites` tells them what to do with `swarm.command()`.

Walls are `TALL` (stop feet and shots) or `LOW` (stop feet only). The way to the hero is flooded out from the hero, 400 cells a tick.

## A new mission

A row in `data/maps.json`, a row in `data/missions.json`, and any new boss as a script in `scripts/boss/` listed in `Stage.BOSSES`. Every finished objective is a checkpoint. `Main.ROUTE` is the order of the stops, and the map's `style` picks the builder (`campus` or the suburb).

## Crowd size

`alive` in `data/missions.json` is written for 62 zombies at the fullest. `CrowdSize` scales it so that the fullest moment has as many as the player's setting (150 normally), and changes health, touch damage and pay per zombie the other way, so that a mission is about as hard at 40 as at 250. Check it with the bot: `tools/playbot/play.tscn -- 1 crowd=80`.

## Stat bonuses

Gains and, later, gear call `player.boosts.add(stat, amount)`. Anything that uses a stat reads it through `boosts.raised()` or `boosts.lowered()`, which apply the cap from `data/boosts.json`. Never multiply a stat anywhere else.

## Heroes

One `Player` script for all. `become(id)` reads a row of `data/characters.json`: bonuses, an always-on perk (`swing`, `companions`, `dodge_hit`, `meal`, `prepared`, `marksman`) and three `skills`, in the order Q, E, R. `Player.skills` holds them. `Skill` knows nine kinds: `blast`, `burn`, `rush`, `shot`, `throw`, `pull`, `freeze`, `buff`, `summon`. A new skill of a known kind is only a row; a new kind also needs a sound in `GameSounds.SKILLS`. `act` in a row names the body move for `Figure.act()` and changes nothing else. A new hero is a new row plus a figure in `shapes.gd`.

## Weapons

90 guns and 36 melee weapons. Two kinds of gun. The Nail Gun and Boomstick run hot and jam, as in `DESIGN.md`. The others have a magazine and reload; spare rounds never run out. Every hero can use all of them.

- `data/weapons.json` has the numbers, `data/attachments.json` what bolts on, `data/gun_looks.json` the model, class (the bench's tabs), sounds, recoil, colours and slots.
- What makes a gun special is an optional number in its `weapons.json` row: `burst` (shots per pull), `spin` (speeds up while firing), `first` and `last` (times the damage of the first or last round), `crit` and `crit_power`, `bounce` (share of the damage for a second zombie), `refund` (chance that a kill gives a round back), `blast` (metres), `fly` (a round you can see travel: rocket, ball, grenade). Write what it does in `trait` in `gun_looks.json`; the card shows it.
- New guns have to land near the others: `test_weapons` checks the sustained damage of every gun with a magazine, and that the strongest build stays under the limit.
- `Armoury` keeps the carried guns (two at first, four at most; the arrays hold no empty slots), attachments and paint in `user://weapons.cfg`. Add up attachments only in `Armoury.stats()`.
- `GunRig` is the only thing that moves a gun. A figure asks it where the hands go (`grip`), how the gun tips (`gun_offset`) and how the spine turns (`spine`). Each gun names its reload (`move`): mag, belt, shells, cylinder, break, clip, speed, tube or fresh. To change one, edit the tables in `reload_moves.gd`; a test checks that no hand is more than 3.5 cm off.
- The player's rigs are replaced whenever the guns change. Listen to `guns_changed` and connect to the new ones, as `GunFx` does.
- A gun's model has nodes for its moving parts and `at_` markers for the grip, muzzle, sight and so on. Make them with `python3 tools/guns/make_guns.py FOLDER_WITH_THE_PACK`, then `tools/guns/silhouettes.py` for the small pictures. Where each newer gun sits in the pack, and where it splits, is a row in `tools/guns/more_guns.py`. The pack itself stays out of the repo.
- Paint: the alpha of each corner's colour says who paints it (see `shaders/gun.gdshader`). A wrap is a pattern in the second colour over the main one; the names are in `Armoury.WRAPS`, the patterns in the shader, in the same order.
- `Melee` is what the right hand swings on a heavy swing, while the left takes the gun along. Each has its own damage, reach, width, speed and shove in `data/melee.json`, and a `move`: swing, stab or spin. What each hero brings is at the top of `melee.gd`; `Armoury.swung` keeps the player's choice. Remake the models with `python3 tools/guns/make_melee.py FOLDER_WITH_THE_PACKS`; the rows are in `more_melee.py`.
- Compare the melee models with the packs they came from: `python3 tools/guns/compare.py FOLDER_WITH_THE_PACKS SHEET.png` (needs OpenCV, which stays out of the game).
- Look at a gun up close with `tools/rigs/gun_room.tscn`.

## Supply crates

`Chests` drops up to four crates in a run: after 20 kills, after each objective, and every 70 kills more. Going back to a checkpoint does not bring new ones. F opens one from close by (the `interact` action, for anything else to pick up later). `Finds` decides what is inside as the run starts, so that `Chests` can build those guns before the fight. With so many weapons, a crate with a gun also sends two of the same class to the bench, and one with a melee weapon sends one more (`Finds.MORE`). `Progress` keeps what was found and the Aura Coins; always go through it. The two starter guns and each hero's own melee weapon are free, everything else has to be found. Anything can be tried at the bench, but `Armoury.drop_locked()` keeps what was not found from coming along. The crate model comes from `tools/guns/make_crate.py`.

`Figure.looking` is the place the hero's head turns to. `Gunplay.aim()` sets it to the point under the cursor.

## Money, unlocks and clothes

- `Progress` is the only owner of `user://progress.cfg`: Aura Coins and every unlock. Use `Progress.owns(kind, id)`, `unlock(kind, id)`, `buy(kind, id, price)` and `earn(coins)`. Kinds so far: `clothes`, and `gun`, `attachment`, `melee` for weapon chests.
- Coins on the ground are `AuraCoins`. `Main.purse` counts one run and is saved whenever the fight stops. Prices and pay are in `data/mall.json`.
- `Wardrobe` keeps what each hero wears. Clothes never change a stat.
- `Dresser` puts an outfit on a figure, sculpted or boxes. Items with a `model` hang on a bone and are measured from the body at rest. Items with a `cloth` are cut by `Tailor` from the hero's own mesh, with the same bones, so they fit any hero with humanoid bone names. Skin under a garment is left out, and hair is pressed flat under a hat.
- A built-in hat or backpack that should hide is a mesh called `OwnHead` or `OwnBack` under the skeleton.
- Remake the items with `python3 tools/clothes/make_clothes.py`. See them on any hero in `tools/rigs/fitting_room.tscn`; run it with `-- icons assets/ui/clothes` to redraw the mall's pictures.
- A new piece: a row in `data/mall.json`, its model or pattern, and its picture. A store holds six at most.
- Each hero also has a locker with things nobody else can wear: `data/lockers.json`, rows with a `hero`. `Wardrobe.fits()` guards it. Slots `uniform` and `hair` are colours, the rest are items from `python3 tools/clothes/make_lockers.py`.
- Those colours go through `HeroLook.dye()`. `NAME_dye.png` marks the work clothes and hair, and `data/dye_shades.json` holds how bright they are painted. **Run `python3 tools/clothes/make_dyes.py` after every hero bake**, or the colours land in the wrong places. Then redraw the pictures with `-- icons`. `-- locker FOLDER chad dot` shows everything in a hero's locker.

## Sound effects

`Sfx.play("explosion", at)` from anywhere. Leave `at` out for sounds without a place. `Sfx.loop("van_loop", true)` starts a repeating one. At most 24 effects sound at once, and each has its own limit in `sound_table`, so 300 zombies stay readable. Important sounds take a voice from chatter.

`GameSounds` connects to signals and watches the run, so fight code has no audio in it. Every button clicks by itself. Effects use the `Sfx` bus, or `Master` while that bus does not exist. Big moments call `duck(seconds)` on the group `music`.

Names ending in a number are versions of one sound, picked at random. To add a sound: a recipe in `tools/sound/`, then a row in `sound_table`. Gun, reload, casing, crate and melee sounds are cut from CC0 recordings by `tools/sound/recorded.py`; it needs a folder with the recordings, which are not in the repository.

## Menus and display

The look is a hardware-store clearance flyer: ink, cream paper, price stickers and hazard tape. Take colours, fonts and shapes from `Look`, never from a new number. Shapes are die-cut stickers: `Look.slab(colour, curve, edge, width)` for any block (low ones become pills), `Look.sticker` for a headline, `Look.panel` for a card under controls, `Look.gauge` for a bar that fills, `Look.paper` for a scalloped sheet. Nothing leans. Each screen has one red main button (`menu_button(..., true)` or `lead()`); yellow always means "selected". The Brain Cells fill the ring around the hero's badge.

Picture files can replace the icons drawn in code: put `skill_coming_through.png`, `gun_pistol.png` or `hud_dodge.png` in `assets/ui/icons/` and `Icons.draw` takes it. Panels draw themselves and redraw only when what they show has changed.

`Main._enter(state)` closes every screen and shows what the state needs. A new menu extends `GameScreen`, builds itself in `_build()` and sets `first` to the button that Enter or A should press. Menus send signals up; only `Main` changes the state. Settings show a volume slider for each audio bus that exists.

Level-ups open `Choice`, a slot machine. `Cabinet` draws the machine and the show, and each `GainCard` rolls, lands and can then be picked. Ordinary cards stop within WAIT, so they cost no time; a card of the best rarity makes a longer spin that can be skipped. It only shows offers that `Levels` has already decided. The frames are pictures without words: change `tools/ui/slot_art.js` and run it. Each Gain needs a picture in `gain_symbol`, or `assets/ui/icons/gain_<id>.png`, which wins. `tools/rigs/jackpot_room.tscn` saves pictures of the screen, `icon_room.tscn` of every icon drawn in code.

The fight display keeps what is always needed. Gains, coins and people saved show up when they change and leave after `Hud.LINGER` seconds. What belongs to one thing is written at that thing: override `title()`, `hint()`, `share()` and `stages()` in a `Foe` and `FoeTags` draws them; a boss's `hint()` in capitals lights up its bar. Ordinary zombies never get a bar each, only the one aimed at. A new kind of skill needs a picture in `SkillIcon.draw`. Hero photos are in `assets/ui/heroes/`; run `tools/rigs/portraits.tscn` again when a face changes.

When a source is added to `CREDITS_AND_DISCLOSURES.md`, add it to `credits_screen.gd` too, without a link.

## Ground, light and water

Everything outdoors is lit by one sun without a shadow map. At load, `Terrain` paints one picture of the map from above: sun blocked, dark corners, worn edges, lamp light. `shaders/air.gdshaderinc` shares it with the ground, scenery, water and crowd. `SoftShadows` draws the shadows of everything that moves in one call. The playing field is flat; only the hills outside the walls have height.

`GroundPlan` holds the roads, paving, brick paths and beds of a place. `_lay_ground` paints them as plain rectangles and circles, and one blur turns every corner into a curve. `ground.gdshader` looks up the outline and lays kerbs, edging stones, trodden grass and puddles along it, all in one flat quad. So a new path is one `terrain.plan.pave(area, layer)`, never a mesh with an edge. `terrain.trail(points, width)` wears a curved short cut into the lawn, and `terrain.detail(...)` puts down a manhole, drain, stain, leaves or papers from `details.png`, all in one draw call.

| Effect | How it works in the Compatibility renderer |
| --- | --- |
| Noise, normal and roughness maps, ambient occlusion | Five 2 m tiles in two texture arrays, never the same spot twice (see Size), plus dark corners in the map picture |
| Soft shadows | Painted for what stands still, worked out per pixel for what moves |
| ACES, bloom | Built into Godot's `Environment`. Anything brighter than 1.1 blooms |
| Volumetric fog | Needs Forward+. Instead `mist_over()` takes three steps through the lowest 2.6 m of air, with shafts from the map picture |
| Subsurface scattering | Needs Forward+. Instead leaves and the crowd let sun through from behind. Hero skin is separate work |
| Planar reflection | `Pond` draws the scene from under the water at a third of the size, only while the pond is on screen |
| Caustics | Two sliding noise nets on the pond's floor |

`Settings` holds the most this computer may use: crowd, sharpness, effects, smooth edges, with three presets. `Atmosphere` eases off below that by itself after five seconds under 42 fps, one step at a time: first bloom, mist and the reflection, then the 3D picture at 80% and 65%, and when a smaller picture does not help, the crowd at 75% and 55%. The player gets a short notice each time. G switches the effects, and any change in Settings brings everything back. The HUD stays sharp. `Mason` colours say what a thing is made of in their alpha: `METAL`, `LEAF`, `BRICK`, or 1 for plain paint.

## Size

`tools/build.sh` ends with `tools/size_report.py`: the heaviest files, zipped and in graphics memory, and any file packed twice.

- **Ground:** `shaders/tiling.gdshaderinc` hides repeats, so a 256-pixel tile covers 2 m. `scatter()` is stochastic tiling for grass, dirt and asphalt, 1.5 reads per picture on average. `shuffle_bricks()` and `turn_slabs()` swap whole stones for one read. New ground types should use one of the three, not a larger picture
- **Crowd:** `CrowdFrames` stores each point's movement once and copies it out at load, because the mesh repeats points at paint seams
- **Pictures:** the camera shows about 65 pixels per metre at 1080p. A prop sheet needs no more than twice that; set `process/size_limit` in its `.import` and keep the large original in Git
- **Mirror:** the crowd is on layer 2, so the pond does not draw it a second time

## Music

`Main` owns `music`. `Conductor.scene_for` picks the mission track: the boss track while `mission.fighting` is true, the last stand from the final hold onwards, Texas otherwise. Anything loud calls `get_tree().call_group("music", "duck", seconds)`. Volume settings belong on the buses Music, Ambience, Sfx and Voice; `music` only fades its own players.

Music streams instead of using the browser's sample playback, which unpacks whole songs at once and does not loop them cleanly. The 200 ms web audio buffer covers slow frames. Sound effects keep sample playback, so the buffer does not delay them.

## Rules

- Target on a weak laptop, in the browser: 60 fps with 80 zombies, at least 45 with 150
- No `instantiate()` during a fight. Use pools, as in `fx.gd`
- Files under 300 lines. Signals up, calls down
- Terrain: 2 m modular pieces. Terrain3D 1.1.0 was tried on 2027-01-02 in a browser build and rejected: it runs, but it adds 1.7 MB, needs the larger engine with extensions, and took about nine times as long as our ground to draw the same view without a graphics card. Our maps are flat and 108 m wide, so they would not use what it is good at
