# Credits and disclosures

Add a row on the day something is used, before the commit. Never fill this in from memory at the end.

## AI tools

| Date (Manila) | Tool | Used for | In the final game? |
| --- | --- | --- | --- |
| 2027-01-01 | Claude Opus 5.6 | Code, placeholder shapes, tests, build scripts, documents | Yes |
| 2027-01-01 | Claude Opus 5.6 | Sculpting the six heroes and the nail gun in Python code (`tools/sculpt/`), their skeletons, faces and full-body IK movement, and the skin, eye and cloth code | Yes |
| 2027-01-01 | Claude Opus 5.6 | Movement code: footsteps, body weight, hit reactions, ragdolls, blood, torn limbs, and the heroes' and zombies' moves (`scripts/motion/`, `scripts/figure/`, `scripts/swarm/`) | Yes |
| 2027-01-01 | Claude Opus 5.6 | Changing the zombie model below into our crowd: clothes, hair, hats, signs, shape, colours | Yes |
| 2027-01-01 | Claude Opus 5.6 | Writing the code in `tools/sound/` that makes the sound effects from maths, except the recorded ones listed below. No sound-generating AI model | Yes |
| 2027-01-01 | Claude Opus 5.6 | Design, drawing code and text of every menu and the fight display | Yes |
| 2027-01-01 | Claude Opus 5.6 | Taking the guns below apart in code (`tools/guns/`), the attachments, reload animation, effects, cutting and layering the recorded gun sounds (`tools/sound/recorded.py`), the supply crates, names, jokes and numbers | Yes |
| 2027-01-01 | Claude Opus 5.6 | Clothes in the mall: models (`tools/clothes/`), patterns, auras, the mall hall, pictures, coin sounds from maths, names, jokes and prices | Yes |
| 2027-01-02 | Claude Opus 5.6 | Each hero's locker: 18 items (`tools/clothes/make_lockers.py`), outfit and hair colours, pictures, names, jokes and prices | Yes |
| 2027-01-01 | Claude Opus 5.6 | Ground pictures drawn with maths in Python (`tools/textures/`), and the ground, water, mist and shadow shaders | Yes |
| 2027-01-01 | Claude Opus 5.6 | Rebuilding 32 props, 24 vehicles, 9 garden things and 13 plants after the packs below: shapes, paint and lettering written in Python (`tools/props/`) and GDScript (`scripts/level/plants.gd`) | Yes |
| 2027-01-02 | Claude Opus 5.6 | The city kit: 34 buildings, street things and rubble made in code (`scripts/level/city.gd`), and the jokes on their signs | Yes |
| 2027-01-02 | Claude Opus 5.6 | The slot machine for the best upgrades: code, eleven drawn pictures, and its sounds made from maths (`tools/sound/jackpot.py`) | Yes |
| 2027-01-02 | Claude Opus 5.6 | The slot machine's second look: cabinet, card frames and lever drawn as vector shapes in code (`tools/ui/slot_art.js`), after a picture Engelbert supplied. That picture is not in the game | Yes |
| 2027-01-02 | Claude Opus 5.6 | Size and speed work: stochastic ground tiling, smaller crowd and prop files, automatic resolution, size report. The tiling follows published methods by Heitz and Neyret (2018) and Mikkelsen (2022); the code is our own | Yes |
| 2027-01-01 | Claude Opus 5.6 | Writing the music, stings and ambience as notes and sound code (`tools/music/`). No AI music generator was used | Yes |
| 2027-01-01 | Google AI tool (Engelbert to confirm the exact name) | Project brief | No, document only |
| 2027-01-02 | Claude Opus 5.6 | Studying five reference videos Engelbert sent and writing up the lessons. No picture, sound or text from the videos is in the game or this repository | No, research only |
| 2027-01-02 | faster-whisper with OpenAI's Whisper small.en model | Turning the speech in those videos into text, on our own machine | No, research only |
| 2027-01-02 | Claude Opus 5.6 | Mission 2: the campus, its enemies and objectives, and sculpting Professor Tenure and the Protesters in Python code (`tools/sculpt/make_boss.py`) | Yes |
| 2027-01-02 | Claude Opus 5.6 | Curved paths, kerbs, trails and puddles on both maps, and eight drawings of flat things on the ground, made in Python (`tools/textures/make_ground.py`) | Yes |
| 2027-01-02 | Claude Opus 5.6 | Polishing Missions 1 and 2: building and object shapes, the wall, glass and cloth shader (`shaders/scenery.gdshader`), drawn leaves and cloth folds, and the tool that packs the photographed surfaces below (`tools/textures/make_walls.py`) | Yes |

