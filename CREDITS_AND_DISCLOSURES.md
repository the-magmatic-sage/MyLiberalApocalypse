# Credits and disclosures

Add a row on the day something is used, before the commit. Never fill this in from memory at the end.

## AI tools

| Date (Manila) | Tool | Used for | In the final game? |
| --- | --- | --- | --- |
| 2027-01-01 | Claude Opus 5.6 | Code, placeholder shapes, tests, build scripts, documents | Yes |
| 2027-01-01 | Claude Opus 5.6 | Sculpting Chad and his nail gun in Python code (`tools/sculpt/`), his skeleton and his full-body IK movement | Yes |
| 2027-01-01 | Claude Opus 5.6 | Changing the zombie model below into our crowd: clothes, hair, hats, signs, shape, colours | Yes |
| 2027-01-01 | Claude Opus 5.6 | Ground pictures drawn with maths in Python (`tools/textures/`), and the ground, water, mist and shadow shaders | Yes |
| 2027-01-01 | Claude Opus 5.6 | Rebuilding 32 props after the packs below: shapes, paint and lettering written in Python (`tools/props/`) | Yes |
| 2027-01-02 | Claude Opus 5.6 | Size and speed work: stochastic ground tiling, smaller crowd and prop files, automatic resolution, size report. The tiling follows published methods by Heitz and Neyret (2018) and Mikkelsen (2022); the code is our own | Yes |
| 2027-01-01 | Google AI tool (Engelbert to confirm the exact name) | Project brief | No, document only |

## Engine, add-ons and assets

| Date | Name | Source | Licence | Used for |
| --- | --- | --- | --- | --- |
| 2027-01-01 | Godot Engine 4.7.2 | godotengine.org | MIT. Show its licence text in the credits | Engine, web template, default font |
| 2027-01-01 | Graphify | PyPI: graphifyy | Apache-2.0 | Code map for development. Not in the ZIP |
| 2027-01-01 | numpy, scipy, scikit-image | PyPI | BSD | Sculpting and ground texture tools only. Not in the ZIP |
| 2027-01-01 | xatlas, fast-simplification, trimesh | PyPI | MIT | Sculpting tool only. Not in the ZIP |
| 2027-01-01 | Pillow | PyPI | MIT-CMU | Sculpting and ground texture tools only. Not in the ZIP |

| 2027-01-01 | "Zombie" by pxltiger | sketchfab.com/3d-models/zombie-73ef58af341e46afba1da53366ed79cf | CC BY 4.0 (creativecommons.org/licenses/by/4.0). **Needs credit wherever the game is shown or shared** | Base for the crowd. **We changed it**, see below |
| 2027-01-01 | "Old \| Street \| Fences \| Pack" by Erroratten (yadrogames) | sketchfab.com/3d-models/old-street-fences-pack-0953ef9c6e9b4a099daf53f91d29cf09 | CC BY 4.0. **Needs credit** | Model for our barricade, rails and sheet fence. **Rebuilt by us**, see below |
| 2027-01-01 | "Post-Apocalyptic objects" by sam (serpent) | sketchfab.com/3d-models/post-apocalyptic-objects-32fa7ede6e2a4ce5bee3c3dc3901c7f5 | CC BY 4.0. **Needs credit** | Model for our gas bottle, skip, rubble, crossing sign, pole, bucket, logs and blocks. **Rebuilt by us**, see below |
| 2027-01-01 | "PS1 Style objects pack" by AlbertPP (Alberto_kaktus) | sketchfab.com/3d-models/ps1-style-objects-pack-f2a7fe5ad52547098c521912c4dd365f | CC BY 4.0. **Needs credit** | Model for our oil drum, keg, cable spool, TV, computer, power box, first aid box, pizza and tapes. **Rebuilt by us**, see below |
| 2027-01-01 | "Street Objects Pack 2 [Revamped]" by Paul Cheeseburger (vasyapupkincr), itself changed from "Street Asset Pack" by vmatthew (also CC BY 4.0, street-asset-pack-f3eb47d02e2e4ab290e66752fa354b48) | sketchfab.com/3d-models/street-objects-pack-2-revamped-74affd91b7a547b7918f3a0724919eac | CC BY 4.0. **Needs credit** | Model for our concrete and plastic barriers, hydrant, carton, bin bag, litter bin, traffic drum, cone and bottles. **Rebuilt by us**, see below |
| 2027-01-01 | "Compass" by Balen96 | sketchfab.com/3d-models/compass-c7448070b8c544608976f47b43a063ec | CC BY 4.0. **Needs credit** | Model for our compass. **Rebuilt by us**, see below |
| 2027-01-01 | "Leather journal" by Jeant_220 (JFharlow220) | sketchfab.com/3d-models/leather-journal-18f2248f31e6497f8e8bd9fd517f0137 | CC BY 4.0. **Needs credit** | Model for our HOA rule book. **Rebuilt by us**, see below |
| 2027-01-01 | "Map with compass" by denoises | sketchfab.com/3d-models/map-with-compass-961d3304906247128e1760f7d724c5b3 | CC BY 4.0. **Needs credit** | Model for our map board. **Rebuilt by us**, see below |
| 2027-01-01 | DejaVu Sans Bold | dejavu-fonts.github.io | Free licence (Bitstream Vera terms) | The lettering in the sign picture and on the props |

### Credit to show in the game's credits

> Zombie crowd and citizens based on "Zombie" by pxltiger (Sketchfab), licensed under CC BY 4.0. Changed by us.

> Props based on "Old | Street | Fences | Pack" by Erroratten, "Post-Apocalyptic objects" by sam, "PS1 Style objects pack" by AlbertPP, "Street Objects Pack 2 [Revamped]" by Paul Cheeseburger (after "Street Asset Pack" by vmatthew), "Compass" by Balen96, "Leather journal" by Jeant_220 and "Map with compass" by denoises (Sketchfab), licensed under CC BY 4.0. Rebuilt by us.

What we changed on the props: every shape was built again from simple parts with the packs as the guide for form and size, chunkier, none over 600 triangles; new colours, wear, lettering and jokes. None of the packs' files or pictures are in the game. Some of the packs' pictures look like photos of real products, and one has a red cross, a protected sign, so ours has a heart.

What we changed on the zombies: bigger head, hands and chest; a second, slimmer body for women; fewer triangles; new shirts, trousers, shoes, five kinds of hair and hats, glowing eyes and protest signs; new colours and texture; its idle, walk, run and attack clips stored as pictures for the crowd; bones renamed. The uninfected citizens use the same bodies with human skin, clean clothes and our own stand, walk, panic and cower moves.

No music or sound yet.

## Rejected

| Date | Name | Reason |
| --- | --- | --- |
| 2027-01-01 | "Zombie Scream" by Juangamer (Sketchfab) | Marked CC BY, but its own page compares it to Call of Duty, and its material is called "WorldWar_zombie_material". We can't trust that the uploader owns it |
| 2027-01-01 | Citizen NPC Pack 1 by 00amza (Sketchfab) | Marked CC BY, but the author's profile lists "Ripping and Sorting" as a service and another upload offers "assets of any game". The faces are also photo-like, and the jam bars real people's likenesses |
| 2027-01-01 | "Zombie" by DJMaesen (Sketchfab) | CC BY. Not needed: one clip, no clothes, and the pxltiger model moves better |
| 2027-01-01 | Polyart Zombies by Denys Almaral (Sketchfab) | Engelbert sent it as a reference. Its licence bans sharing the files, and it is tagged "noai". Looked at only; nothing copied |
| 2027-01-01 | Terrain3D | Its docs say the Compatibility renderer is not fully supported |