## Engine, add-ons and assets

| Date | Name | Source | Licence | Used for |
| --- | --- | --- | --- | --- |
| 2027-01-01 | Godot Engine 4.7.2 | godotengine.org | MIT. Show its licence text in the credits | Engine, web template, default font |
| 2027-01-01 | Passion One Black, by Fontstage | Google Fonts, through npm: @fontsource/passion-one | SIL Open Font License 1.1. Its licence ships in the ZIP | Headings and numbers in every menu |
| 2027-01-01 | Barlow Condensed Bold and ExtraBold Italic, by The Barlow Project Authors | Google Fonts, through npm: @fontsource/barlow-condensed | SIL Open Font License 1.1. Its licence ships in the ZIP | All other text |
| 2027-01-02 | Vollkorn ExtraBold, by The Vollkorn Project Authors | Google Fonts repository: ofl/vollkorn. Cut down to Western letters | SIL Open Font License 1.1. Its licence ships in the ZIP | The sign and the card names on the slot machine |
| 2027-01-01 | Graphify | PyPI: graphifyy | Apache-2.0 | Code map for development. Not in the ZIP |
| 2027-01-01 | numpy, scipy, scikit-image | PyPI | BSD | Sculpting, ground and wall texture, gun and sound effect tools only. Not in the ZIP |
| 2027-01-01 | OpenCV (`opencv-python-headless`) | PyPI | Apache 2.0 | Asked for by Engelbert. Compares our melee models with their references (`tools/guns/compare.py`) and measures the heroes' outlines (`tools/sculpt/check_shape.py`). Not in the ZIP |
| 2027-01-01 | xatlas, fast-simplification, trimesh | PyPI | MIT | Sculpting and gun tools only. Not in the ZIP |
| 2027-01-01 | Pillow | PyPI | MIT-CMU | Sculpting, ground and wall texture and gun tools only. Not in the ZIP |

| 2027-01-01 | "Zombie" by pxltiger | sketchfab.com/3d-models/zombie-73ef58af341e46afba1da53366ed79cf | CC BY 4.0 (creativecommons.org/licenses/by/4.0). **Needs credit wherever the game is shown or shared** | Base for the crowd. **We changed it**, see below |
| 2027-01-01 | "Weapon Pack" parts 1 to 10 by OBUR Games | Sketchfab, sent by Engelbert as ten files | CC BY 4.0. **Needs credit wherever the game is shown or shared** | Base for nine guns. **We changed them**, see below |
| 2027-01-01 | "Melee Weapons Pack" by MadeByYeshe | sketchfab.com/3d-models/melee-weapons-pack-54f29dd015264e0989720a80e4dff718, sent by Engelbert | CC BY 4.0. **Needs credit wherever the game is shown or shared** | Base for the baseball bat. **We changed it**, see below |
| 2027-01-01 | "PSX Melee Pack" by IIShazlyII | sketchfab.com/3d-models/psx-melee-pack-e5890f1be09b44babc2c683f0f8d81ab, sent by Engelbert | CC BY 4.0. **Needs credit wherever the game is shown or shared** | Base for the fire axe, baton and machete. **We changed it**, see below |
| 2027-01-01 | "Retro / PSX-like Horror Melee Weapons Pack" by turnip_liker | sketchfab.com/3d-models/retro-psx-like-horror-melee-weapons-pack-79cae670d515469a947617d18e5a6c89, sent by Engelbert | CC BY 4.0. **Needs credit wherever the game is shown or shared** | Base for the hammer and cleaver. **We changed it**, see below |
| 2027-01-01 | "Egyptian Weapons" by Kelisei Ventura (frankestudios71) | sketchfab.com/3d-models/egyptian-weapons-3f04f9a7f9eb4ebabefea13a6b3d6cef, sent by Engelbert | CC BY 4.0. **Needs credit wherever the game is shown or shared** | Base for the khopesh. **We changed it**, see below |
| 2027-01-01 | 85 sound recordings by FilmmakersManual, _Linus_Sebastian, qubodup, Kodack, Clutvh, MATRIXXX_, unfa, brianhanson2nd, morganpurkis, TampaJoey, Dredile, sentryx86, rammbostein, JohnDelayniKIng, j1987, dustboxednorth, leo153, bellick and RoyalRose | Freesound, read through the Hugging Face dataset `benjamin-paine/freesound-laion-640k`, which lists a licence per file. The Freesound number of each is in `tools/sound/recorded.py` | CC0 1.0 (no credit needed, given anyway) | Gun, silencer, reload, casing, explosion, crate and melee sounds. **We cut, layered and changed them**. The recordings themselves are not in the repository |
| 2027-01-01 | "Old \| Street \| Fences \| Pack" by Erroratten (yadrogames) | sketchfab.com/3d-models/old-street-fences-pack-0953ef9c6e9b4a099daf53f91d29cf09 | CC BY 4.0. **Needs credit** | Model for our barricade, rails and sheet fence. **Rebuilt by us**, see below |
| 2027-01-01 | "Post-Apocalyptic objects" by sam (serpent) | sketchfab.com/3d-models/post-apocalyptic-objects-32fa7ede6e2a4ce5bee3c3dc3901c7f5 | CC BY 4.0. **Needs credit** | Model for our gas bottle, skip, rubble, crossing sign, pole, bucket, logs and blocks. **Rebuilt by us**, see below |
| 2027-01-01 | "PS1 Style objects pack" by AlbertPP (Alberto_kaktus) | sketchfab.com/3d-models/ps1-style-objects-pack-f2a7fe5ad52547098c521912c4dd365f | CC BY 4.0. **Needs credit** | Model for our oil drum, keg, cable spool, TV, computer, power box, first aid box, pizza and tapes. **Rebuilt by us**, see below |
| 2027-01-01 | "Street Objects Pack 2 [Revamped]" by Paul Cheeseburger (vasyapupkincr), itself changed from "Street Asset Pack" by vmatthew (also CC BY 4.0, street-asset-pack-f3eb47d02e2e4ab290e66752fa354b48) | sketchfab.com/3d-models/street-objects-pack-2-revamped-74affd91b7a547b7918f3a0724919eac | CC BY 4.0. **Needs credit** | Model for our concrete and plastic barriers, hydrant, carton, bin bag, litter bin, traffic drum, cone and bottles. **Rebuilt by us**, see below |
| 2027-01-01 | "Compass" by Balen96 | sketchfab.com/3d-models/compass-c7448070b8c544608976f47b43a063ec | CC BY 4.0. **Needs credit** | Model for our compass. **Rebuilt by us**, see below |
| 2027-01-01 | "Leather journal" by Jeant_220 (JFharlow220) | sketchfab.com/3d-models/leather-journal-18f2248f31e6497f8e8bd9fd517f0137 | CC BY 4.0. **Needs credit** | Model for our HOA rule book. **Rebuilt by us**, see below |
| 2027-01-01 | "Map with compass" by denoises | sketchfab.com/3d-models/map-with-compass-961d3304906247128e1760f7d724c5b3 | CC BY 4.0. **Needs credit** | Model for our map board. **Rebuilt by us**, see below |
| 2027-01-01 | "Generic passenger car pack" by Comrade1280 | sketchfab.com/3d-models/generic-passenger-car-pack-20f9af9b8a404d5cb022ac6fe87f21f5 | CC BY 4.0. **Needs credit** | Guide for our sedan, hatchback, SUV, minivan, pickup and wreck. **Rebuilt by us**, see below |
| 2027-01-01 | "Generic civil service vehicles pack" by Comrade1280 | sketchfab.com/3d-models/generic-civil-service-vehicles-pack-8ff2a13f30914932a70c7950cfa58465 | CC BY 4.0. **Needs credit** | Guide for our patrol car, taxi, ambulance, mail van, fire truck, garbage truck, tow truck and buses. **Rebuilt by us**, see below |
| 2027-01-01 | "Two-Wheeler Vehicles Pack Low-Poly" by SymetrikGames (symetrik_games) | sketchfab.com/3d-models/two-wheeler-vehicles-pack-low-poly-4e7fb68bdbfd42719f4ba4353abd6a16 | CC BY 4.0. **Needs credit** | Guide for our motorbike, bicycle, scooter and hoverboard. **Rebuilt by us**, see below |
| 2027-01-01 | "Garden Tools Pack" by gozdemrl | sketchfab.com/3d-models/garden-tools-pack-a50ad526199643b4b4f74e4d5c151bf3 | CC BY 4.0. **Needs credit** | Guide for our spade, fork, rake, wheelbarrow, hose and raised bed. **Rebuilt by us**, see below |
| 2027-01-01 | "Free Pack - Stylized Grass" by PolyOne Studio | sketchfab.com/3d-models/free-pack-stylized-grass-94d59aa1c7414a4c9fa2ea1646ab1758 | CC BY 4.0. **Needs credit** | Guide for our four kinds of grass. **Rebuilt by us**, see below |
| 2027-01-01 | "Low Poly Stylized Plants Pack Free" by Red_Ilya | sketchfab.com/3d-models/low-poly-stylized-plants-pack-free-c276a92902c64aa7bd25cc22e411b733 | CC BY 4.0. **Needs credit** | Guide for our fern, hosta and agave. **Rebuilt by us**, see below |
| 2027-01-01 | "Realistic fir trees pack (LODS, gameready)" by LOLIPOP (lolipop_1707) | sketchfab.com/3d-models/realistic-fir-trees-pack-lods-gameready-f58e8b6d733e4b0586e5b7db847b89e7 | CC BY 4.0. **Needs credit** | Guide for our three sizes of fir. **Rebuilt by us**, see below |
| 2027-01-01 | "US town suburb" by FUD-UJEP (333DDD-oficial) | sketchfab.com/3d-models/us-town-suburb-486e7337538441d39a9ebc0a958c67b7 | CC BY 4.0. **Needs credit** | Guide for the roof shapes and garages of our houses. **Rebuilt by us**: it is a drone scan of real homes, so we copied none of them |
| 2027-01-02 | "Houston, Texas, USA" by jack.simmons | sketchfab.com/3d-models/houston-texas-usa-53f2709009f54dcfb258e1ea28ed8831 | CC BY 4.0. **Needs credit** | Guide for how a Texas town spreads: few tall buildings, many wide low ones. **Nothing copied**: it is made from public map data (OpenStreetMap, ArcGIS) with terms of its own, and it shows a real city |
| 2027-01-02 | "New York (Brooklyn, Lower Manhattan), USA" by jack.simmons | sketchfab.com/3d-models/new-york-brooklyn-lower-manhattan-usa-54cebe9b2c1745dca59bbb0c4e4b24a0 | CC BY 4.0. **Needs credit** | Guide for closed rows of houses with towers behind them. **Nothing copied**, for the same reason. No landmark and no real building is rebuilt |
| 2027-01-02 | "Apocalyptic City" by ruslans3d | sketchfab.com/3d-models/apocalyptic-city-a0c8f318ed6f4075a97c2e55b1272495 | CC BY 4.0. **Needs credit** | Guide for our brick corner building, ivy and rubble. **Rebuilt by us**. Its pictures, slogans and banner are not used |
| 2027-01-02 | "Postwar City - Exterior Scene" by Aurélien Martel | sketchfab.com/3d-models/postwar-city-exterior-scene-30b694d1a4074855a1116a15a0f75731 | CC BY 4.0. **Needs credit** | Guide for our street of old houses, slabs and weeds. **Rebuilt by us**. Its pictures come from textures.com, which has terms of its own, so none of them are used |
| 2027-01-02 | Nine photographed surfaces: "Red Brick 03" by Rob Tuytel (polyhaven.com/a/red_brick_03, brick); "White Plaster 02" by Rob Tuytel (polyhaven.com/a/white_plaster_02, plaster); "Distressed Painted Planks" by Rob Tuytel (polyhaven.com/a/distressed_painted_planks, painted boards); "Wood Planks Grey" by Rob Tuytel (polyhaven.com/a/wood_planks_grey, bare wood); "Concrete Wall 003" by Dimitrios Savva and Rico Cilliers (polyhaven.com/a/concrete_wall_003, stone); "Grey Roof Tiles 02" by Rob Tuytel (polyhaven.com/a/grey_roof_tiles_02, shingles); "Green Metal Rust" by Rob Tuytel (polyhaven.com/a/green_metal_rust, painted metal); "Denim Fabric 03" by colormass and Rico Cilliers (polyhaven.com/a/denim_fabric_03, weave of tents and awnings); "Bark Brown 02" by Rob Tuytel (polyhaven.com/a/bark_brown_02, bark) | Poly Haven | CC0 1.0 (no credit needed, given anyway) | Walls, roofs, wood, metal, cloth and bark. **We changed them**: shrunk to 256 pixels, evened out and turned into a grey multiplier that our own colours tint. Packed in `assets/walls/` |
| 2027-01-01 | DejaVu Sans Bold | dejavu-fonts.github.io | Free licence (Bitstream Vera terms) | The lettering in the sign picture and on the props |
| 2027-01-01 | FluidR3 GM by Frank Wen | Debian package fluid-soundfont-gm 3.1 | MIT. Show the notice below | The sampled instruments in the music (brass, strings, choir, drums and others). The library itself is not in the ZIP |
| 2027-01-01 | FluidSynth | fluidsynth.org | LGPL-2.1 | Plays the notes when rendering music. Not in the ZIP |
| 2027-01-01 | mido, soundfile, pyloudnorm | PyPI | MIT, BSD, MIT | Music tool only. Not in the ZIP |
| 2027-01-01 | FFmpeg (libvorbis) | ffmpeg.org | LGPL/GPL | Saves the music as OGG. Not in the ZIP |

### Credit to show in the game's credits

> Zombie crowd and citizens based on "Zombie" by pxltiger (Sketchfab), licensed under CC BY 4.0. Changed by us.
> Guns based on "Weapon Pack" by OBUR Games (Sketchfab), licensed under CC BY 4.0. Changed by us.
> Melee weapons based on "Melee Weapons Pack" by MadeByYeshe, "PSX Melee Pack" by IIShazlyII, "Retro / PSX-like Horror Melee Weapons Pack" by turnip_liker and "Egyptian Weapons" by Kelisei Ventura (Sketchfab), licensed under CC BY 4.0. Changed by us.
> Gun, reload and impact sounds made from CC0 recordings on Freesound by FilmmakersManual, _Linus_Sebastian, qubodup, Kodack, Clutvh, MATRIXXX_, unfa, brianhanson2nd, morganpurkis, TampaJoey, Dredile, sentryx86, rammbostein, JohnDelayniKIng, j1987, dustboxednorth, leo153, bellick and RoyalRose.
> Props based on "Old | Street | Fences | Pack" by Erroratten, "Post-Apocalyptic objects" by sam, "PS1 Style objects pack" by AlbertPP, "Street Objects Pack 2 [Revamped]" by Paul Cheeseburger (after "Street Asset Pack" by vmatthew), "Compass" by Balen96, "Leather journal" by Jeant_220 and "Map with compass" by denoises (Sketchfab), licensed under CC BY 4.0. Rebuilt by us.
> Cars and service vehicles based on "Generic passenger car pack" and "Generic civil service vehicles pack" by Comrade1280, two-wheelers based on "Two-Wheeler Vehicles Pack Low-Poly" by SymetrikGames (Sketchfab), licensed under CC BY 4.0. Rebuilt by us.
> Garden things and plants based on "Garden Tools Pack" by gozdemrl, "Free Pack - Stylized Grass" by PolyOne Studio, "Low Poly Stylized Plants Pack Free" by Red_Ilya and "Realistic fir trees pack" by LOLIPOP, houses on "US town suburb" by FUD-UJEP (Sketchfab), licensed under CC BY 4.0. Rebuilt by us.
> City buildings and rubble based on "Houston, Texas, USA" and "New York (Brooklyn, Lower Manhattan), USA" by jack.simmons, "Apocalyptic City" by ruslans3d and "Postwar City - Exterior Scene" by Aurélien Martel (Sketchfab), licensed under CC BY 4.0. Rebuilt by us.
> Music instruments: FluidR3 GM, copyright 2000-2002, 2008 Frank Wen, MIT licence.

What we changed on the guns: nine of them split into moving parts with new pivots, fewer triangles, proportions and sizes, our own paint zones and shader instead of the original materials, a new pistol magazine, and our own silencer, muzzle brake, sights, grip, laser sight, shells and grenades. Real gun names are not used.

What we changed on the garden things and plants: all shapes, colours and lettering are new. The plants are made in code from a few bent leaves, with no pictures; the firs are star-shaped skirts of branches. None of the packs' files or pictures are in the game.

What we changed on the vehicles: every shape was built again from simple parts, with the packs as the guide for which types there are and how big they are; new colours, wear, invented departments and jokes. None of the packs' files or pictures are in the game. No real makes, agencies, red cross or star of life. The construction vehicles are our own designs.

What we changed on the props: every shape was built again from simple parts with the packs as the guide for form and size, chunkier, none over 600 triangles; new colours, wear, lettering and jokes. None of the packs' files or pictures are in the game. Some of the packs' pictures look like photos of real products, and one has a red cross, a protected sign, so ours has a heart.

What we changed on the melee weapons: seven picked out of the packs, laid straight, thickened and given bigger heads to read from high above, far fewer triangles on the detailed ones, our own flat colors with clean edges instead of the original textures, and our own nails in the bat (`tools/guns/make_melee.py`). The packs themselves are not in the repository.

What we changed on the crowd: bigger head, hands and chest; a second, slimmer body for women; fewer triangles; new shirts, trousers, shoes, five kinds of hair and hats, glowing eyes and protest signs; new colours and texture; its idle, walk, run and attack clips stored as pictures for the crowd; bones renamed. The uninfected citizens use the same bodies with human skin, clean clothes and our own stand, walk, panic and cower moves.

Gun, reload, casing, explosion, crate and melee sounds are cut and layered by us from CC0 recordings (see above). All other sound effects are our own, made in code.

All music and ambience is original, written for this game on January 1, 2027.

## Rejected

| Date | Name | Reason |
| --- | --- | --- |
| 2027-01-01 | "Zombie Scream" by Juangamer (Sketchfab) | Marked CC BY, but its own page compares it to Call of Duty, and its material is called "WorldWar_zombie_material". We can't trust that the uploader owns it |
| 2027-01-01 | Citizen NPC Pack 1 by 00amza (Sketchfab) | Marked CC BY, but the author's profile lists "Ripping and Sorting" as a service and another upload offers "assets of any game". The faces are also photo-like, and the jam bars real people's likenesses |
| 2027-01-01 | Vest Armor Holster LowPoly GameReady Pack by 00amza (Sketchfab) | Engelbert sent it as a reference. Marked CC BY, but by the same author as the Citizen NPC Pack. The seven pieces look like they come from different games, and the material names read like in-game gear tiers. This is strong suspicion, not proof. Nothing copied; Chad's gear is our own design |
| 2027-01-01 | GarmentCode by Maria Korosteleva | Suggested by Engelbert. MIT. It drapes sewing patterns on a desktop graphics card and has no code that runs in a browser game. Our own cloth does the physics. Nothing copied |
| 2027-01-01 | UniRig by VAST-AI-Research | Suggested by Engelbert. Needs an NVIDIA graphics card with 8 GB, and would name and place bones its own way, which our movement, guns and ragdolls can't use. Nothing copied |
| 2027-01-01 | "City Construction Vehicle Pack" by EnvisionArts (Sketchfab) | Marked CC BY, but its materials are named after real truck makers and come in game-file formats from several places, so it does not look like the uploader's own work. Our construction vehicles are our own designs |
| 2027-01-01 | "Stylized Plant Pack" by Marbles studio (Sketchfab) | Marked CC BY, but its own description says "Free for Personal Projects". The two do not agree, so we made our daisies, poppies and roses without it |
| 2027-01-01 | "Low poly plants pack" by assetfactory (Sketchfab) | Under the Sketchfab Standard licence, not Creative Commons. Nothing of it may go into a public repository. Not used |
| 2027-01-01 | "Zombie" by DJMaesen (Sketchfab) | CC BY. Not needed: one clip, no clothes, and the pxltiger model moves better |
| 2027-01-01 | Polyart Zombies by Denys Almaral (Sketchfab) | Engelbert sent it as a reference. Its licence bans sharing the files, and it is tagged "noai". Looked at only; nothing copied |
| 2027-01-01 | Terrain3D | Its docs say the Compatibility renderer is not fully supported. Tried again on 2027-01-02 with version 1.1.0 (MIT): it runs in the browser, but is larger and much slower than our own ground. Nothing from it is in the game |
